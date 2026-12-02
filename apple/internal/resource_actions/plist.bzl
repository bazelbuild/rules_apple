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

"""Plist related actions."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:structs.bzl",
    "structs",
)
load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:platform_support.bzl",
    "platform_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleBundleVersionInfo",
    "AppleResourceLocalesInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)

visibility("@build_bazel_rules_apple//apple/internal/...")

_UNVALIDATED_STRINGS_FILES = set()
_UNVALIDATED_STRINGS_ALLOWLIST = "the strings validation allowlist"
_STRINGS_VALIDATION_DOC_URL = "the strings validation documentation"

_MAX_WARNING_PREVIEW_ENTRIES = 5

def plisttool_action(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        control,
        extra_arguments = [],
        inputs,
        mac_exec_group,
        mnemonic = None,
        outputs,
        platform_prerequisites,
        xplat_exec_group):
    """Registers an action that invokes `plisttool`.

    This function is a low-level helper that simply invokes `plisttool` with the given arguments.
    It is intended to be called by other functions that register actions for more specific
    resources, like Info.plist files or entitlements.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: `struct` of tools from the shared Apple toolchain.
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      control: A struct containing the arguments to be passed to plisttool as the control file.
      extra_arguments: Optional list of additional `actions.args()` objects passed before `control`.
      inputs: Any `File`s (list or `depset`) that should be treated as inputs to the action.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      mnemonic: The mnemonic to display when the action executes. Defaults to None.
      outputs: Any `File`s that should be treated as outputs of the underlying action.
      platform_prerequisites: Struct containing information on the platform being targeted.
      xplat_exec_group: A string. The exec_group for actions using xplat toolchain.
    """
    if (
        getattr(control, "binary", False) and
        apple_xplat_toolchain_info.build_settings.use_property_list_encoder
    ):
        control = struct(
            use_property_list_encoder = True,
            **structs.to_dict(control)
        )
    control_args = actions.args()
    control_args.add(json.encode(control))
    arguments = extra_arguments + [control_args]
    if apple_xplat_toolchain_info.build_settings.force_plisttool_on_mac:
        apple_support.run(
            actions = actions,
            apple_platform_info = platform_prerequisites.apple_platform_info,
            arguments = arguments,
            env = shared_environment.default_env,
            exec_group = mac_exec_group,
            executable = apple_mac_toolchain_info.plisttool,
            inputs = inputs,
            mnemonic = mnemonic,
            outputs = outputs,
            xcode_config = platform_prerequisites.xcode_version_config,
        )
    else:
        actions.run(
            arguments = arguments,
            env = shared_environment.default_env,
            exec_group = xplat_exec_group,
            executable = apple_xplat_toolchain_info.plisttool,
            inputs = inputs,
            mnemonic = mnemonic,
            outputs = outputs,
        )

def match_unvalidated_strings_allowlist(short_path):
    """Returns the matching allowlist entry for `short_path`, or `None` if not allowlisted.

    Checks exact `short_path` membership first, then O(1) `*.lproj/` locale wildcard membership
    (replacing only the locale directory segment immediately preceding `.lproj/` with `*`).

    Args:
      short_path: Canonical workspace-relative `File.short_path` of a strings file.

    Returns:
      The matching string entry from `_UNVALIDATED_STRINGS_FILES`, or `None`.
    """
    if not _UNVALIDATED_STRINGS_FILES:
        return None
    if short_path in _UNVALIDATED_STRINGS_FILES:
        return short_path
    prefix, sep, suffix = short_path.partition(".lproj/")
    if sep:
        dir_prefix, slash, locale = prefix.rpartition("/")
        if locale:
            wildcard_key = dir_prefix + slash + "*.lproj/" + suffix
            if wildcard_key in _UNVALIDATED_STRINGS_FILES:
                return wildcard_key
    return None

def warn_skipped_strings_validation(
        *,
        apple_xplat_toolchain_info,
        matched_allowlist_entries,
        rule_label,
        skipped_file_count):
    """Emits a single consolidated analysis-time warning for allowlisted strings files in a bundle.

    Args:
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      matched_allowlist_entries: Iterable/set of matched allowlist entry strings.
      rule_label: The label of the bundle target skipping validation.
      skipped_file_count: Total number of distinct strings files skipped in this bundle.
    """
    if not matched_allowlist_entries:
        return
    sorted_entries = sorted(matched_allowlist_entries)
    if len(sorted_entries) > _MAX_WARNING_PREVIEW_ENTRIES:
        preview = ", ".join(sorted_entries[:_MAX_WARNING_PREVIEW_ENTRIES]) + (
            ", ... and {} more".format(len(sorted_entries) - _MAX_WARNING_PREVIEW_ENTRIES)
        )
    else:
        preview = ", ".join(sorted_entries)
    full_label = "//{package}:{name}".format(
        package = rule_label.package,
        name = rule_label.name,
    )
    file_word = "file" if skipped_file_count == 1 else "files"
    entry_word = "entry" if len(sorted_entries) == 1 else "entries"
    apple_xplat_toolchain_info.warning_handler(
        (
            "Skipping .strings and .stringsdict validation for {count} {file_word} in " +
            "{label} matched by {allowlist}: {preview}. Fix these strings (see " +
            "b/493928590) and remove the {entry_word} from the allowlist. See {doc_url}."
        ).format(
            allowlist = _UNVALIDATED_STRINGS_ALLOWLIST,
            count = skipped_file_count,
            doc_url = _STRINGS_VALIDATION_DOC_URL,
            entry_word = entry_word,
            file_word = file_word,
            label = full_label,
            preview = preview,
        ),
    )

def _format_validation_entry(file):
    """Formats a `File` as a tab-delimited `exec_path\\tshort_path\\towner` validation line."""
    return "{}\t{}\t{}".format(
        file.path,
        file.short_path,
        str(file.owner) if file.owner else "",
    )

def validate_strings_files(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        input_files,
        mac_exec_group,
        output_file,
        platform_prerequisites,
        rule_label,
        xplat_exec_group):
    """Registers a single batched `ValidateStrings` action validating all strings in a bundle.

    Uses a lazy multiline param file (`--validate-files=%s`) evaluated at execution time so
    Starlark analysis never retains formatted path strings in Bazel JVM heap and registers zero
    `ParameterFileWriteAction`s.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: `struct` of tools from the shared Apple toolchain.
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      input_files: A `depset` of `.strings`/`.stringsdict` `File`s to validate.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      output_file: The validation stamp `File` written on success.
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_label: The label of the bundle target being analyzed.
      xplat_exec_group: A string. The exec_group for actions using xplat toolchain.
    """
    files_args = actions.args()
    files_args.add_all(input_files, map_each = _format_validation_entry)
    files_args.set_param_file_format("multiline")
    files_args.use_param_file("--validate-files=%s", use_always = True)

    control = struct(
        output = output_file.path,
        target = str(rule_label),
        validate_strings = True,
    )
    plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = control,
        extra_arguments = [files_args],
        inputs = input_files,
        mac_exec_group = mac_exec_group,
        mnemonic = "ValidateStrings",
        outputs = [output_file],
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )

def compile_plist(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        input_file,
        mac_exec_group,
        output_file,
        platform_prerequisites,
        rule_label,
        xplat_exec_group):
    """Creates an action that compiles plist and strings files into binary.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: `struct` of tools from the shared Apple toolchain.
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      input_file: The property list file that should be converted.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      output_file: The file reference for the output plist.
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_label: The label of the target being analyzed.
      xplat_exec_group: A string. The exec_group for actions using xplat toolchain.
    """
    if input_file.basename.endswith(".strings"):
        mnemonic = "CompileStrings"
    else:
        mnemonic = "CompilePlist"

    control = struct(
        binary = True,
        individual_plist = input_file.path,
        output = output_file.path,
        target = str(rule_label),
    )
    plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = control,
        inputs = [input_file],
        mac_exec_group = mac_exec_group,
        mnemonic = mnemonic,
        outputs = [output_file],
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )

def merge_resource_infoplists(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_name_with_extension,
        input_files,
        mac_exec_group,
        output_plist,
        platform_prerequisites,
        rule_label,
        xplat_exec_group):
    """Merges a list of plist files for resource bundles with substitutions.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: `struct` of tools from the shared Apple toolchain.
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      bundle_name_with_extension: The full name of the bundle where the plist will be placed.
      input_files: The list of plists to merge.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      output_plist: The file reference for the output plist.
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_label: The label of the target being analyzed.
      xplat_exec_group: A string. The exec_group for actions using xplat toolchain.
    """
    product_name = paths.replace_extension(bundle_name_with_extension, "")
    substitutions = {
        "BUNDLE_NAME": bundle_name_with_extension,
        "PRODUCT_NAME": product_name,
        "TARGET_NAME": product_name,
    }

    target = '%s (while bundling under "%s")' % (bundle_name_with_extension, str(rule_label))

    control = struct(
        binary = True,
        output = output_plist.path,
        plists = [p.path for p in input_files],
        target = target,
        variable_substitutions = struct(**substitutions),
    )
    plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = control,
        inputs = input_files,
        mac_exec_group = mac_exec_group,
        mnemonic = "CompileInfoPlist",
        outputs = [output_plist],
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )

def merge_root_infoplists(
        *,
        actions,
        additional_forced_values = [],
        additional_overridable_values = [],
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_extension,
        bundle_id = None,
        bundle_name,
        child_plists = [],
        child_required_values = [],
        environment_plist,
        extensionkit_keys_required = False,
        include_executable_name = True,
        input_plists,
        mac_exec_group,
        output_pkginfo,
        output_plist,
        platform_prerequisites,
        resource_locales,
        rule_descriptor,
        rule_label,
        version,
        version_keys_required = False,
        xplat_exec_group):
    """Creates an action that merges Info.plists and converts them to binary.

    This action merges multiple plists by shelling out to plisttool, then
    compiles the final result into a single binary plist file.

    Args:
      actions: The actions provider from `ctx.actions`.
      additional_forced_values: A List of structs that reference Info.plist keys and
          values that are merged into the final root Info.plist without validation.
      additional_overridable_values: A List of structs that reference Info.plist keys and
          values that are merged into the final root Info.plist without validation before any
          plists, including user input. This allows for overridable "default" values.
      apple_mac_toolchain_info: `struct` of tools from the shared Apple toolchain.
      apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
      bundle_extension: The extension for the bundle.
      bundle_id: The bundle identifier to set in the output plist.
      bundle_name: The name of the output bundle.
      child_plists: A list of plists from child targets (such as extensions
          or Watch apps) whose bundle IDs and version strings should be
          validated against the compiled plist for consistency.
      child_required_values: A list of pairs containing a client target plist
          and the pairs to check. For more information on the second item in the
          pair, see plisttool's `child_plist_required_values`, as this is passed
          straight through to it.
      environment_plist: An executable file referencing the environment_plist tool.
      extensionkit_keys_required: If True, the merged Info.plist file must include entries for
          EXAppExtensionAttributes and EXExtensionPointIdentifier, and have no NSExtension key.
      include_executable_name: If True, the executable name will be added to
          the plist in the `CFBundleExecutable` key. This is mainly intended for
          plists embedded in a command line tool which don't need this value.
      input_plists: The root plist files to merge.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      output_pkginfo: The file reference for the PkgInfo file. Can be None if not
          required.
      output_plist: The file reference for the merged output plist.
      platform_prerequisites: Struct containing information on the platform being targeted.
      resource_locales: The locales to include in the `CFBundleLocalizations` in the Info.plist.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      rule_label: The label of the target being analyzed.
      version: A label referencing AppleBundleVersionInfo, if provided by the rule.
      version_keys_required: If True, the merged Info.plist file must include
          entries for CFBundleShortVersionString and CFBundleVersion.
      xplat_exec_group: The exec_group associated with plist_tool
    """
    input_files = list(input_plists + child_plists)

    # plists and forced_plists are lists of plist representations that should be
    # merged into the final Info.plist. Values in plists will be validated to be
    # unique, while values in forced_plists are forced into the final Info.plist,
    # without validation. Each array can contain either a path to a plist file to
    # merge, or a struct that represents the values of the plist to merge.
    plists = [p.path for p in input_plists]
    forced_plists = list(additional_forced_values)

    # plisttool options for merging the Info.plist file.
    info_plist_options = {}

    bundle_name_with_extension = bundle_name + bundle_extension
    product_name = paths.replace_extension(bundle_name_with_extension, "")

    # Values for string replacement substitutions to perform in the merged
    # Info.plist
    substitutions = {
        "BUNDLE_NAME": bundle_name_with_extension,
        "PRODUCT_NAME": product_name,
    }

    # The default in Xcode is for PRODUCT_NAME and TARGET_NAME to be the same.
    # Support TARGET_NAME for substitutions even though it might not be the
    # target name in the BUILD file.
    substitutions["TARGET_NAME"] = product_name

    # The generated Info.plists from Xcode's project templates use
    # DEVELOPMENT_LANGUAGE as the default variable substitution for
    # CFBundleDevelopmentRegion. We substitute this to `en` to support
    # Info.plists out of the box coming from Xcode.
    substitutions["DEVELOPMENT_LANGUAGE"] = "en"

    if include_executable_name:
        substitutions["EXECUTABLE_NAME"] = product_name
        forced_plists.append(struct(CFBundleExecutable = product_name))

    overridable_forced_plists = list(additional_overridable_values)
    if resource_locales:
        # Add CFBundleLocalizations to our info.plist in case apps are doing custom localization
        # logic. If they are using the default lproj logic, this will be slightly redundant.
        overridable_forced_plists.append(struct(CFBundleLocalizations = resource_locales[AppleResourceLocalesInfo].locales_to_include))

    if bundle_id:
        substitutions["PRODUCT_BUNDLE_IDENTIFIER"] = bundle_id

        # Pass the bundle_id as a plist and not a force_plist, this way the
        # merging will validate that any existing value matches. Historically
        # mismatches between the input Info.plist and rules bundle_id have
        # been valid bugs, so this will still catch that.
        plists.append(struct(CFBundleIdentifier = bundle_id))

    if child_plists:
        info_plist_options["child_plists"] = struct(
            **{str(p.owner): p.path for p in child_plists}
        )

    if child_required_values:
        info_plist_options["child_plist_required_values"] = struct(
            **{str(p.owner): v for (p, v) in child_required_values}
        )

    if extensionkit_keys_required:
        info_plist_options["extensionkit_keys_required"] = True

    if (version != None and AppleBundleVersionInfo in version):
        version_info = version[AppleBundleVersionInfo]
        input_files.append(version_info.version_file)
        info_plist_options["version_file"] = version_info.version_file.path

    if version_keys_required:
        info_plist_options["version_keys_required"] = True

    # Add any UIDeviceFamily entry needed.
    families = platform_support.ui_device_family_plist_value(
        platform_prerequisites = platform_prerequisites,
    )
    if families:
        forced_plists.append(struct(UIDeviceFamily = families))

    # Collect any values for special product types that we have to manually put
    # in (duplicating what Xcode apparently does under the hood).
    if rule_descriptor.additional_infoplist_values:
        forced_plists.append(
            struct(**rule_descriptor.additional_infoplist_values),
        )

    # Replace PRODUCT_BUNDLE_PACKAGE_TYPE based on info in rule descriptor
    if rule_descriptor.bundle_package_type:
        substitutions["PRODUCT_BUNDLE_PACKAGE_TYPE"] = rule_descriptor.bundle_package_type

    if platform_prerequisites.platform_type == "macos":
        plist_key = "LSMinimumSystemVersion"
    else:
        plist_key = "MinimumOSVersion"

    input_files.append(environment_plist)
    platform = platform_prerequisites.platform
    sdk_version = platform_prerequisites.sdk_version
    platform_with_version = platform.name_in_plist.lower() + str(sdk_version)
    forced_plists.extend([
        environment_plist.path,
        struct(
            CFBundleSupportedPlatforms = [platform.name_in_plist],
            DTPlatformName = platform.name_in_plist.lower(),
            DTSDKName = platform_with_version,
            **{plist_key: platform_prerequisites.minimum_os}
        ),
    ])

    output_files = [output_plist]
    if output_pkginfo:
        info_plist_options["pkginfo"] = output_pkginfo.path
        output_files.append(output_pkginfo)

    control = struct(
        binary = rule_descriptor.binary_infoplist,
        forced_plists = forced_plists,
        info_plist_options = struct(**info_plist_options),
        output = output_plist.path,
        overridable_forced_plists = overridable_forced_plists,
        plists = plists,
        target = str(rule_label),
        variable_substitutions = struct(**substitutions),
    )
    plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = control,
        inputs = input_files,
        mac_exec_group = mac_exec_group,
        mnemonic = "CompileRootInfoPlist",
        outputs = output_files,
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )
