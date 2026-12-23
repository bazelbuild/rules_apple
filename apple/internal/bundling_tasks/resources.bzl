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

"""Bundling Task implementations for resource processing.

Resources are processed according to type, by a series of methods that deal with the specifics for
each resource type. Each of this methods returns a struct, which always have a `files` field
containing resource tuples as described in apple_bundler.bzl. Optionally, the structs can also have
an `infoplists` field containing a list of plists that should be merged into the root Info.plist.
"""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@build_bazel_rules_apple//apple:providers.bzl",
    "AppleResourceLocalesInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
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
    "new_applerunfilesinfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "@build_bazel_rules_apple//apple/internal:resources.bzl",
    "CACHEABLE_PROVIDER_FIELD_TO_ACTION",
    "resources",
)
load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)
load(
    "@build_bazel_rules_apple//apple/internal/bundling_tasks/support:resources_support.bzl",
    "resources_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:bundle_paths.bzl",
    "bundle_paths",
)

visibility("@build_bazel_rules_apple//apple/...")

_PROCESSED_FIELDS = CACHEABLE_PROVIDER_FIELD_TO_ACTION.keys()

# Map of resource provider fields to a tuple that contains the method to use to process those
# resources and a boolean indicating whether the Swift module is required for that processing.
_PROVIDER_FIELD_TO_ACTION = {
    field: (bucket.process, bucket.requires_swift_module)
    for field, bucket in resources_support.buckets.items()
}

def _merge_root_infoplists(
        *,
        actions,
        out_infoplist,
        output_discriminator,
        platform_prerequisites,
        rule_descriptor,
        rule_label,
        **kwargs):
    """Registers the root Info.plist generation action.

    Args:
      actions: The actions provider from `ctx.actions`.
      out_infoplist: Reference to the output Info plist.
      output_discriminator: A string to differentiate between different target intermediate files
          or `None`.
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      rule_label: The label of the target being analyzed.
      **kwargs: Extra parameters forwarded into the merge_root_infoplists action.

    Returns:
      A list of tuples as described in apple_bundler.bzl with the Info.plist file
      reference and the PkgInfo file if required.
    """
    files = [out_infoplist]

    out_pkginfo = None
    if rule_descriptor.requires_pkginfo:
        out_pkginfo = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = "PkgInfo",
        )
        files.append(out_pkginfo)

    resource_actions.merge_root_infoplists(
        actions = actions,
        output_plist = out_infoplist,
        output_pkginfo = out_pkginfo,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        rule_label = rule_label,
        **kwargs
    )

    location = location_enum.content
    if platform_prerequisites.platform_type == "macos" and rule_descriptor.product_type == apple_product_type.framework:
        location = location_enum.resource

    return [(location, None, depset(direct = files))]

def _expand_owners(*, owners):
    """Converts a depset of `(resource_identity, owner)` pairs to a dict of identity to owners.

    Args:
      owners: A depset of `(resource_identity, owner)` pairs where each identity is produced by
          `resources_support.file_identity`.
    """
    dict = {}
    for resource, owner in owners.to_list():
        if owner:
            dict.setdefault(resource, {})[owner] = None
    return dict

def _expand_processed_origins(*, processed_origins):
    """Converts a depset of `(processed_identity, (source_bucket, origin_identities))` to a dict.

    Args:
      processed_origins: A depset of `(processed_identity, (source_bucket, origin_identities))`
          pairs where each identity is produced by `resources_support.file_identity`.
    """
    processed_origins_dict = {}
    for processed_identity, origin_entry in processed_origins.to_list():
        processed_origins_dict[processed_identity] = origin_entry
    return processed_origins_dict

def _new_processed_deduplication_state():
    """Returns empty processed-resource deduplication state shared across all fields of a bundle."""
    return struct(
        # `(dedup_key, origin_identities_tuple)` pairs for resources already kept.
        origin_tuples = set(),
        # `(dedup_key, origin_identity)` pairs for resources already kept.
        origin_identities = set(),
    )

def _deduplicate(
        *,
        avoid_owners,
        avoid_provider,
        field,
        locales_dropped,
        locales_included,
        locales_requested,
        owners,
        processed_origins,
        processed_deduplication_state,
        resources_provider):
    """Deduplicates and returns resources between 2 providers for a given field.

    Deduplication happens by comparing the target path of a file and the files
    themselves. If there are 2 resources with the same target path but different
    contents, the files will not be deduplicated.

    This approach is naïve in the sense that it deduplicates resources too
    aggressively. We also need to compare the target that references the
    resources so that they are not deduplicated if they are referenced within
    multiple binary-containing bundles.

    Args:
      avoid_owners: The owners map for avoid_provider computed by _expand_owners.
      avoid_provider: The provider with the resources to avoid bundling.
      field: The field to deduplicate resources on.
      locales_dropped: The locales dropped from the bundle.
      locales_included: The locales included in the bundle.
      locales_requested: The locales to include in the bundle.
      resources_provider: The provider with the resources to be bundled.
      owners: The owners map for resources_provider computed by _expand_owners.
      processed_origins: The processed resources map for resources_provider computed by
          _expand_processed_origins.
      processed_deduplication_state: State from _new_processed_deduplication_state() shared across
          fields, holding flat sets keyed by `(parent_dir, swift_module, source bucket)` and
          zero-`File` origin identities so top-level resources and library-processed resources are
          not bundled twice.

    Returns:
      A list of tuples with the resources present in avoid_providers removed from
      resources_providers.
    """

    avoid_dict = {}
    if avoid_provider and hasattr(avoid_provider, field):
        for parent_dir, swift_module, files in getattr(avoid_provider, field):
            key = (parent_dir or "", swift_module or "")
            avoid_dict.setdefault(key, set()).update([
                resources_support.file_identity(x)
                for x in files.to_list()
            ])

    # Get the resources to keep, compare them to the avoid_dict under the same
    # key, and remove the duplicated file references. Then recreate the original
    # tuple with only the remaining files, if any.
    deduped_tuples = []

    for parent_dir, swift_module, files in getattr(resources_provider, field):
        key = (parent_dir or "", swift_module or "")

        # Set of zero-`File` canonical identities marking files already seen to deduplicate
        # generated files that may appear more than once across split architectures without
        # conflating distinct producers sharing a `short_path`.
        multi_architecture_deduplication_set = set()

        deduped_files = []
        for to_bundle_file in files.to_list():
            short_path = to_bundle_file.short_path
            identity = resources_support.file_identity(to_bundle_file)
            if identity in multi_architecture_deduplication_set:
                continue
            if locales_requested:
                locale = bundle_paths.locale_for_path(short_path)
                if locale in locales_requested:
                    locales_included.add(locale)
                elif locale != None:
                    locales_dropped.add(locale)
                    continue
            multi_architecture_deduplication_set.add(identity)
            if key in avoid_dict and identity in avoid_dict[key]:
                # If the resource file is present in the provider of resources to avoid, we compare
                # the owners of the resource through the owners dictionaries of the providers. If
                # there are owners present in resources_provider which are not present in
                # avoid_provider, it means that there is at least one target that declares usage of
                # the resource which is not accounted for in avoid_provider. If this is the case, we
                # add the resource to be bundled in the bundle represented by resource_provider.
                deduped_owners = [
                    o
                    for o in owners[identity]
                    if o not in avoid_owners[identity]
                ]
                if not deduped_owners:
                    continue

            if field == "processed" or field in _PROCESSED_FIELDS:
                # Key by `(parent_dir, swift_module, source bucket)` together with zero-`File`
                # canonical origin identities so:
                # - Two resources sharing an origin file in different source buckets (for example,
                #   `MyRes.bundle/Info.plist` from `infoplists` vs. `MyRes.bundle/template.plist`
                #   from `plists`) never drop each other.
                # - Distinct files sharing a `short_path` across configuration transitions (such as
                #   a source file vs. a generated file, or two rules declaring the same relative
                #   path) are never conflated.
                # - Generated directory TreeArtifacts (such as `.xcdatamodel` without a trailing
                #   slash) deduplicate cleanly without filename projection.
                # Fields are visited alphabetically, so raw top-level `datamodels`, `infoplists`,
                # `plists`, and `pngs` run before `"processed"` and record only single-file
                # origins: a compiled output built from one origin (such as a single-file
                # `.xcdatamodeld` from a module-less library) is dropped in favor of the top-level
                # copy, while multi-origin compiled outputs only deduplicate against matching
                # origin tuples. Fields visited after `"processed"` (such as `strings`) skip any
                # origin identity already recorded by a kept compiled output.
                if field == "processed":
                    source_bucket, origin_identities = processed_origins[identity]
                    dedup_key = (parent_dir or "", swift_module or "", source_bucket)
                    origin_tuple_key = (dedup_key, origin_identities)
                    if origin_tuple_key in processed_deduplication_state.origin_tuples:
                        continue
                    processed_deduplication_state.origin_tuples.add(origin_tuple_key)
                    for origin_identity in origin_identities:
                        processed_deduplication_state.origin_identities.add(
                            (dedup_key, origin_identity),
                        )
                else:
                    dedup_key = (parent_dir or "", swift_module or "", field)
                    origin_identity_key = (dedup_key, identity)
                    if origin_identity_key in processed_deduplication_state.origin_identities:
                        continue
                    processed_deduplication_state.origin_tuples.add((dedup_key, (identity,)))
                    processed_deduplication_state.origin_identities.add(origin_identity_key)

            deduped_files.append(to_bundle_file)

        if deduped_files:
            deduped_tuples.append((parent_dir, swift_module, depset(deduped_files)))

    return deduped_tuples

def _locales_requested(*, build_settings, config_vars, resource_locales):
    """Determines which locales to include when resource actions.

    If `build_settings.locales_to_include` is non-empty or the user has specified
    "apple.locales_to_include", we use those. Otherwise if there is an
    allow list specified in the `resource_locales` attribute we use those.
    Otherwise we don't filter.
    'Base' is included by default to any given list of locales to include.

    Args:
        build_settings: A `dict`-like struct describing build settings.
        config_vars: A dictionary (String to String) of config variables. Typically from `ctx.var`.
        resource_locales: An allow list of locales to be included in the bundle.

    Returns:
        A Starlark set of locales to include or None if all should be included.
    """
    if build_settings.locales_to_include:
        requested_locales = build_settings.locales_to_include
    else:
        requested_locales = config_vars.get("apple.locales_to_include")
    if requested_locales != None:
        return set(["Base"] + [x.strip() for x in requested_locales.split(",")])
    elif resource_locales != None:
        return set(["Base"] + resource_locales[AppleResourceLocalesInfo].locales_to_include)
    else:
        return None

def _validate_processed_locales(
        *,
        label,
        locales_dropped,
        locales_included,
        locales_requested,
        warning_handler):
    """Emits a warning if locales were dropped and any requested locales were unmatched."""
    if locales_dropped:
        # Display a warning if a locale was dropped and there are unfulfilled locale requests; it
        # could mean that the user made a mistake in defining the locales they want to keep.
        if locales_requested != locales_included:
            unused_locales = locales_requested - locales_included
            warning_handler(
                str(label) + " did not have resources that matched " +
                str(unused_locales) + " in locale filter. Please verify " +
                "apple.locales_to_include or your bundle's resource_locales is defined properly.",
            )

def _collect_strings_for_validation(
        *,
        files,
        matched_allowlist_entries,
        seen_paths,
        skipped_files,
        strings_to_validate):
    """Collects non-allowlisted `.strings`/`.stringsdict` files for batched validation."""
    for file in files.to_list():
        if not file.basename.endswith((".strings", ".stringsdict")):
            continue
        short_path = file.short_path
        if short_path in seen_paths:
            continue
        seen_paths.add(short_path)
        matched_entry = resource_actions.match_unvalidated_strings_allowlist(short_path)
        if matched_entry:
            matched_allowlist_entries.add(matched_entry)
            skipped_files.add(short_path)
            continue
        strings_to_validate.append(file)

def _normalize_provider(
        *,
        avoid_provider = None,
        locales_dropped = None,
        locales_included = None,
        locales_requested,
        resource_provider):
    """Deduplicates and locale-filters all populated buckets of an `AppleResourceInfo` provider.

    Args:
      avoid_provider: Optional `AppleResourceInfo` provider whose owned resources should be avoided.
      locales_dropped: Optional mutable `set` accumulator for dropped locales.
      locales_included: Optional mutable `set` accumulator for included locales.
      locales_requested: Optional `set` of requested locales from `_locales_requested`, or `None`.
      resource_provider: Optional `AppleResourceInfo` provider to normalize.

    Returns:
      A `struct(buckets = {field: [(parent_dir, swift_module, files_depset), ...]},
      processed_origins = {processed_identity: (source_bucket, origin_identities)})`.
    """
    if not resource_provider:
        return struct(
            buckets = {},
            processed_origins = {},
        )

    if locales_included == None:
        locales_included = set(["Base"])
    if locales_dropped == None:
        locales_dropped = set()

    # Precompute owners, avoid_owners, and processed_origins to avoid duplicate work in _deduplicate.
    avoid_owners = {}
    if avoid_provider:
        avoid_owners = _expand_owners(owners = avoid_provider.owners)
    owners = _expand_owners(owners = resource_provider.owners)
    raw_processed_origins = getattr(resource_provider, "processed_origins", None)
    if raw_processed_origins:
        processed_origins = _expand_processed_origins(
            processed_origins = raw_processed_origins,
        )
    else:
        processed_origins = {}

    # Create the deduplication map for library processable resources to be referenced across fields
    # for the purposes of deduplicating top level resources and multiple library scoped resources.
    processed_deduplication_state = _new_processed_deduplication_state()
    buckets = {}

    for field in resources.populated_resource_fields(resource_provider):
        deduplicated = _deduplicate(
            avoid_owners = avoid_owners,
            avoid_provider = avoid_provider,
            field = field,
            locales_dropped = locales_dropped,
            locales_included = locales_included,
            locales_requested = locales_requested,
            owners = owners,
            processed_deduplication_state = processed_deduplication_state,
            processed_origins = processed_origins,
            resources_provider = resource_provider,
        )
        if deduplicated:
            buckets[field] = deduplicated

    return struct(
        buckets = buckets,
        processed_origins = processed_origins,
    )

def _compile_normalized_buckets(
        *,
        actions,
        additional_forced_root_infoplist_values = [],
        additional_overridable_root_infoplist_values = [],
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        avoid_root_infoplist = False,
        buckets,
        bundle_extension = None,
        bundle_id = None,
        bundle_name = None,
        bundle_verification_targets = [],
        collect_compiled_files_by_field = False,
        environment_plist = None,
        extensionkit_keys_required = False,
        final_provider = None,
        locales_dropped = None,
        locales_included = None,
        locales_requested = None,
        mac_exec_group,
        output_discriminator = None,
        platform_prerequisites,
        primary_icon_name = None,
        resource_locales = None,
        rule_descriptor,
        rule_label,
        runfiles_provider = None,
        settings_bundle = None,
        strings_validation_warnings_collector = None,
        target_module_name = None,
        validate_locales = True,
        version = None,
        version_keys_required = True,
        xplat_exec_group):
    """Compiles already-normalized, already-minimized resource buckets and root Info.plist."""

    # List containing all the files that the Apple bundler will bundle in their
    # configured location.
    bundle_files = []
    bundle_zips = []
    compiled_files_by_field = []
    infoplists = []

    if resource_locales:
        default_lproj = resource_locales[AppleResourceLocalesInfo].default_locale + ".lproj"
    else:
        default_lproj = "en.lproj"

    all_validation_outputs = []
    strings_validation_outputs = []
    should_validate_strings = platform_prerequisites.config_vars["COMPILATION_MODE"] != "opt"
    strings_to_validate = []
    seen_validation_paths = set()
    matched_allowlist_entries = set()
    skipped_strings_files = set()

    BUG_URL = "https://github.com/bazelbuild/rules_apple/issues/new"

    for field in sorted(buckets.keys()):
        deduplicated = buckets[field]
        processing_func, requires_swift_module = _PROVIDER_FIELD_TO_ACTION[field]

        # Map of `(owning_dir, table_name)` to the set of `.lproj` directories seen for that table,
        # used to verify that every mergeable table defines `default_lproj`.
        mergeable_strings_table_lprojs = {}

        # Map of `(owning_dir, table_name)` to list of merged files for that table. Used for
        # validation at the end so unrelated resource bundles never collide in `VerifyMergeStrings`.
        mergeable_strings_table_files = {}

        for parent_dir, swift_module, files in deduplicated:
            # Aspect-visited `.strings`/`.stringsdict` files move into `"processed"` via a
            # zero-copy noop in non-opt builds (preserving original `File` objects), while
            # top-level and custom-provider strings remain in `"strings"` and mergeable strings
            # remain in `"mergeable_strings"`. `_collect_strings_for_validation` filters by file
            # extension so non-strings artifacts in `"processed"` (such as `.plist` or `.png`)
            # are ignored.
            if should_validate_strings and field in ("processed", "strings", "mergeable_strings"):
                _collect_strings_for_validation(
                    files = files,
                    matched_allowlist_entries = matched_allowlist_entries,
                    seen_paths = seen_validation_paths,
                    skipped_files = skipped_strings_files,
                    strings_to_validate = strings_to_validate,
                )

            lproj_dir = None
            owning_dir = None
            if field == "mergeable_strings":
                if not files:
                    fail("No files found for parent_dir: %s. This is a tooling error, please report a bug %s" % (parent_dir, BUG_URL))
                if not parent_dir:
                    fail("No parent_dir found for files: %s. This is a tooling error, please report a bug %s" % (files, BUG_URL))

                components = parent_dir.split("/")
                lproj_dir = components[-1]
                if not lproj_dir.endswith(".lproj"):
                    fail("No locale found for files in `%s`. All strings files should be in a directory named after the locale (eg. en.lproj)." % parent_dir)

                owning_dir = "/".join(components[:-1])

            processing_args = {
                "actions": actions,
                "apple_mac_toolchain_info": apple_mac_toolchain_info,
                "apple_xplat_toolchain_info": apple_xplat_toolchain_info,
                "bundle_id": bundle_id,
                "files": files,
                "mac_exec_group": mac_exec_group,
                "output_discriminator": output_discriminator,
                "parent_dir": parent_dir,
                "platform_prerequisites": platform_prerequisites,
                "primary_icon_name": primary_icon_name,
                "product_type": rule_descriptor.product_type,
                "rule_label": rule_label,
                "xplat_exec_group": xplat_exec_group,
            }

            # Only pass the Swift module name if the type of resource to process
            # requires it.
            if requires_swift_module:
                processing_args["swift_module"] = swift_module
                if target_module_name != None:
                    processing_args["target_module_name"] = target_module_name

            result = processing_func(**processing_args)
            if hasattr(result, "files"):
                bundle_files.extend(result.files)
                if collect_compiled_files_by_field:
                    compiled_files_by_field.append((field, parent_dir, swift_module, result.files))
                if field == "mergeable_strings":
                    for _, _, file_depset in result.files:
                        for f in file_depset.to_list():
                            table_name = f.basename
                            table_key = (owning_dir, table_name)
                            mergeable_strings_table_lprojs.setdefault(
                                table_key,
                                set(),
                            ).add(lproj_dir)
                            mergeable_strings_table_files.setdefault(
                                table_key,
                                [],
                            ).append(f)
            if hasattr(result, "archives"):
                bundle_zips.extend(result.archives)
            if hasattr(result, "infoplists"):
                infoplists.extend(result.infoplists)
            if hasattr(result, "validation_outputs"):
                all_validation_outputs.extend(result.validation_outputs)

        if field == "mergeable_strings":
            for (owning_dir, table_name), lproj_dirs in sorted(
                mergeable_strings_table_lprojs.items(),
            ):
                # Every mergeable strings table must define a default locale (usually "en.lproj")
                # so the table cannot be missing at runtime in the default language.
                if default_lproj not in lproj_dirs:
                    owning_dir_display = owning_dir or "<bundle root>"
                    expected_path = paths.join(owning_dir, default_lproj, table_name)
                    fail(
                        ("No default locale '%s' found for mergeable strings table '%s' in '%s'. " +
                         "Please define a mergeable strings file producing '%s'.") % (
                            default_lproj,
                            table_name,
                            owning_dir_display,
                            expected_path,
                        ),
                    )

            # This verifies that all of the merged string files have the same top-level keys per
            # locale per `(owning_dir, table_name)`.
            for (owning_dir, table_name), merged_strings_files in (
                mergeable_strings_table_files.items()
            ):
                if len(merged_strings_files) > 1:
                    validation_output = intermediates.file(
                        actions = actions,
                        target_name = rule_label.name,
                        output_discriminator = output_discriminator,
                        file_name = paths.join(
                            "merged_strings",
                            owning_dir,
                            table_name + ".validation",
                        ),
                    )
                    all_validation_outputs.append(validation_output)
                    actions.run(
                        arguments = ["--output", validation_output.path] + [f.path for f in merged_strings_files],
                        env = shared_environment.default_env,
                        exec_group = xplat_exec_group,
                        executable = apple_xplat_toolchain_info.verifystringstool,
                        inputs = merged_strings_files,
                        mnemonic = "VerifyMergeStrings",
                        outputs = [validation_output],
                    )

    if should_validate_strings:
        if settings_bundle:
            # Scan `"processed"` (aspect-visited `apple_resource_bundle`/`objc_library` settings
            # bundles) alongside `"strings"` and `"mergeable_strings"`, keeping prebuilt
            # `apple_bundle_import` settings bundles in `"unprocessed"` excluded (matching `opt`).
            for settings_field in ("processed", "strings", "mergeable_strings"):
                for _, _, files in getattr(settings_bundle, settings_field, None) or []:
                    _collect_strings_for_validation(
                        files = files,
                        matched_allowlist_entries = matched_allowlist_entries,
                        seen_paths = seen_validation_paths,
                        skipped_files = skipped_strings_files,
                        strings_to_validate = strings_to_validate,
                    )

        if matched_allowlist_entries:
            if strings_validation_warnings_collector != None:
                for entry in matched_allowlist_entries:
                    strings_validation_warnings_collector["allowlist_entries"].add(entry)
                for skipped_path in skipped_strings_files:
                    strings_validation_warnings_collector["skipped_files"].add(skipped_path)
            else:
                resource_actions.warn_skipped_strings_validation(
                    apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                    matched_allowlist_entries = matched_allowlist_entries,
                    rule_label = rule_label,
                    skipped_file_count = len(skipped_strings_files),
                )

        if strings_to_validate:
            strings_validation_output = intermediates.file(
                actions = actions,
                target_name = rule_label.name,
                output_discriminator = output_discriminator,
                file_name = "strings_validation.stamp",
            )
            resource_actions.validate_strings_files(
                actions = actions,
                apple_mac_toolchain_info = apple_mac_toolchain_info,
                apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                input_files = depset(strings_to_validate),
                mac_exec_group = mac_exec_group,
                output_file = strings_validation_output,
                platform_prerequisites = platform_prerequisites,
                rule_label = rule_label,
                xplat_exec_group = xplat_exec_group,
            )
            all_validation_outputs.append(strings_validation_output)
            strings_validation_outputs.append(strings_validation_output)

    if validate_locales and locales_requested:
        _validate_processed_locales(
            label = rule_label,
            locales_dropped = locales_dropped if locales_dropped != None else set(),
            locales_included = locales_included if locales_included != None else set(["Base"]),
            locales_requested = locales_requested,
            warning_handler = apple_xplat_toolchain_info.warning_handler,
        )

    if not avoid_root_infoplist:
        if not bundle_id:
            fail("""
Error: Attempted to generate a required root Info.plist, but no bundle ID was given for the target \
"{label_name}". One is required to assign a unique identifier to this bundle target and verify it \
with dependencies where applicable. Please add a bundle ID to your target definition.
""".format(
                label_name = rule_label.name,
            ))

        # Check against None so an empty bundle_extension (e.g. command-line tools) stays valid.
        missing_root_infoplist_args = [
            name
            for name, value in (
                ("bundle_extension", bundle_extension),
                ("bundle_name", bundle_name),
                ("environment_plist", environment_plist),
            )
            if value == None
        ]
        if missing_root_infoplist_args:
            fail(
                ("Error: Attempted to generate a required root Info.plist for target \"%s\", " +
                 "but missing required argument(s): %s.") % (
                    rule_label.name,
                    ", ".join(missing_root_infoplist_args),
                ),
            )

        bundle_verification_infoplists = [
            b.apple_bundle_info.infoplist
            for b in bundle_verification_targets
        ]

        bundle_verification_required_values = [
            (
                b.apple_bundle_info.infoplist,
                [[b.parent_bundle_id_reference, bundle_id]],
            )
            for b in bundle_verification_targets
            if hasattr(b, "parent_bundle_id_reference")
        ]

        out_infoplist = outputs.infoplist(
            actions = actions,
            label_name = rule_label.name,
            output_discriminator = output_discriminator,
        )
        bundle_files.extend(
            _merge_root_infoplists(
                actions = actions,
                additional_forced_values = additional_forced_root_infoplist_values,
                additional_overridable_values = additional_overridable_root_infoplist_values,
                apple_mac_toolchain_info = apple_mac_toolchain_info,
                apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                bundle_extension = bundle_extension,
                bundle_id = bundle_id,
                bundle_name = bundle_name,
                child_plists = bundle_verification_infoplists,
                child_required_values = bundle_verification_required_values,
                environment_plist = environment_plist,
                extensionkit_keys_required = extensionkit_keys_required,
                input_plists = infoplists,
                mac_exec_group = mac_exec_group,
                out_infoplist = out_infoplist,
                output_discriminator = output_discriminator,
                platform_prerequisites = platform_prerequisites,
                resource_locales = resource_locales,
                rule_descriptor = rule_descriptor,
                rule_label = rule_label,
                version = version,
                version_keys_required = version_keys_required,
                xplat_exec_group = xplat_exec_group,
            ),
        )

    returned_providers = []
    if final_provider:
        returned_providers.append(final_provider)
    if runfiles_provider:
        returned_providers.append(runfiles_provider)

    return struct(
        bundle_files = bundle_files,
        bundle_zips = bundle_zips,
        compiled_files_by_field = compiled_files_by_field,
        providers = returned_providers,
        output_groups = {"_validation": depset(all_validation_outputs)} if all_validation_outputs else {},
        strings_validation_outputs = strings_validation_outputs,
    )

def _resources_bundling_task_impl(
        *,
        actions,
        additional_forced_root_infoplist_values,
        additional_overridable_root_infoplist_values,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        avoid_root_infoplist,
        bundle_extension,
        bundle_id,
        bundle_name,
        bundle_verification_targets,
        environment_plist,
        extensionkit_keys_required,
        mac_exec_group,
        output_discriminator,
        platform_prerequisites,
        primary_icon_name,
        resource_locales,
        resource_providers,
        resource_providers_to_avoid,
        rule_descriptor,
        rule_label,
        runfiles_providers,
        settings_bundle,
        strings_validation_warnings_collector,
        targets_to_avoid_must_be_owned,
        top_level_infoplists,
        top_level_resources,
        version,
        version_keys_required,
        xplat_exec_group):
    """Implementation for the resource processing bundling task."""
    providers = list(resource_providers)
    runfiles_provider = None

    if runfiles_providers:
        runfiles_list = [x.runfiles for x in runfiles_providers]
        runfiles_provider = new_applerunfilesinfo(
            runfiles = runfiles_list[0].merge_all(runfiles_list[1:]),
        )

    if top_level_resources:
        providers.append(resources.bucketize(
            owner = str(rule_label),
            resources = top_level_resources,
        ))

    if top_level_infoplists:
        providers.append(resources.bucketize_typed(
            bucket_type = "infoplists",
            owner = str(rule_label),
            resources = top_level_infoplists,
        ))

    if not providers:
        # If there are no resource providers, return early, since there is nothing to process.
        # Most rules will always have at least one resource since they have a mandatory infoplists
        # attribute, but not ios_static_framework. This rule can be perfectly valid without any
        # resource.
        if runfiles_provider:
            return struct(providers = [runfiles_provider])
        return struct()

    final_provider = resources.merge_providers(
        default_owner = str(rule_label),
        providers = providers,
    )

    avoid_provider = None
    if resource_providers_to_avoid:
        if targets_to_avoid_must_be_owned:
            # Call merge_providers with validate_all_resources_owned set, to ensure that all the
            # resources from dependency bundles have an owner.
            avoid_provider = resources.merge_providers(
                providers = resource_providers_to_avoid,
                validate_all_resources_owned = True,
            )
        else:
            # Give the incoming avoid_providers a unique owner that distinguishes them from the rule
            # being evaluated; an "avoid_deps_..." prefix works sufficiently by being an identifier
            # that's impossible to accidentally build a fully qualified label from.
            avoid_provider = resources.merge_providers(
                default_owner = "avoid_deps_{}".format(str(rule_label)),
                providers = resource_providers_to_avoid,
            )

    locales_requested = _locales_requested(
        build_settings = apple_xplat_toolchain_info.build_settings,
        config_vars = platform_prerequisites.config_vars,
        resource_locales = resource_locales,
    )
    locales_included = set(["Base"])
    locales_dropped = set()
    normalized = _normalize_provider(
        avoid_provider = avoid_provider,
        locales_dropped = locales_dropped,
        locales_included = locales_included,
        locales_requested = locales_requested,
        resource_provider = final_provider,
    )

    return _compile_normalized_buckets(
        actions = actions,
        additional_forced_root_infoplist_values = additional_forced_root_infoplist_values,
        additional_overridable_root_infoplist_values = additional_overridable_root_infoplist_values,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        avoid_root_infoplist = avoid_root_infoplist,
        buckets = normalized.buckets,
        bundle_extension = bundle_extension,
        bundle_id = bundle_id,
        bundle_name = bundle_name,
        bundle_verification_targets = bundle_verification_targets,
        environment_plist = environment_plist,
        extensionkit_keys_required = extensionkit_keys_required,
        final_provider = final_provider,
        locales_dropped = locales_dropped,
        locales_included = locales_included,
        locales_requested = locales_requested,
        mac_exec_group = mac_exec_group,
        output_discriminator = output_discriminator,
        platform_prerequisites = platform_prerequisites,
        primary_icon_name = primary_icon_name,
        resource_locales = resource_locales,
        rule_descriptor = rule_descriptor,
        rule_label = rule_label,
        runfiles_provider = runfiles_provider,
        settings_bundle = settings_bundle,
        strings_validation_warnings_collector = strings_validation_warnings_collector,
        version = version,
        version_keys_required = version_keys_required,
        xplat_exec_group = xplat_exec_group,
    )

def resources_bundling_task(
        *,
        actions,
        additional_forced_root_infoplist_values = [],
        additional_overridable_root_infoplist_values = [],
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        avoid_root_infoplist = False,
        bundle_extension,
        bundle_id = None,
        bundle_name,
        bundle_verification_targets = [],
        environment_plist,
        extensionkit_keys_required = False,
        mac_exec_group,
        output_discriminator = None,
        platform_prerequisites,
        primary_icon_name = None,
        resource_locales,
        resource_providers = [],
        resource_providers_to_avoid = [],
        rule_descriptor,
        rule_label,
        runfiles_providers = [],
        settings_bundle = None,
        strings_validation_warnings_collector = None,
        targets_to_avoid_must_be_owned = True,
        top_level_infoplists = [],
        top_level_resources = {},
        version,
        version_keys_required = True,
        xplat_exec_group):
    """Constructor for the resources processing bundling task.

    This bundling task collects and propagates all resources that should be bundled in the target
    being
    processed.

    Args:
        actions: The actions provider from `ctx.actions`.
        additional_forced_root_infoplist_values: A List of structs that reference Info.plist keys
            and values that are merged into the final root Info.plist without validation.
        additional_overridable_root_infoplist_values: A List of structs that reference Info.plist
            keys and values that are merged into the final root Info.plist without validation before
            any plists, including user input. This allows for overridable "default" values.
        apple_mac_toolchain_info: `struct` of Apple tools from the shared Apple toolchain.
        apple_xplat_toolchain_info: `struct` of xplat tools from the shared Apple toolchain.
        avoid_root_infoplist: Bool. Indicates if the root Info.plist should not be generated for
            the given bundle target. In practice this only applies to a subset of Static Frameworks
            that are not compatible with Apple's Xcode 15 Static Frameworks.
        bundle_extension: The extension for the bundle.
        bundle_id: Optional bundle ID to use when processing resources. If no bundle ID is given,
            the bundle will not contain a root Info.plist and no embedded bundle verification will
            occur.
        bundle_name: The name of the output bundle.
        bundle_verification_targets: List of structs that reference embedable targets that need to
            be validated. The structs must have an `apple_bundle_info` field with the
            `AppleBundleInfo` provider containing an Info.plist file that will be validated. The
            structs may also have a `parent_bundle_id_reference` field that contains the plist path,
            in list form, to the plist entry that must contain this target's bundle ID.
        extensionkit_keys_required: Whether to validate that the Info.plist ExtensionKit keys are
            correctly configured.
        environment_plist: File referencing a plist with the required variables about the versions
            the target is being built for and with.
        mac_exec_group: The exec group associated with apple_mac_toolchain.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        platform_prerequisites: Struct containing information on the platform being targeted.
        primary_icon_name: An optional String to identify the name of the primary app icon when
            alternate app icons have been provided for the app.
        resource_locales: An allow list of locales to be included in the bundle.
        resource_providers: A list of `AppleResourceInfo` providers from dependencies and additional
            generated resources to process.
        resource_providers_to_avoid: List of `AppleResourceInfo` providers containing resources that
            should be deduplicated from the target being processed.
        rule_descriptor: A rule descriptor for platform and product types from the rule context.
        rule_label: The label of the target being analyzed.
        runfiles_providers: List of `AppleRunfilesInfo` providers from dependencies to propagate.
        settings_bundle: Optional `AppleResourceInfo` provider from the bundle's `settings_bundle`
            target, whose strings are included in the bundle's batched `ValidateStrings` action.
        strings_validation_warnings_collector: Optional dict with `"allowlist_entries"` and
            `"skipped_files"` sets; when provided, allowlisted strings matches are added to the
            collector instead of immediately emitting a warning so multi-slice rules (such as
            `apple_xcframework`) can emit one deduplicated warning.
        targets_to_avoid_must_be_owned: Bool. Triggers validation confirming all
            `resource_providers_to_avoid` have been assigned owners. This is expected if
            `resource_providers_to_avoid` comes from a framework target rather than a list of
            library targets that might not have owners set during resource processing. If this is
            `False`, unowned targets will be assigned an `owner` that is fully distinct from any
            target in the workspace. `True` by default.
        top_level_infoplists: A list of collected resources found from Info.plist attributes.
        top_level_resources: A list of collected resources found from resource attributes.
        version: A label referencing AppleBundleVersionInfo, if provided by the rule.
        version_keys_required: Whether to validate that the Info.plist version keys are correctly
            configured.
        xplat_exec_group: The exec group associated with apple_xplat_toolchain.

    Returns:
        A bundling task that returns the bundle location of the resources and the resources
        provider.
    """
    return lambda *args, **kwargs: _resources_bundling_task_impl(
        actions = actions,
        additional_forced_root_infoplist_values = additional_forced_root_infoplist_values,
        additional_overridable_root_infoplist_values = additional_overridable_root_infoplist_values,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        avoid_root_infoplist = avoid_root_infoplist,
        bundle_extension = bundle_extension,
        bundle_id = bundle_id,
        bundle_name = bundle_name,
        bundle_verification_targets = bundle_verification_targets,
        environment_plist = environment_plist,
        extensionkit_keys_required = extensionkit_keys_required,
        mac_exec_group = mac_exec_group,
        output_discriminator = output_discriminator,
        platform_prerequisites = platform_prerequisites,
        primary_icon_name = primary_icon_name,
        resource_locales = resource_locales,
        resource_providers = resource_providers,
        resource_providers_to_avoid = resource_providers_to_avoid,
        rule_descriptor = rule_descriptor,
        rule_label = rule_label,
        runfiles_providers = runfiles_providers,
        settings_bundle = settings_bundle,
        strings_validation_warnings_collector = strings_validation_warnings_collector,
        targets_to_avoid_must_be_owned = targets_to_avoid_must_be_owned,
        top_level_infoplists = top_level_infoplists,
        top_level_resources = top_level_resources,
        version = version,
        version_keys_required = version_keys_required,
        xplat_exec_group = xplat_exec_group,
        *args,
        **kwargs
    )

resources_task_helpers = struct(
    compile_normalized_buckets = _compile_normalized_buckets,
    locales_requested = _locales_requested,
    normalize_provider = _normalize_provider,
)
