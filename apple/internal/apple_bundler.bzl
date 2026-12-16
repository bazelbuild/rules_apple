# Copyright 2018 The Bazel Authors. All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Core bundling logic.

The Apple bundler module handles the execution of logic for different parts of the
bundling process. This logic is encapsulated into blocks of code called
bundling tasks. Each bundling task will then process a specific aspect of the build process
and will return information on how the bundles should be built.

All bundling tasks handled by this Apple bundler must follow this API:

  - The expected output is a struct with the following optional fields:
    * bundle_files: Contains tuples of the format
      (location_type, parent_dir, files) where location_type is a field of the
      location enum. The files are then placed at the given location in the
      output bundle.
    * bundle_symlinks: Contains tuples of the format
      `(location_type, link_source_rel, link_destination, overwrite)` declaring relative symbolic
      links to place inside the bundle via bundletool schema v3.
    * bundle_symlink_trees: Contains tuples of the format
      `(src_file, source_location, source_prefix_rel, target_location, target_prefix_rel, overwrite)`
      declaring execution-time symlink expansions over directory artifacts (`src_file`).
    * bundle_zips: Contains tuples of the format
      (location_type, parent_dir, files) where location_type is a field of the
      location enum and each file is a ZIP file. The files extracted from the
      ZIPs are then placed at the given location in the output bundle.
    * deferred_codesigning_dossier: Optional callback `fn(symlinks_json = ...)`
      invoked after bundling so dossier generation can consume bundletool's
      `resolved_symlinks.json` output.
    * deferred_providers: Optional callback `fn(bundle_symlinks = ...)` invoked
      after bundling so tasks can expose resolved bundle-relative symlinks on
      exported providers.
    * embedded_bundle_symlinks: Optional list of symlink tuples propagated from
      embedded frameworks/bundles (same tuple shape as `bundle_symlinks`).
    * output_files: Depset of `File`s that should be returned as outputs of the
      target.
    * output_groups: Dictionary of output group names to depset of Files that should be returned in
      the OutputGroupInfo provider.
    * providers: Providers that will be collected and returned by the rule.
    * signed_frameworks: Depset of frameworks which were already signed during the bundling phase.

Location types can be:
  - archive: Files are to be placed relative to the archive of the bundle
    (i.e. the root of the zip/IPA file to generate).
  - app_clip: Files are to be placed in the AppClips section of the bundle.
  - binary: Files are to be placed in the binary section of the bundle.
  - bundle: Files are to be placed at the root of the bundle.
  - content: Files are to be placed in the contents section of the bundle (`Contents/` for macOS
    app/extension/bundle targets, `Versions/A/` for macOS frameworks, and the bundle root for
    non-macOS bundles).
  - extension: Files are to be placed in the Extensions section of the bundle.
  - framework: Files are to be placed in the Frameworks section of the bundle.
  - plugin: Files are to be placed in the PlugIns section of the bundle.
  - resources: Files are to be placed in the resources section of the bundle.
  - watch: Files are to be placed inside the Watch section of the bundle. Only applicable for iOS
    apps.

For iOS, tvOS and watchOS, binary, content and resources all refer to the same
location. Only in macOS these paths differ.

All the files given will be symlinked into their expected location in the
bundle, and once complete, the Apple bundler will codesign and compress the bundle
into a zip file.

The Apple bundler will output a single file, which is the final compressed and
code-signed bundle, and a list of providers that need to be propagated from the
rule.
"""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_support.bzl",
    "bundling_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:codesigning_support.bzl",
    "codesigning_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:intermediates.bzl",
    "intermediates",
)
load(
    "@build_bazel_rules_apple//apple/internal:location_enum.bzl",
    "location_enum",
)
load(
    "@build_bazel_rules_apple//apple/internal:outputs.bzl",
    "outputs",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "new_applebundlearchivesupportinfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:symlink_support.bzl",
    "symlink_support",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _invalid_top_level_directories_for_platform(*, platform_type):
    """List of invalid top level directories for the given platform."""

    # As far as we know, there are no locations in macOS bundles that would break
    # codesigning.
    if platform_type == "macos":
        return []

    # Non macOS bundles can't have a top level Resources folder, as it breaks
    # codesigning for some reason. With this, we validate that there are no
    # Resources folder going to be created in the bundle, with a message that
    # better explains which files are incorrectly placed.
    return ["resources"]

def _normalize_bundle_symlink_path(*, path, allow_empty = False):
    """Normalizes a relative symlink source or prefix path and rejects traversal."""
    if path.startswith("/"):
        fail("Internal Error: Bundle symlink path must be relative, got \"%s\"." % path)
    normalized = paths.normalize(path) if path else ""
    if normalized == ".":
        normalized = ""
    if normalized == ".." or normalized.startswith("../") or normalized.startswith("/"):
        fail(
            "Internal Error: Bundle symlink path must not traverse outside the bundle, got \"%s\"." %
            path,
        )
    if not allow_empty and not normalized:
        fail("Internal Error: Bundle symlink path must not be empty.")
    return normalized

def _is_parent_dir_valid(*, invalid_top_level_dirs, parent_dir):
    """Validates that the files to bundle are not placed in invalid locations.

    codesign will complain when building a non macOS bundle that contains certain
    folders at the top level. We check if there are files that would break
    codesign, and fail early with a nicer message.

    Args:
      invalid_top_level_dirs: String list containing the top level
          directories that have to be avoided when bundling resources.
      parent_dir: String containing the a parent directory inside a bundle.

    Returns:
      False if the parent_dir value is invalid.
    """
    if not parent_dir:
        return True
    for invalid_dir in invalid_top_level_dirs:
        lowercased_parent_dir = parent_dir.lower()
        if lowercased_parent_dir == invalid_dir or lowercased_parent_dir.startswith(invalid_dir + "/"):
            return False
    return True

def _archive_paths(
        *,
        bundle_extension,
        bundle_name,
        embedding = False,
        rule_descriptor,
        tree_artifact_is_enabled):
    """Returns the map of location type to final archive path."""
    if tree_artifact_is_enabled:
        # If tree artifact outputs are enabled, all outputs will be relative to the bundle path.
        bundle_path = ""
    else:
        bundle_name_with_extension = bundle_name + bundle_extension
        if embedding:
            bundle_path = bundle_name_with_extension
        else:
            bundle_path = paths.join(
                rule_descriptor.bundle_locations.archive_relative,
                bundle_name_with_extension,
            )

    contents_path = paths.join(
        bundle_path,
        rule_descriptor.bundle_locations.bundle_relative_contents,
    )

    # Map of location types to relative paths in the archive.
    return {
        location_enum.app_clip: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_app_clips,
        ),
        location_enum.archive: "",
        location_enum.binary: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_binary,
        ),
        location_enum.bundle: bundle_path,
        location_enum.content: contents_path,
        location_enum.extension: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_extensions,
        ),
        location_enum.framework: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_frameworks,
        ),
        location_enum.plugin: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_plugins,
        ),
        location_enum.resource: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_resources,
        ),
        location_enum.watch: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_watch,
        ),
        location_enum.xpc_service: paths.join(
            contents_path,
            rule_descriptor.bundle_locations.contents_relative_xpc_service,
        ),
    }

def _bundle_task_output_files(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_extension,
        bundle_name,
        codesigning_command = None,
        codesigning_config = None,
        compression_level = 0,
        control_schema_version = 1,
        declare_resolved_symlinks = False,
        embedding = False,
        extra_input_files = [],
        ipa_post_processor = None,
        mac_exec_group,
        output_discriminator,
        output_file,
        platform_prerequisites,
        rule_descriptor,
        rule_label,
        task_outputs,
        xplat_exec_group):
    """Invokes bundletool to bundle the files specified by the bundling task outputs.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
      apple_xplat_toolchain_info: A AppleXPlatToolsToolchainInfo provider.
      bundle_extension: The extension for the bundle.
      bundle_name: The name of the output bundle.
      codesigning_command: When building tree artifact outputs, the command to codesign the output
          bundle.
      codesigning_config: Optional struct returned by
          `codesigning_support.resolve_codesigning_config`.
      compression_level: An integer specifying the zlib compression level (0 for STORED, 1-9 for
          DEFLATE). Defaults to 0.
      control_schema_version: Version of the control file schema required by this invocation
          (1, 2, or 3). Defaults to 1.
      declare_resolved_symlinks: Whether to declare and emit `resolved_symlinks.json` when any
          bundle symlinks or symlink trees are present.
      embedding: Whether outputs are being bundled to be embedded.
      extra_input_files: Extra files to include in the bundling action.
      ipa_post_processor: A file that acts as a bundle post processing tool. May be `None`.
      mac_exec_group: A String. The exec_group for actions using the mac toolchain.
      output_discriminator: A string to differentiate between different target intermediate files
          or `None`.
      output_file: The file where the final zipped bundle should be created.
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      rule_label: The label of the rule.
      task_outputs: List of bundling task outputs from which to collect the files
        that will be bundled inside the final archive.
      xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.

    Returns:
      A `struct` with:
        - `bundle_symlinks`: List of static bundle-relative `BundleMergeSymlink` structs.
        - `resolved_symlinks_json`: Optional `File` written by bundletool when
          `declare_resolved_symlinks` is `True` and symlinks are present, else `None`.
    """

    label_name = rule_label.name

    control_files = []
    control_zips = []
    control_symlinks = []
    control_symlink_trees = []
    bundle_relative_symlinks = []
    input_files = []

    tree_artifact_is_enabled = apple_xplat_toolchain_info.build_settings.use_tree_artifacts_outputs

    location_to_paths = _archive_paths(
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        embedding = embedding,
        rule_descriptor = rule_descriptor,
        tree_artifact_is_enabled = tree_artifact_is_enabled,
    )
    bundle_root_path = location_to_paths[location_enum.bundle]

    platform_type = platform_prerequisites.platform_type
    invalid_top_level_dirs = _invalid_top_level_directories_for_platform(
        platform_type = platform_type,
    )

    processed_file_target_paths = {}
    seen_symlink_sources = {}
    for task_output in task_outputs:
        for location, parent_dir, files in getattr(task_output, "bundle_files", []):
            if tree_artifact_is_enabled and location == location_enum.archive:
                # These files get relayed via AppleBundleArchiveSupportInfo instead.
                continue

            parent_dir_is_valid = _is_parent_dir_valid(
                invalid_top_level_dirs = invalid_top_level_dirs,
                parent_dir = parent_dir,
            )
            if (invalid_top_level_dirs and not parent_dir_is_valid):
                file_paths = "\n".join([f.path for f in files.to_list()])
                fail(("Error: For %s bundles, the following top level " +
                      "directories are invalid (case-insensitive): %s, check input files:\n%s") %
                     (platform_type, ", ".join(invalid_top_level_dirs), file_paths))

            sources = files.to_list()
            input_files.extend(sources)

            for source in sources:
                target_path = paths.join(location_to_paths[location], parent_dir or "")

                if not source.is_directory:
                    target_path = paths.join(target_path, source.basename)
                    if target_path in processed_file_target_paths:
                        fail(
                            ("Multiple files would be placed at \"%s\" in the bundle, which " +
                             "is not allowed. check input files:\n%s\nand\n%s") %
                            (target_path, source.path, processed_file_target_paths[target_path]),
                        )
                    processed_file_target_paths[target_path] = source.path
                control_files.append(struct(src = source.path, dest = target_path))

        for location, parent_dir, zip_files in getattr(task_output, "bundle_zips", []):
            if tree_artifact_is_enabled and location == location_enum.archive:
                # These zips get relayed via AppleBundleArchiveSupportInfo instead.
                continue

            parent_dir_is_valid = _is_parent_dir_valid(
                invalid_top_level_dirs = invalid_top_level_dirs,
                parent_dir = parent_dir,
            )
            if invalid_top_level_dirs and not parent_dir_is_valid:
                fail(("Error: For %s bundles, the following top level " +
                      "directories are invalid (case-insensitive): %s, check input files:\n%s") %
                     (platform_type, ", ".join(invalid_top_level_dirs)))

            sources = zip_files.to_list()
            input_files.extend(sources)

            for source in sources:
                source_path = source.path
                if not source_path.endswith(".zip") and not source_path.endswith(".ipa"):
                    fail("""
Internal Error: Found a file declared by the Apple rules as a "bundle zip" that is not a zip file: \
{source_path}

This indicates that there is a severe bug in how rules_apple handles the processing of these files.

Please file a bug against the Apple BUILD rules with repro steps.
""".format(source_path = source_path))

                target_path = paths.join(location_to_paths[location], parent_dir or "")
                control_zips.append(struct(src = source_path, dest = target_path))

        task_symlinks = list(getattr(task_output, "bundle_symlinks", []))
        task_symlinks.extend(getattr(task_output, "embedded_bundle_symlinks", []))

        for location, link_source_rel, link_destination, overwrite in task_symlinks:
            if location == location_enum.archive:
                fail("Internal Error: Bundle symlinks cannot target location_enum.archive.")

            normalized_link_source_rel = _normalize_bundle_symlink_path(path = link_source_rel)
            archive_link_source = _normalize_bundle_symlink_path(
                path = paths.join(location_to_paths[location], normalized_link_source_rel),
            )
            if archive_link_source in seen_symlink_sources:
                fail(
                    ("Multiple bundle symlinks would be placed at \"%s\" in the bundle, which " +
                     "is not allowed.") % archive_link_source,
                )
            seen_symlink_sources[archive_link_source] = True

            normalized_bundle_root = _normalize_bundle_symlink_path(
                path = bundle_root_path,
                allow_empty = True,
            )
            if normalized_bundle_root and archive_link_source.startswith(normalized_bundle_root + "/"):
                bundle_rel_source = archive_link_source[len(normalized_bundle_root) + 1:]
            else:
                bundle_rel_source = archive_link_source

            control_symlinks.append(struct(
                link_source = archive_link_source,
                link_destination = link_destination,
                overwrite_file_at_destination = overwrite,
            ))
            bundle_relative_symlinks.append(struct(
                link_source = bundle_rel_source,
                link_destination = link_destination,
                overwrite_file_at_destination = overwrite,
            ))

        for (
            src_file,
            source_location,
            source_prefix_rel,
            target_location,
            target_prefix_rel,
            overwrite,
        ) in getattr(task_output, "bundle_symlink_trees", []):
            if source_location == location_enum.archive or target_location == location_enum.archive:
                fail("Internal Error: Bundle symlink trees cannot target location_enum.archive.")

            normalized_source_prefix_rel = _normalize_bundle_symlink_path(
                path = source_prefix_rel or "",
                allow_empty = True,
            )
            normalized_target_prefix_rel = _normalize_bundle_symlink_path(
                path = target_prefix_rel or "",
                allow_empty = True,
            )
            input_files.append(src_file)
            control_symlink_trees.append(struct(
                src = src_file.path,
                link_source_prefix = _normalize_bundle_symlink_path(
                    path = paths.join(
                        location_to_paths[source_location],
                        normalized_source_prefix_rel,
                    ),
                    allow_empty = True,
                ),
                link_target_prefix = _normalize_bundle_symlink_path(
                    path = paths.join(
                        location_to_paths[target_location],
                        normalized_target_prefix_rel,
                    ),
                    allow_empty = True,
                ),
                overwrite_file_at_destination = overwrite,
            ))

    if (platform_type == "macos" and
        rule_descriptor.product_type == apple_product_type.framework):
        macos_symlinks = symlink_support.macos_framework_versioned_symlinks(
            bundle_path = bundle_root_path,
            control_files = control_files,
            control_zips = control_zips,
        )
        seen_bundle_relative_sources = {
            s.link_source: True
            for s in bundle_relative_symlinks
        }
        for idx, control_symlink in enumerate(macos_symlinks.control_symlinks):
            rel_symlink = macos_symlinks.bundle_relative_symlinks[idx]
            if rel_symlink.link_source not in seen_bundle_relative_sources:
                seen_bundle_relative_sources[rel_symlink.link_source] = True
                bundle_relative_symlinks.append(rel_symlink)
            if control_symlink.link_source not in seen_symlink_sources:
                seen_symlink_sources[control_symlink.link_source] = True
                control_symlinks.append(control_symlink)

    control_symlinks = sorted(
        control_symlinks,
        key = lambda s: (s.link_source, s.link_destination, s.overwrite_file_at_destination),
    )
    bundle_relative_symlinks = sorted(
        bundle_relative_symlinks,
        key = lambda s: (s.link_source, s.link_destination, s.overwrite_file_at_destination),
    )
    control_symlink_trees = sorted(
        control_symlink_trees,
        key = lambda t: (
            t.link_source_prefix,
            t.link_target_prefix,
            t.src,
            t.overwrite_file_at_destination,
        ),
    )

    has_symlinks = bool(control_symlinks or control_symlink_trees)
    if tree_artifact_is_enabled and ipa_post_processor and has_symlinks:
        fail("""
Error: Target {label} cannot combine `ipa_post_processor` with bundle symlinks in tree-artifact mode.
""".format(label = str(rule_label)))
    if tree_artifact_is_enabled and codesigning_command and has_symlinks:
        fail("""
Error: Target {label} cannot combine bundle symlinks with legacy code signing in tree-artifact mode; enable `--features=disable_legacy_signing`.
""".format(label = str(rule_label)))
    bundle_root_prefix = (bundle_root_path or None) if has_symlinks else None
    resolved_symlinks_output = None
    if has_symlinks and declare_resolved_symlinks:
        resolved_symlinks_output = intermediates.file(
            actions = actions,
            target_name = label_name,
            output_discriminator = output_discriminator,
            file_name = "resolved_symlinks.json",
        )

    if embedding:
        control_file_name = "embedding_bundletool_control.json"
    else:
        control_file_name = "bundletool_control.json"

    bundletool_inputs = input_files + extra_input_files

    if tree_artifact_is_enabled:
        bundling_support.generate_tree_artifact_bundle_action(
            actions = actions,
            allow_macos_framework_symlinks = (platform_type == "macos"),
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_platform_info = platform_prerequisites.apple_platform_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_root_prefix = bundle_root_prefix,
            bundletool_inputs = depset(bundletool_inputs),
            code_signing_commands = codesigning_command or "",
            codesigning_config = codesigning_config,
            control_file_name = control_file_name,
            control_merge_files = control_files,
            control_merge_symlink_trees = control_symlink_trees,
            control_merge_symlinks = control_symlinks,
            control_merge_zips = control_zips,
            control_schema_version = control_schema_version,
            label_name = label_name,
            mac_exec_group = mac_exec_group,
            mnemonic = "BundleTreeApp",
            output_archive = output_file,
            output_discriminator = output_discriminator,
            post_processor = ipa_post_processor,
            progress_message = "Bundling, processing and signing %s" % label_name,
            resolved_symlinks_output = resolved_symlinks_output,
            xcode_config = platform_prerequisites.xcode_version_config,
            xplat_exec_group = xplat_exec_group,
        )
    else:
        enable_zip64_support = False
        bundling_support.generate_bundle_archive_action(
            actions = actions,
            allow_macos_framework_symlinks = (platform_type == "macos"),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_root_prefix = bundle_root_prefix,
            bundletool_inputs = depset(bundletool_inputs),
            compression_level = compression_level,
            control_file_name = control_file_name,
            control_merge_files = control_files,
            control_merge_symlink_trees = control_symlink_trees,
            control_merge_symlinks = control_symlinks,
            control_merge_zips = control_zips,
            control_schema_version = control_schema_version,
            enable_zip64_support = enable_zip64_support,
            label_name = label_name,
            mnemonic = "BundleApp",
            output_archive = output_file,
            output_discriminator = output_discriminator,
            progress_message = "Bundling %s" % label_name,
            resolved_symlinks_output = resolved_symlinks_output,
            xplat_exec_group = xplat_exec_group,
        )

    return struct(
        bundle_symlinks = bundle_relative_symlinks,
        resolved_symlinks_json = resolved_symlinks_output,
    )

def _bundle_and_sign_archive(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        archive_codesigning_path,
        bundle_extension,
        bundle_name,
        cc_configured_features,
        declare_resolved_symlinks = False,
        embedding = False,
        entitlements,
        frameworks_path,
        ipa_post_processor,
        mac_exec_group,
        output_archive,
        output_discriminator,
        platform_prerequisites,
        process_and_sign_template,
        provisioning_profile,
        rule_descriptor,
        rule_label,
        task_outputs,
        transitive_signed_frameworks,
        unprocessed_archive_file_name,
        xplat_exec_group):
    """Bundles an archive directly with bundletool or via an intermediate archive and ProcessAndSign.

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
        apple_xplat_toolchain_info: A AppleXPlatToolsToolchainInfo provider.
        archive_codesigning_path: The path to the bundle inside the archive for codesigning.
        bundle_extension: The extension for the bundle.
        bundle_name: The name of the output bundle.
        cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
            from the rule implementation function.
        declare_resolved_symlinks: Whether bundletool should declare and emit a
            `resolved_symlinks.json` artifact when symlinks are present.
        embedding: Whether this archive is being created for embedding into another bundle.
        entitlements: The entitlements file to sign with. Can be `None` if one was not provided.
        frameworks_path: The path to the Frameworks directory inside the archive.
        ipa_post_processor: A file that acts as a bundle post processing tool. May be `None`.
        mac_exec_group: A String. The exec_group for actions using the mac toolchain.
        output_archive: The file representing the final bundled, post-processed and signed archive.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        platform_prerequisites: Struct containing information on the platform being targeted.
        process_and_sign_template: A template for a shell script to process and sign as a file.
        provisioning_profile: File for the provisioning profile.
        rule_descriptor: A rule descriptor for platform and product types from the rule context.
        rule_label: The label of the target being analyzed.
        task_outputs: The outputs of the bundling tasks used to process this target's bundle.
        transitive_signed_frameworks: Depset of already-signed framework paths.
        unprocessed_archive_file_name: Filename for the intermediate unprocessed archive when
            `ProcessAndSign` is used.
        xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.
    """
    codesigning_config = codesigning_support.resolve_codesigning_config(
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        force_sign_on_mac = bool(ipa_post_processor),
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
    )

    # Without an `ipa_post_processor` or any signing to do, `BundleApp` writes the final archive
    # itself, so the intermediate archive and `ProcessAndSign` are not needed.
    direct_bundle_archive = False
    codesigning_command = None
    if not ipa_post_processor:
        codesigning_command = codesigning_support.codesigning_command(
            bundle_path = archive_codesigning_path,
            build_settings = apple_xplat_toolchain_info.build_settings,
            cc_configured_features = cc_configured_features,
            codesigning_config = codesigning_config,
            entitlements = entitlements,
            frameworks_path = frameworks_path,
            label_name = rule_label.name,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            signed_frameworks = transitive_signed_frameworks,
        )
        direct_bundle_archive = not codesigning_command

    if direct_bundle_archive:
        should_compress = codesigning_support.should_compress_archive(
            build_settings = apple_xplat_toolchain_info.build_settings,
            platform_prerequisites = platform_prerequisites,
        )
        return _bundle_task_output_files(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            compression_level = 6 if should_compress else 0,
            control_schema_version = 2,
            declare_resolved_symlinks = declare_resolved_symlinks,
            embedding = embedding,
            ipa_post_processor = ipa_post_processor,
            mac_exec_group = mac_exec_group,
            output_discriminator = output_discriminator,
            output_file = output_archive,
            platform_prerequisites = platform_prerequisites,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            task_outputs = task_outputs,
            xplat_exec_group = xplat_exec_group,
        )
    else:
        # This output, while an intermediate artifact not exposed through the AppleBundleInfo
        # provider, is used by Tulsi for custom processing logic. (b/120221708)
        unprocessed_archive = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = unprocessed_archive_file_name,
        )
        bundle_result = _bundle_task_output_files(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            declare_resolved_symlinks = declare_resolved_symlinks,
            embedding = embedding,
            ipa_post_processor = ipa_post_processor,
            mac_exec_group = mac_exec_group,
            output_discriminator = output_discriminator,
            output_file = unprocessed_archive,
            platform_prerequisites = platform_prerequisites,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            task_outputs = task_outputs,
            xplat_exec_group = xplat_exec_group,
        )

        output_archive_root_path = outputs.root_path_from_archive(archive = output_archive)

        codesigning_support.post_process_and_sign_archive_action(
            actions = actions,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            archive_codesigning_path = archive_codesigning_path,
            cc_configured_features = cc_configured_features,
            codesigning_config = codesigning_config,
            entitlements = entitlements,
            frameworks_path = frameworks_path,
            input_archive = unprocessed_archive,
            ipa_post_processor = ipa_post_processor,
            label_name = rule_label.name,
            mac_exec_group = mac_exec_group,
            output_archive = output_archive,
            output_archive_root_path = output_archive_root_path,
            output_discriminator = output_discriminator,
            platform_prerequisites = platform_prerequisites,
            process_and_sign_template = process_and_sign_template,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            signed_frameworks = transitive_signed_frameworks,
            signing_command_lines = codesigning_command,
            xplat_exec_group = xplat_exec_group,
        )
        return bundle_result

def _bundle_post_process_and_sign(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_extension,
        bundle_name,
        cc_configured_features,
        declare_resolved_symlinks = False,
        entitlements,
        ipa_post_processor,
        mac_exec_group,
        output_archive,
        output_discriminator,
        platform_prerequisites,
        predeclared_outputs,
        process_and_sign_template,
        provisioning_profile,
        rule_descriptor,
        rule_label,
        task_outputs,
        xplat_exec_group):
    """Bundles, post-processes and signs the files in task_outputs.

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
        apple_xplat_toolchain_info: A AppleXPlatToolsToolchainInfo provider.
        bundle_extension: The extension for the bundle.
        bundle_name: The name of the output bundle.
        cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
            from the rule implementation function.
        declare_resolved_symlinks: Whether bundletool should declare and emit a
            `resolved_symlinks.json` artifact when symlinks are present.
        entitlements: The entitlements file to sign with. Can be `None` if one was not provided.
        ipa_post_processor: A file that acts as a bundle post processing tool. May be `None`.
        mac_exec_group: A String. The exec_group for actions using the mac toolchain.
        output_archive: The file representing the final bundled, post-processed and signed archive.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        platform_prerequisites: Struct containing information on the platform being targeted.
        predeclared_outputs: Outputs declared by the owning context. Typically from `ctx.outputs`.
        process_and_sign_template: A template for a shell script to process and sign as a file.
        provisioning_profile: File for the provisioning profile.
        rule_descriptor: A rule descriptor for platform and product types from the rule context.
        rule_label: The label of the target being analyzed.
        task_outputs: The outputs of the bundling tasks used to process this target's bundle.
        xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.

    Returns:
        A `struct` with `bundle_symlinks` (sorted bundle-relative symlink entries),
        `providers` (list of providers created during bundling, which may be empty), and
        `resolved_symlinks_json` (the emitted `resolved_symlinks.json` `File`, or `None`).
    """
    tree_artifact_is_enabled = apple_xplat_toolchain_info.build_settings.use_tree_artifacts_outputs
    archive_paths = _archive_paths(
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        rule_descriptor = rule_descriptor,
        tree_artifact_is_enabled = tree_artifact_is_enabled,
    )
    bundling_providers = []
    signed_frameworks_depsets = []
    for task_output in task_outputs:
        if hasattr(task_output, "signed_frameworks"):
            signed_frameworks_depsets.append(task_output.signed_frameworks)
    transitive_signed_frameworks = depset(transitive = signed_frameworks_depsets)

    if tree_artifact_is_enabled:
        bundle_files_for_xcarchive = []
        bundle_zips_for_xcarchive = []

        for task_output in task_outputs:
            for location, parent_dir, files in getattr(task_output, "bundle_files", []):
                if location == location_enum.archive:
                    bundle_files_for_xcarchive.append((parent_dir, files))

            for location, parent_dir, zip_files in getattr(task_output, "bundle_zips", []):
                if location == location_enum.archive:
                    bundle_zips_for_xcarchive.append((parent_dir, zip_files))

        bundling_providers.append(
            new_applebundlearchivesupportinfo(
                bundle_files = bundle_files_for_xcarchive,
                bundle_zips = bundle_zips_for_xcarchive,
            ),
        )

        codesigning_config = codesigning_support.resolve_codesigning_config(
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            force_sign_on_mac = bool(ipa_post_processor),
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
        )
        codesigning_command = codesigning_support.codesigning_command(
            build_settings = apple_xplat_toolchain_info.build_settings,
            cc_configured_features = cc_configured_features,
            codesigning_config = codesigning_config,
            entitlements = entitlements,
            frameworks_path = archive_paths[location_enum.framework],
            label_name = rule_label.name,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            signed_frameworks = transitive_signed_frameworks,
        )

        extra_input_files = []
        if codesigning_command:
            if entitlements:
                extra_input_files.append(entitlements)

            if codesigning_config.use_mobileprovision:
                extra_input_files.append(provisioning_profile)

        primary_bundle_result = _bundle_task_output_files(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            codesigning_command = codesigning_command,
            codesigning_config = codesigning_config,
            declare_resolved_symlinks = declare_resolved_symlinks,
            extra_input_files = extra_input_files,
            ipa_post_processor = ipa_post_processor,
            mac_exec_group = mac_exec_group,
            output_discriminator = output_discriminator,
            output_file = output_archive,
            platform_prerequisites = platform_prerequisites,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            task_outputs = task_outputs,
            xplat_exec_group = xplat_exec_group,
        )

        actions.write(
            output = predeclared_outputs.archive,
            content = "This is dummy file because tree artifacts are enabled",
        )
    else:
        primary_bundle_result = _bundle_and_sign_archive(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            archive_codesigning_path = archive_paths[location_enum.bundle],
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            cc_configured_features = cc_configured_features,
            declare_resolved_symlinks = declare_resolved_symlinks,
            entitlements = entitlements,
            frameworks_path = archive_paths[location_enum.framework],
            ipa_post_processor = ipa_post_processor,
            mac_exec_group = mac_exec_group,
            output_archive = output_archive,
            output_discriminator = output_discriminator,
            platform_prerequisites = platform_prerequisites,
            process_and_sign_template = process_and_sign_template,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            task_outputs = task_outputs,
            transitive_signed_frameworks = transitive_signed_frameworks,
            unprocessed_archive_file_name = "unprocessed_archive.zip",
            xplat_exec_group = xplat_exec_group,
        )

        has_different_embedding_archive = outputs.has_different_embedding_archive(
            build_settings = apple_xplat_toolchain_info.build_settings,
            rule_descriptor = rule_descriptor,
        )
        if has_different_embedding_archive:
            embedding_archive = outputs.archive_for_embedding(
                actions = actions,
                build_settings = apple_xplat_toolchain_info.build_settings,
                bundle_extension = bundle_extension,
                bundle_name = bundle_name,
                label_name = rule_label.name,
                predeclared_outputs = predeclared_outputs,
                rule_descriptor = rule_descriptor,
            )
            embedding_archive_paths = _archive_paths(
                bundle_extension = bundle_extension,
                bundle_name = bundle_name,
                embedding = True,
                rule_descriptor = rule_descriptor,
                tree_artifact_is_enabled = tree_artifact_is_enabled,
            )
            _bundle_and_sign_archive(
                actions = actions,
                apple_mac_toolchain_info = apple_mac_toolchain_info,
                apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                archive_codesigning_path = embedding_archive_paths[location_enum.bundle],
                bundle_extension = bundle_extension,
                bundle_name = bundle_name,
                cc_configured_features = cc_configured_features,
                declare_resolved_symlinks = False,
                embedding = True,
                entitlements = entitlements,
                frameworks_path = embedding_archive_paths[location_enum.framework],
                ipa_post_processor = ipa_post_processor,
                mac_exec_group = mac_exec_group,
                output_archive = embedding_archive,
                output_discriminator = output_discriminator,
                platform_prerequisites = platform_prerequisites,
                process_and_sign_template = process_and_sign_template,
                provisioning_profile = provisioning_profile,
                rule_descriptor = rule_descriptor,
                rule_label = rule_label,
                task_outputs = task_outputs,
                transitive_signed_frameworks = transitive_signed_frameworks,
                unprocessed_archive_file_name = "unprocessed_embedded_archive.zip",
                xplat_exec_group = xplat_exec_group,
            )

    return struct(
        bundle_symlinks = primary_bundle_result.bundle_symlinks,
        providers = bundling_providers,
        resolved_symlinks_json = primary_bundle_result.resolved_symlinks_json,
    )

def _process(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_extension,
        bundle_name,
        bundle_post_process_and_sign = True,
        bundling_tasks,
        cc_configured_features,
        entitlements = None,
        ipa_post_processor = None,
        mac_exec_group,
        output_discriminator = None,
        platform_prerequisites,
        predeclared_outputs,
        process_and_sign_template,
        provisioning_profile = None,
        rule_descriptor,
        rule_label,
        xplat_exec_group):
    """Processes a list of bundling tasks that provide the files to be bundled.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
      apple_xplat_toolchain_info: A AppleXPlatToolsToolchainInfo provider.
      bundle_extension: The extension for the bundle.
      bundle_name: The name of the output bundle.
      bundle_post_process_and_sign: If the process action should also post process and sign after
          calling the implementation of every bundling task. Defaults to True.
      bundling_tasks: The list of bundling tasks to process to construct the complete bundle.
      cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
          to capture the rule ctx for a deferred `cc_common.configure_features(...)` call.
      entitlements: The entitlements file to sign with. Can be `None` if one was not provided.
      ipa_post_processor: A file that acts as a bundle post processing tool. Defaults to `None`.
      mac_exec_group: A String. The exec_group for actions using the mac toolchain.
      output_discriminator: A string to differentiate between different target intermediate files
          or `None`.
      platform_prerequisites: Struct containing information on the platform being targeted.
      predeclared_outputs: Outputs declared by the owning context. Typically from `ctx.outputs`.
      process_and_sign_template: A template for a shell script to process and sign as a file.
      provisioning_profile: File for the provisioning profile.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      rule_label: The label of the target being analyzed.
      xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.

    Returns:
      A `struct` with the results of the processing. The files to make outputs of
      the rule are contained under the `output_files` field, the providers to
      return are contained under the `providers` field, a dictionary containing
      any additional output groups is in the `output_groups` field,
      `bundle_symlinks` holds the bundle-relative symlinks created for the
      target, and `bundle_signed` indicates whether build-time signing signed
      the top-level bundle.
    """

    raw_task_outputs = [p() for p in bundling_tasks]
    has_deferred_dossier = any([
        hasattr(task_output, "deferred_codesigning_dossier")
        for task_output in raw_task_outputs
    ])
    providers = []
    bundle_symlinks = []
    resolved_symlinks_json = None

    if bundle_post_process_and_sign:
        output_archive = outputs.archive(
            actions = actions,
            build_settings = apple_xplat_toolchain_info.build_settings,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            output_discriminator = output_discriminator,
            predeclared_outputs = predeclared_outputs,
        )
        bundling_result = _bundle_post_process_and_sign(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            cc_configured_features = cc_configured_features,
            declare_resolved_symlinks = has_deferred_dossier,
            entitlements = entitlements,
            ipa_post_processor = ipa_post_processor,
            mac_exec_group = mac_exec_group,
            output_archive = output_archive,
            output_discriminator = output_discriminator,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            process_and_sign_template = process_and_sign_template,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            task_outputs = raw_task_outputs,
            xplat_exec_group = xplat_exec_group,
        )
        providers.extend(bundling_result.providers)
        bundle_symlinks = bundling_result.bundle_symlinks
        resolved_symlinks_json = bundling_result.resolved_symlinks_json
        transitive_output_files = [depset([output_archive])]
    else:
        transitive_output_files = []

    task_outputs = []
    for raw_task_output in raw_task_outputs:
        if hasattr(raw_task_output, "deferred_codesigning_dossier"):
            task_outputs.append(
                raw_task_output.deferred_codesigning_dossier(
                    symlinks_json = resolved_symlinks_json,
                ),
            )
        elif hasattr(raw_task_output, "deferred_providers"):
            providers.extend(
                raw_task_output.deferred_providers(
                    bundle_symlinks = bundle_symlinks,
                ),
            )
            task_outputs.append(raw_task_output)
        else:
            task_outputs.append(raw_task_output)

    output_group_dicts = []
    for task_output in task_outputs:
        if hasattr(task_output, "providers"):
            providers.extend(task_output.providers)
        if hasattr(task_output, "output_files"):
            transitive_output_files.append(task_output.output_files)
        if hasattr(task_output, "output_groups"):
            output_group_dicts.append(task_output.output_groups)

    bundle_signed = (
        bundle_post_process_and_sign and
        codesigning_support.will_sign_top_level_bundle(
            build_settings = apple_xplat_toolchain_info.build_settings,
            cc_configured_features = cc_configured_features,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
        )
    )

    return struct(
        bundle_signed = bundle_signed,
        bundle_symlinks = bundle_symlinks,
        output_files = depset(transitive = transitive_output_files),
        output_groups = outputs.merge_output_groups(*output_group_dicts),
        providers = providers,
    )

apple_bundler = struct(
    process = _process,
)
