# Copyright 2021 The Bazel Authors. All rights reserved.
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

"""Implementation of the xcframework rules."""

load("@bazel_skylib//lib:paths.bzl", "paths")
load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_apple_support//lib:providers.bzl",
    "ApplePlatformInfo",
)
load("@build_bazel_apple_support//xcode:providers.bzl", "XcodeVersionInfo")
load(
    "@build_bazel_rules_apple//apple/internal:apple_bundler.bzl",
    "apple_bundler",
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
    "@build_bazel_rules_apple//apple/internal:bundling_tasks.bzl",
    "bundling_tasks",
)
load(
    "@build_bazel_rules_apple//apple/internal:cc_info_support.bzl",
    "cc_info_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:codesigning_support.bzl",
    "codesigning_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:features_support.bzl",
    "features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:intermediates.bzl",
    "intermediates",
)
load(
    "@build_bazel_rules_apple//apple/internal:linking_support.bzl",
    "linking_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:outputs.bzl",
    "outputs",
)
load(
    "@build_bazel_rules_apple//apple/internal:platform_support.bzl",
    "platform_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleBundleInfo",
    "AppleBundleVersionInfo",
    "AppleResourceInfo",
    "AppleRunfilesInfo",
    "new_applebundleinfo",
    "new_applecodesigningdossierinfo",
    "new_applestaticxcframeworkbundleinfo",
    "new_applexcframeworkbundleinfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:required_minimum_os.bzl",
    "required_minimum_os",
)
load(
    "@build_bazel_rules_apple//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "@build_bazel_rules_apple//apple/internal:resources.bzl",
    "resources",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_attrs.bzl",
    "rule_attrs",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_factory.bzl",
    "rule_factory",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_support.bzl",
    "rule_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:secure_features_support.bzl",
    "secure_features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:swift_support.bzl",
    "swift_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:symlink_support.bzl",
    "symlink_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:xcframework_transition_support.bzl",
    "xcframework_transition_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:swift_generated_header_aspect.bzl",
    "swift_generated_header_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:swift_usage_aspect.bzl",
    "swift_usage_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:swift_generated_header_info.bzl",
    "SwiftGeneratedHeaderInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:xcframework_deps_info.bzl",
    "XCFrameworkDepsInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:files.bzl",
    "files",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:targets.bzl",
    "targets",
)
load("@build_bazel_rules_swift//swift:providers.bzl", "SwiftInfo")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

# Currently, XCFramework bundles can contain static or dynamic libraries.
# This defines an enum-like structure to identify these two types.
_LIBRARY_TYPE = struct(dynamic = 1, static = 2)

def _xcframework_platform_attrs():
    """Returns a dictionary of rule attributes required for knowledge of the platforms targeted."""
    return {
        "_environment_plist_files": attr.label_list(
            default = [
                "@build_bazel_rules_apple//apple/internal:environment_plist_ios",
                "@build_bazel_rules_apple//apple/internal:environment_plist_macos",
                "@build_bazel_rules_apple//apple/internal:environment_plist_tvos",
                "@build_bazel_rules_apple//apple/internal:environment_plist_watchos",
                "@build_bazel_rules_apple//apple/internal:environment_plist_visionos",
            ],
        ),
        "ios": attr.string_list_dict(
            doc = """
A dictionary of strings indicating which platform variants should be built for the iOS platform (
`device` or `simulator`) as keys, and arrays of strings listing which architectures should be
built for those platform variants (for example, `x86_64`, `arm64`) as their values.
""",
        ),
        "macos": attr.string_list_dict(
            doc = """
A dictionary of strings indicating which platform variants should be built for the macOS platform (
`device`) as keys, and arrays of strings listing which architectures should be
built for those platform variants (for example, `x86_64`, `arm64`) as their values.
""",
        ),
        "tvos": attr.string_list_dict(
            doc = """
A dictionary of strings indicating which platform variants should be built for the tvOS platform (
`device` or `simulator`) as keys, and arrays of strings listing which architectures should be
built for those platform variants (for example, `x86_64`, `arm64`) as their values.
""",
        ),
        "visionos": attr.string_list_dict(
            doc = """
A dictionary of strings indicating which platform variants should be built for the visionOS platform
(`device` or `simulator`) as keys, and arrays of strings listing which architectures should be
built for those platform variants (for example, `arm64`) as their values.
""",
        ),
        "watchos": attr.string_list_dict(
            doc = """
A dictionary of strings indicating which platform variants should be built for the watchOS platform
(`device` or `simulator`) as keys, and arrays of strings listing which architectures should be
built for those platform variants (for example, `arm64_32`) as their values.
""",
        ),
        "minimum_os_versions": attr.string_dict(
            doc = """
A dictionary of strings indicating the minimum OS version supported by the target, represented as a
dotted version number (for example, "8.0") as values, with their respective platforms such as `ios`,
or `tvos` as keys:

    minimum_os_versions = {
        "ios": "15.0",
        "macos": "12.0",
        "tvos": "15.0",
        "visionos": "1.0",
        "watchos": "8.0",
    }
""",
            mandatory = True,
        ),
    }

def _xcframework_resource_attrs():
    """Returns a dictionary of rule attributes required for processing XCFramework resources."""
    return {
        "bundle_id": attr.string(
            doc = """
The bundle ID (reverse-DNS path followed by app name) for each of the embedded frameworks. This
value will be embedded in an Info.plist within each framework bundle. This is only required if the
XCFramework produces framework bundles, and will raise an error if the XCFramework produces library
bundles.
""",
        ),
        "families_required": attr.string_list_dict(
            doc = """
A list of device families supported by this framework, with platforms such as `ios` as keys. Valid
values are `iphone` and `ipad` for `ios`; at least one must be specified if a platform is defined.
Currently, this only affects processing of `ios` resources.
""",
        ),
        "infoplists": attr.label_list(
            allow_files = [".plist"],
            cfg = xcframework_transition_support.xcframework_split_transition,
            doc = """
A list of .plist files that will be merged to form the Info.plist for each of the embedded
frameworks. At least one file must be specified if the XCFramework produces framework bundles.
Please see [Info.plist Handling](https://github.com/bazelbuild/rules_apple/blob/master/doc/common_info.md#infoplist-handling)
for what is supported.
""",
        ),
        "resources": attr.label_list(
            allow_files = True,
            aspects = [apple_resource_aspect],
            cfg = xcframework_transition_support.xcframework_split_transition,
            doc = """
A list of resources or files bundled with the bundle. The resources will be stored in the
appropriate resources location within each of the embedded framework bundles.
""",
        ),
        "version": attr.label(
            providers = [[AppleBundleVersionInfo]],
            doc = """
An `apple_bundle_version` target that represents the version for this target. This only affects
resource processing if the XCFramework produces framework bundles. See
[`apple_bundle_version`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-general.md?cl=head#apple_bundle_version).
""",
        ),
    }

# Reference the resource attrs names here to allow access to these names in a rule implementation.
_XCFRAMEWORK_RESOURCE_ATTR_NAMES = _xcframework_resource_attrs().keys()

# Maps the platform type to the XCFramework platform name as declared within the Info.plist and
# subdirectory name.
_PLATFORM_TYPE_TO_XCFRAMEWORK_PLATFORM_NAME = {
    "ios": "ios",
    "macos": "macos",
    "tvos": "tvos",
    "watchos": "watchos",
    "visionos": "xros",
}

def _framework_key(*, platform_type, environment):
    """Returns a dictionary key to retrieve linker outputs by platform_type/os and environment.

    This is used internally to represent the expected potentially lipoed/merged frameworks without
    needing to express the architectures within. This is used for the final debug outputs such as
    .dSYM and .linkmap files, as well as for intermediate dictionaries composed from the linker
    outputs.
    """
    return "{platform_type}_{environment}".format(
        platform_type = platform_type,
        environment = environment,
    )

def _validate_resource_attrs(
        *,
        all_attrs,
        bundle_format,
        rule_label):
    """Validates the attributes set on the XCFramework rule.

    Args:
        all_attrs: All of the rule attributes set as found from ctx.attr.
        bundle_format: String representing the format of the bundle being built for the rule. Can be
            either "framework" for XCFrameworks containing frameworks or "library" for XCFrameworks
            containing library artifacts.
        rule_label: The label of the target being analyzed.
    """

    if bundle_format == "framework":
        for non_empty_attr_name in ["infoplists"]:
            if not getattr(all_attrs, non_empty_attr_name, None):
                fail("""
Error: in {non_empty_attr_name} attribute of {rule_label}: attribute must be non empty
""".format(
                    non_empty_attr_name = non_empty_attr_name,
                    rule_label = str(rule_label),
                ))

    elif bundle_format == "library":
        for resource_attr_name in _XCFRAMEWORK_RESOURCE_ATTR_NAMES:
            if getattr(all_attrs, resource_attr_name, None):
                fail("""
Error: Attempted to build a library XCFramework, but the resource attribute {resource_attr} was \
set.

Library XCFrameworks do not embed resources. Did you mean to build a framework XCFramework, \
instead?

Check that the "bundle_format" attribute on the rule is set correctly.
""".format(
                    resource_attr = resource_attr_name,
                ))

    else:
        fail("Internal Error: Found unexpected bundle_format of {bundle_format}.".format(
            bundle_format = bundle_format,
        ))

def _validate_platform_attrs(
        *,
        all_attrs,
        rule_label):
    """Validates the attributes around platforms and minimum OS version before linking.

    Args:
        all_attrs: All of the rule attributes set as found from ctx.attr.
        rule_label: The label of the target being analyzed.
    """

    supported_apple_platform_types = ["ios", "macos", "tvos", "visionos", "watchos"]

    for platform_type in all_attrs.minimum_os_versions.keys():
        if platform_type not in supported_apple_platform_types:
            fail("""
ERROR: In the minimum_os_versions attribute of {rule_label}: received a minimum OS version for \
{platform_type}, but this is not supported by the XCFramework rules.

Expected one of: {supported_apple_platform_types}
""".format(
                platform_type = platform_type,
                rule_label = str(rule_label),
                supported_apple_platform_types = ", ".join(supported_apple_platform_types),
            ))

        if getattr(all_attrs, platform_type) == {}:
            fail("""
ERROR: In the minimum_os_versions attribute of {rule_label}: received a minimum OS version for \
{platform_type}, but the platforms to build for that OS were not supplied by a corresponding \
{platform_type} attribute.

Please add a {platform_type} attribute to the rule to declare the platforms to build for that OS.
""".format(
                platform_type = platform_type,
                rule_label = str(rule_label),
            ))
    for platform_type in supported_apple_platform_types:
        if getattr(all_attrs, platform_type) != {}:
            if platform_type not in all_attrs.minimum_os_versions.keys():
                fail("""
ERROR: In the {platform_type} attribute of {rule_label}: minimum_os_versions attribute must \
contain a key to declare the minimum OS version to build for {platform_type}.

Please add a dictionary to the minimum_os_versions attribute with the minimum OS version to build \
for {platform_type} as the value.
""".format(
                    platform_type = platform_type,
                    rule_label = str(rule_label),
                ))

def _group_link_outputs_by_library_identifier(
        *,
        actions,
        apple_platform_info,
        deps,
        label_name,
        link_result,
        xcode_config):
    """Groups linking outputs by library identifier with additional platform information.

    Linking outputs artifacts are combined using the lipo tool if necessary due to grouping.

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_platform_info: The `ApplePlatformInfo` provider from the current ctx.
        deps: Label list of dependencies from rule context (ctx.split_attr.deps).
        label_name: Name of the target being built.
        link_result: The struct returned by `linking_support.register_binary_linking_action`.
        xcode_config: The `XcodeVersionInfo` provider from the context.

    Returns:
        A list of structs with the following fields; `architectures` containing a list of the
        architectures that the binary was built with, `binary` referencing the output binary linked
        with the `lipo` tool if necessary, or referencing a symlink to the original binary if not,
        `dsym_outputs` which is a mapping of architectures to dsym outputs if any were created,
        `environment` to reference the target environment the binary was built for, `linkmaps` which
        is a mapping of architectures to linkmaps if any were created, and `platform` to reference
        the target platform the binary was built for.
    """
    linking_type = None
    for attr_name in ["binary", "library"]:
        if hasattr(link_result, attr_name):
            linking_type = attr_name
            break

    if not linking_type:
        fail("Apple linking APIs output struct must define either 'binary' or 'library'.\n" +
             "This is most likely a rules_apple bug, please file a bug with reproduction steps.")

    # Organize each output as a platform_environment, where each can accept one or more archs.
    link_outputs_by_framework = {}

    # Iterate through the outputs of the registered linking action, match archs to platform and
    # environment combinations.
    for link_output in link_result.outputs:
        framework_key = _framework_key(
            platform_type = link_output.platform,
            environment = link_output.environment,
        )
        if link_outputs_by_framework.get(framework_key):
            link_outputs_by_framework[framework_key].append(link_output)
        else:
            link_outputs_by_framework[framework_key] = [link_output]

    link_outputs_by_library_identifier = {}

    # Iterate through the structure again, this time creating a structure equivalent to link_result
    # .outputs but with .architecture replaced with .architectures, .dsym_binary replaced with
    # .dsym_outputs, and .linkmap replaced with .linkmaps
    for framework_key, link_outputs in sorted(link_outputs_by_framework.items()):
        inputs = [getattr(output, linking_type) for output in link_outputs]
        filename = "{}_{}".format(label_name, framework_key)
        extension = inputs[0].extension
        if extension != "":
            filename = "{}.{}".format(filename, extension)
        universal_binary = actions.declare_file(filename)
        linking_support.lipo_or_symlink_inputs(
            actions = actions,
            inputs = inputs,
            output = universal_binary,
            apple_platform_info = apple_platform_info,
            xcode_config = xcode_config,
        )

        architectures = []
        dsym_outputs = {}
        linkmaps = {}
        linking_contexts = {}
        split_attr_keys = []
        framework_swift_generated_headers = {}
        framework_swift_infos = {}
        uses_swift = False
        for link_output in link_outputs:
            split_attr_key = xcframework_transition_support.xcframework_split_attr_key(
                arch = link_output.architecture,
                environment = link_output.environment,
                platform_type = link_output.platform,
            )

            architectures.append(link_output.architecture)
            split_attr_keys.append(split_attr_key)

            # Determine up front if the given dep references any SwiftUsageInfo, for bundling task
            # processing.
            if swift_support.uses_swift(deps[split_attr_key]):
                uses_swift = True

            # Query each set of deps by the split transition key to figure out which need to have
            # Swift interfaces generated for them, if any at all.
            swift_module = swift_support.target_supporting_swift_xcframework_interfaces(
                deps[split_attr_key],
            )
            if swift_module:
                framework_swift_infos[link_output.architecture] = swift_module[SwiftInfo]
                if SwiftGeneratedHeaderInfo in swift_module:
                    header = swift_module[SwiftGeneratedHeaderInfo]
                    framework_swift_generated_headers[link_output.architecture] = header

            # dSYMs and linkmaps are exclusive to linked binaries, not static library archives.
            if linking_type == "binary":
                dsym_outputs[link_output.architecture] = link_output.dsym_output
                linkmaps[link_output.architecture] = link_output.linkmap
                linking_contexts[link_output.architecture] = link_output.linking_context

        # Keep the architectures sorted.
        sorted_architectures = sorted(architectures)
        environment = link_outputs[0].environment
        platform = link_outputs[0].platform

        library_identifier = _library_identifier(
            architectures = sorted_architectures,
            environment = environment,
            platform = platform,
        )

        link_outputs_by_library_identifier[library_identifier] = struct(
            architectures = sorted_architectures,
            binary = universal_binary,
            dsym_outputs = dsym_outputs,
            environment = environment,
            linkmaps = linkmaps,
            linking_contexts = linking_contexts,
            platform = platform,
            split_attr_keys = split_attr_keys,
            framework_swift_generated_headers = framework_swift_generated_headers,
            framework_swift_infos = framework_swift_infos,
            uses_swift = uses_swift,
        )

    return link_outputs_by_library_identifier

def _library_identifier(*, architectures, environment, platform):
    """Return a unique identifier for an embedded framework to disambiguate it from others.

    Args:
        architectures: The architectures of the target that was built. For example, `x86_64` or
            `arm64`.
        environment: The environment of the target that was built, which corresponds to the
            toolchain's target triple values as reported by `apple_common` linking APIs.
            Typically `device` or `simulator`.
        platform: The platform of the target that was built, which corresponds to the toolchain's
            target triple values as reported by `apple_common` linking APIs.
            For example, `ios`, `macos`, `tvos`, `visionos` or `watchos`.

    Returns:
        A string that can be used to determine the subfolder this embedded framework will be found
        in the final XCFramework bundle. This mirrors the formatting for subfolders as given by the
        xcodebuild -create-xcframework tool.
    """
    library_identifier = "{platform_name}-{archs}{environment}".format(
        platform_name = _PLATFORM_TYPE_TO_XCFRAMEWORK_PLATFORM_NAME[platform],
        archs = "_".join(architectures),
        environment = "-{}".format(environment) if environment != "device" else "",
    )
    return library_identifier

def _unioned_attrs(*, attr_names, split_attr, split_attr_keys):
    """Return a list of attribute values unioned for the given attributes, by split attribute key.

     Args:
        attr_names: The rule attributes to union. Assumed to contain lists of values.
        split_attr: The Starlark interface for 1:2+ transitions, typically from `ctx.split_attr`.
        split_attr_keys: A list of strings representing each 1:2+ transition key to check.

    Returns:
        A new list of attributes based on the union of all rule attributes given, by split
        attribute key.
    """
    unioned_attrs = set()
    for attr_name in attr_names:
        attr = getattr(split_attr, attr_name)
        if not attr:
            continue
        for split_attr_key in split_attr_keys:
            found_attr = attr.get(split_attr_key)
            if found_attr:
                for item in found_attr:
                    unioned_attrs.add(item)
    return list(unioned_attrs)

def _deduplicated_files_by_basename(*, attr_names, split_attr, split_attr_keys):
    """Deduplicates a list of files from targets by basename.

    This ensures that generated files (like headers), which evaluate to distinct `Target`
    objects per configuration, don't cause duplicate file bundle errors.
    Note: If two completely distinct files have the same basename, this will silently
    drop one of them.

    Args:
        attr_names: The rule attributes to union. Assumed to contain lists of values.
        split_attr: The Starlark interface for 1:2+ transitions, typically from `ctx.split_attr`.
        split_attr_keys: A list of strings representing each 1:2+ transition key to check.

    Returns:
        A list of deduplicated `File` objects from the unioned targets.
    """
    unioned_targets = _unioned_attrs(
        attr_names = attr_names,
        split_attr = split_attr,
        split_attr_keys = split_attr_keys,
    )

    files_by_basename = {}
    for target in unioned_targets:
        for f in target.files.to_list():
            files_by_basename[f.basename] = f
    return files_by_basename.values()

def _available_library_dictionary(
        *,
        architectures,
        environment,
        headers_path,
        library_identifier,
        library_path,
        platform):
    """Generates a dictionary containing keys referencing a framework in the XCFramework bundle.

     Args:
        architectures: The architectures of the target that was built. For example, `x86_64` or
            `arm64`.
        environment: The environment of the target that was built, which corresponds to the
            toolchain's target triple values as reported by `apple_common` linking APIs.
            Typically `device` or `simulator`.
        headers_path: A string representing the path inside the library identifier to reference
            bundled headers and modulemap files.
        library_identifier: A string representing the path to the framework to reference in the
            xcframework bundle.
        library_path: A string representing the path inside the library identifier to reference in
            the xcframework bundle.
        platform: The platform of the target that was built, which corresponds to the toolchain's
            target triple values as reported by `apple_common` linking APIs.
            For example, `ios`, `macos`, `tvos` or `watchos`.

    Returns:
        A dictionary containing keys representing how a given framework should be referenced in the
        root Info.plist of a given XCFramework bundle.
    """
    available_library = {
        "LibraryIdentifier": library_identifier,
        "LibraryPath": library_path,
        "SupportedArchitectures": architectures,
        "SupportedPlatform": _PLATFORM_TYPE_TO_XCFRAMEWORK_PLATFORM_NAME[platform],
    }

    if headers_path:
        available_library["HeadersPath"] = headers_path

    if environment != "device":
        available_library["SupportedPlatformVariant"] = environment
    return available_library

def _limited_platform_prerequisites(
        *,
        apple_platform_info,
        build_settings,
        xcode_version_config):
    """Returns a limited set of platform prerequisites for generating XCFramework Info.plists."""
    return struct(
        apple_platform_info = apple_platform_info,
        build_settings = build_settings,
        xcode_version_config = xcode_version_config,
    )

def _create_framework_outputs(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_name,
        cc_configured_features,
        cc_toolchain_forwarder,
        config_vars,
        cpp_fragment,
        environment_plist_files,
        families_required,
        library_type,
        link_outputs_by_library_identifier,
        mac_exec_group,
        minimum_os_versions,
        nested_bundle_id,
        resource_split_attrs,
        rule_label,
        targets_to_avoid_attr_name = None,
        targets_to_avoid_must_be_owned = True,
        tree_artifact_is_enabled,
        version,
        xcframework_deps = [],
        xcode_version_config,
        xplat_exec_group):
    """Creates a structure defining framework bundling artifacts for an XCFramework bundle.

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
        apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
        bundle_name: The name of the XCFramework bundle.
        cc_configured_features: A struct from `features_support.cc_configured_features(...)`.
        cc_toolchain_forwarder: The instance of cc_toolchain_forwarder to retrieve CcToolchainInfo
            providers from through the split_attrs interface.
        config_vars: A reference to configuration variables, typically from `ctx.var`.
        cpp_fragment: A cpp fragment (ctx.fragments.cpp), if it is present. Optional.
        environment_plist_files: A list of Files referencing all supported platform-specific plists
            with predefined supporting variables.
        families_required: A list of device families supported by the embedded framework.
        library_type: struct, based on a value defined by `_LIBRARY_TYPE`. Indicates whether the
            library embedded within the framework bundle is "static" (a static library archive) or
            "dynamic" (a dynamically linked library).
        link_outputs_by_library_identifier: A list of structs with labels generated by the helper
            function `_group_link_outputs_by_library_identifier`.
        mac_exec_group: A String. The exec_group for actions using the mac toolchain.
        minimum_os_versions: A dictionary of Strings indicating the minimum OS version supported by
            this nested framework for a given platform type.
        nested_bundle_id: The bundle ID to configure for this nested framework.
        resource_split_attrs: A split_attrs interface to retrieve resource attributes from.
        rule_label: The label of the target being analyzed.
        targets_to_avoid_attr_name: String. The name of the attribute to retrieve targets to avoid
            for the purposes of resource processing.
        targets_to_avoid_must_be_owned: Bool. Triggers validation confirming all `targets_to_avoid`
            have been assigned owners. This is expected if `targets_to_avoid` comes from a framework
            target rather than a list of library targets that might not have owners set during
            resource processing. If this is `False`, unowned targets will be assigned an `owner`
            that is fully distinct from any target in the workspace. `True` by default.
        tree_artifact_is_enabled: Bool. Whether tree artifacts are enabled for this target.
        version: A label referencing AppleBundleVersionInfo, if provided by the rule.
        xcframework_deps: A list of `XCFrameworkDepsInfo` providers from the XCFramework's
            dependencies, which will be used to determine binary and resource dependencies that
            should be avoided in the frameworks within the bundle.
        xcode_version_config: The `XcodeVersionInfo` provider from the current
            context.
        xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.

    Returns:
      `Struct` containing the following fields:

      *   `available_libraries`: A list of dictionaries, each containing keys representing how a
        given library should be referenced in the root Info.plist of a given XCFramework bundle.

      *   `framework_archive_files`: A list of depsets referencing files to be used as inputs to the
        bundling action, which will be referenced as transitive inputs. This should include every
        static library archive artifact.

      *   `framework_archive_merge_files`: A list of structs representing files that should be
        merged into the bundle. Each struct contains two fields: "src", the path of the file that
        should be merged into the bundle; and "dest", the path inside the bundle where the file
        should be placed. The destination path is relative to the root of the XCFramework bundle.

      *   `framework_archive_merge_zips`: A list of structs representing ZIP archives whose contents
        should be merged into the bundle. Each struct contains two fields: "src", the path of the
        archive whose contents should be merged into the bundle; and "dest", the path inside the
        bundle where the ZIPs contents should be placed. The destination path is relative to
        the root of the XCFramework bundle.

      *   `framework_output_files`: A list of depsets representing Files that should be default
        transitive output files of the XCFramework rule.

      *   `framework_output_groups`: A list of dictionaries with keys representing output group
        names and values representing the Files that should be appended to that output group.
    """

    if not nested_bundle_id:
        fail("""
No bundle ID was given for the target \"{label_name}\". Please add one by setting a valid \
bundle_id on the target.
""".format(label_name = rule_label.name))

    bundling_support.validate_bundle_id(nested_bundle_id)

    # Bundle extension needs to be ".xcframework" for the root bundle, but this output's extension
    # will always be ".framework"
    nested_bundle_extension = ".framework"

    available_libraries = []
    framework_archive_files = []
    framework_archive_merge_files = []
    framework_archive_merge_zips = []
    framework_output_files = []
    framework_output_groups = []
    framework_deps = []
    strings_validation_warnings_collector = {
        "allowlist_entries": set(),
        "skipped_files": set(),
    }

    for library_identifier, link_output in link_outputs_by_library_identifier.items():
        binary_artifact = link_output.binary

        public_hdr_files = _deduplicated_files_by_basename(
            attr_names = ["public_hdrs"],
            split_attr = resource_split_attrs,
            split_attr_keys = link_output.split_attr_keys,
        )

        rule_descriptor = rule_support.rule_descriptor(
            platform_type = link_output.platform,
            product_type = apple_product_type.framework,
        )

        cc_toolchain = cc_toolchain_forwarder[link_output.split_attr_keys[0]]
        apple_platform_info = cc_toolchain[ApplePlatformInfo]
        platform_prerequisites = platform_support.platform_prerequisites(
            apple_platform_info = apple_platform_info,
            config_vars = config_vars,
            cpp_fragment = cpp_fragment,
            device_families = families_required.get(
                link_output.platform,
                default = rule_descriptor.allowed_device_families,
            ),
            explicit_minimum_os = minimum_os_versions.get(link_output.platform),
            uses_swift = link_output.uses_swift,
            xcode_version_config = xcode_version_config,
        )

        overridden_predeclared_outputs = struct(
            archive = intermediates.file(
                actions = actions,
                target_name = rule_label.name,
                output_discriminator = library_identifier,
                file_name = rule_label.name + ".zip",
            ),
        )

        resource_deps = _unioned_attrs(
            attr_names = ["deps", "resources"],
            split_attr = resource_split_attrs,
            split_attr_keys = link_output.split_attr_keys,
        )

        top_level_infoplists = resources.collect(
            attr = resource_split_attrs,
            res_attrs = ["infoplists"],
            rule_label = rule_label,
            split_attr_keys = link_output.split_attr_keys,
        )

        top_level_resources = resources.collect(
            attr = resource_split_attrs,
            res_attrs = ["resources"],
            rule_label = rule_label,
            split_attr_keys = link_output.split_attr_keys,
        )

        split_avoid_deps = []
        if targets_to_avoid_attr_name:
            split_avoid_deps = resources.collect(
                attr = resource_split_attrs,
                res_attrs = [targets_to_avoid_attr_name],
                rule_label = rule_label,
                split_attr_keys = link_output.split_attr_keys,
            )

        resource_providers_to_avoid = targets.providers(split_avoid_deps, AppleResourceInfo)
        if xcframework_deps:
            resource_providers_to_avoid.extend([
                xcframework_dep.apple_resource_info
                for xcframework_dep in xcframework_deps
                if apple_platform_info.target_os == xcframework_dep.target_os and
                   apple_platform_info.target_environment == xcframework_dep.target_environment
            ])

        environment_plist = files.get_file_with_name(
            name = "environment_plist_{platform}".format(
                platform = link_output.platform,
            ),
            files = environment_plist_files,
        )

        pending_bundling_tasks = [
            bundling_tasks.apple_bundle_info(
                actions = actions,
                apple_platform_infos = targets.providers(
                    [cc_toolchain_forwarder[i] for i in link_output.split_attr_keys],
                    ApplePlatformInfo,
                ),
                apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                bundle_extension = nested_bundle_extension,
                bundle_id = nested_bundle_id,
                bundle_name = bundle_name,
                entitlements = None,
                output_discriminator = library_identifier,
                platform_prerequisites = platform_prerequisites,
                predeclared_outputs = overridden_predeclared_outputs,
                product_type = rule_descriptor.product_type,
                rule_label = rule_label,
            ),
            bundling_tasks.binary(
                actions = actions,
                binary_artifact = binary_artifact,
                bundle_name = bundle_name,
                label_name = rule_label.name,
                output_discriminator = library_identifier,
            ),
            bundling_tasks.resources(
                actions = actions,
                apple_mac_toolchain_info = apple_mac_toolchain_info,
                apple_xplat_toolchain_info = apple_xplat_toolchain_info,
                bundle_extension = nested_bundle_extension,
                bundle_id = nested_bundle_id,
                bundle_name = bundle_name,
                environment_plist = environment_plist,
                mac_exec_group = mac_exec_group,
                output_discriminator = library_identifier,
                platform_prerequisites = platform_prerequisites,
                resource_locales = None,  # TODO(b/349899208): Implement support for xcframeworks.
                resource_providers = targets.providers(resource_deps, AppleResourceInfo),
                resource_providers_to_avoid = resource_providers_to_avoid,
                rule_descriptor = rule_descriptor,
                rule_label = rule_label,
                runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
                strings_validation_warnings_collector = strings_validation_warnings_collector,
                targets_to_avoid_must_be_owned = targets_to_avoid_must_be_owned,
                top_level_infoplists = top_level_infoplists,
                top_level_resources = top_level_resources,
                version = version,
                version_keys_required = False,
                xplat_exec_group = xplat_exec_group,
            ),
        ]

        # Make sure we filter out duplicated framework names; there will surely be some on account
        # of the various combinations of os/environment/architecture that must be set on the rule.
        framework_deps_names = set([
            xcframework_dep.bundle_name
            for xcframework_dep in xcframework_deps
        ])

        if link_output.framework_swift_infos:
            if public_hdr_files:
                fail("""
Error: When building a Swift XCFramework, the "public_hdrs" attribute on the XCFramework rule is \
ignored. Use the "hdrs" attribute on the swift_library defining the module instead.
""")

            pending_bundling_tasks.append(
                bundling_tasks.swift_framework(
                    actions = actions,
                    avoid_swift_infos = targets.providers(split_avoid_deps, SwiftInfo),
                    bundle_name = bundle_name,
                    framework_deps_names = framework_deps_names,
                    generated_headers = link_output.framework_swift_generated_headers,
                    label_name = rule_label.name,
                    output_discriminator = library_identifier,
                    swift_infos = link_output.framework_swift_infos,
                ),
            )
        else:
            pending_bundling_tasks.append(
                bundling_tasks.framework_header_modulemap(
                    actions = actions,
                    bundle_name = bundle_name,
                    framework_deps_names = framework_deps_names,
                    hdrs = public_hdr_files,
                    label_name = rule_label.name,
                    output_discriminator = library_identifier,
                ),
            )

        if library_type == _LIBRARY_TYPE.dynamic:
            pending_bundling_tasks.extend([
                bundling_tasks.debug_symbols(
                    actions = actions,
                    bundle_extension = nested_bundle_extension,
                    bundle_name = bundle_name,
                    debug_discriminator = _framework_key(
                        platform_type = link_output.platform,
                        environment = link_output.environment,
                    ),
                    dsym_outputs = link_output.dsym_outputs,
                    linkmaps = link_output.linkmaps,
                    output_discriminator = library_identifier,
                    platform_prerequisites = platform_prerequisites,
                ),
                bundling_tasks.framework_provider(
                    actions = actions,
                    binary_artifact = binary_artifact,
                    cc_configured_features = cc_configured_features,
                    cc_linking_contexts = link_output.linking_contexts.values(),
                    cc_toolchain = cc_toolchain[cc_common.CcToolchainInfo],
                    rule_label = rule_label,
                ),
            ])

        bundler_result = apple_bundler.process(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = nested_bundle_extension,
            bundle_name = bundle_name,
            bundling_tasks = pending_bundling_tasks,
            cc_configured_features = cc_configured_features,
            entitlements = None,
            ipa_post_processor = None,
            mac_exec_group = mac_exec_group,
            output_discriminator = library_identifier,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = overridden_predeclared_outputs,
            process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
            provisioning_profile = None,
            rule_descriptor = rule_descriptor,
            rule_label = rule_label,
            xplat_exec_group = xplat_exec_group,
        )

        # The inputs of XCFrameworkDepsInfo for dynamic XCFrameworks are both mandatory; each
        # dynamic framework must have a AppleDynamicFrameworkInfo provider, and an AppleResourceInfo
        # provider to cover the required Info.plist and optional extra bundle resources.
        direct_dynamic_framework_info = None
        direct_resource_info = None

        for provider in bundler_result.providers:
            # Save the framework archive.
            if getattr(provider, "archive", None):
                archive_to_merge = provider.archive

                if (not tree_artifact_is_enabled and
                    link_output.platform == "macos"):
                    # TODO(b/520059769): Create a dedicated bundling API for symlink generation
                    # and management to avoid the need to tie this functionality into the macOS
                    # codesigning commands. This is a stopgap to ensure that zip archives of macOS
                    # frameworks contain the appropriate symlinks expected of macOS frameworks.
                    patched_archive = actions.declare_file("{library}/patched_{basename}".format(
                        library = library_identifier,
                        basename = archive_to_merge.basename,
                    ))

                    target_dir = "$tmp_dir/{bundle_name}{bundle_extension}".format(
                        bundle_name = bundle_name,
                        bundle_extension = nested_bundle_extension,
                    )

                    unzip_cmds = [
                        "set -e",
                        "tmp_dir=$(mktemp -d)",
                        "unzip -q \"$PWD/{input_zip}\" -d \"$tmp_dir\"".format(
                            input_zip = archive_to_merge.path,
                        ),
                        "out_zip=\"$PWD/{output_zip}\"".format(
                            output_zip = patched_archive.path,
                        ),
                    ]

                    move_cmds = [
                        "mkdir -p \"{target_dir}/Versions/A\"".format(target_dir = target_dir),
                        "for item in \"{target_dir}\"/*; do".format(target_dir = target_dir),
                        "  item_name=$(basename \"$item\")",
                        "  if [ \"$item_name\" != \"Versions\" ]; then",
                        "    mv \"$item\" \"{target_dir}/Versions/A/\"".format(target_dir = target_dir),
                        "  fi",
                        "done",
                    ]

                    symlink_cmds = symlink_support.macos_framework_symlink_commands(
                        target_dir = target_dir,
                        is_macos = False,
                    )

                    zip_cmds = [
                        "pushd \"$tmp_dir\" > /dev/null",
                        "TZ=UTC find . -depth -exec touch -h -t 198001010000 {} \\+",
                        "TZ=UTC find . | LC_ALL=C sort | zip -q -y -X \"$out_zip\" -@",
                        "popd > /dev/null",
                        "rm -rf \"$tmp_dir\"",
                    ]

                    commands = unzip_cmds + move_cmds + symlink_cmds + zip_cmds
                    repair_cmd = "\n".join(commands)

                    actions.run_shell(
                        inputs = [archive_to_merge],
                        outputs = [patched_archive],
                        command = repair_cmd,
                        mnemonic = "PatchMacOSFrameworkSymlinks",
                        progress_message = "Patching macOS symlinks for %s in XCFramework %s" % (
                            link_output.platform,
                            rule_label.name,
                        ),
                    )
                    archive_to_merge = patched_archive

                # Repackage every archive found for bundle_merge_files or bundle_merge_zips in the
                # final bundler action, depending on whether tree artifacts are enabled.
                if tree_artifact_is_enabled:
                    framework_archive_merge_files.append(
                        struct(
                            src = archive_to_merge.path,
                            dest = paths.join(
                                library_identifier,
                                bundle_name + nested_bundle_extension,
                            ),
                        ),
                    )
                else:
                    framework_archive_merge_zips.append(
                        struct(
                            src = archive_to_merge.path,
                            dest = library_identifier,
                        ),
                    )

                # Save a reference to those archives as file-friendly inputs to the bundler action.
                framework_archive_files.append(depset([archive_to_merge]))

            if library_type == _LIBRARY_TYPE.dynamic:
                # Save the AppleDynamicFrameworkInfo, identified via the presence of the
                # "framework_linking_context" field.
                if getattr(provider, "framework_linking_context", None):
                    direct_dynamic_framework_info = provider

                # Save the AppleResourceInfo, identified via the presence of the "owners" field.
                if getattr(provider, "owners", None):
                    direct_resource_info = provider

        package_swiftinterfaces = bundler_result.output_groups.get("package_swiftinterfaces")
        if package_swiftinterfaces:
            framework_output_groups.append({"package_swiftinterfaces": package_swiftinterfaces})

        validation_outputs = bundler_result.output_groups.get("_validation")
        if validation_outputs:
            framework_output_groups.append({"_validation": validation_outputs})

        if library_type == _LIBRARY_TYPE.dynamic:
            # Save the dSYMs.
            dsyms = outputs.dsyms(
                bundler_result = bundler_result,
            )
            if dsyms:
                framework_output_files.append(depset(transitive = [dsyms]))
                framework_output_groups.append({"dsyms": dsyms})
            linkmaps = outputs.linkmaps(
                bundler_result = bundler_result,
            )
            if linkmaps:
                framework_output_files.append(depset(transitive = [linkmaps]))
                framework_output_groups.append({"linkmaps": linkmaps})

            # Save the XCFrameworkDepsInfo inputs for this particular framework.
            framework_deps.append(struct(
                apple_dynamic_framework_info = direct_dynamic_framework_info,
                apple_resource_info = direct_resource_info,
                architectures = link_output.architectures,
                bundle_name = bundle_name,
                label = rule_label,
                target_environment = link_output.environment,
                target_os = link_output.platform,
            ))

        # Save additional library details for the XCFramework's root info plist.
        available_libraries.append(_available_library_dictionary(
            architectures = link_output.architectures,
            environment = link_output.environment,
            headers_path = None,
            library_identifier = library_identifier,
            library_path = bundle_name + nested_bundle_extension,
            platform = link_output.platform,
        ))

    if strings_validation_warnings_collector["allowlist_entries"]:
        resource_actions.warn_skipped_strings_validation(
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            matched_allowlist_entries = strings_validation_warnings_collector["allowlist_entries"],
            rule_label = rule_label,
            skipped_file_count = len(strings_validation_warnings_collector["skipped_files"]),
        )

    return struct(
        available_libraries = available_libraries,
        framework_archive_files = framework_archive_files,
        framework_archive_merge_files = framework_archive_merge_files,
        framework_archive_merge_zips = framework_archive_merge_zips,
        framework_output_files = framework_output_files,
        framework_output_groups = framework_output_groups,
        framework_deps = framework_deps,
    )

def _create_xcframework_root_infoplist(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        available_libraries,
        mac_exec_group,
        platform_prerequisites,
        rule_label,
        xplat_exec_group):
    """Generates a root Info.plist for a given XCFramework.

     Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
        apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
        available_libraries: A dictionary containing keys representing how a given framework should
            be referenced in the root Info.plist of a given XCFramework bundle.
        mac_exec_group: A string. The exec_group for actions using mac toolchain.
        platform_prerequisites: Struct containing information on the platform being targeted.
        rule_label: The label of the target being analyzed.
        xplat_exec_group: A string. The exec_group for actions using xplat toolchain.

    Returns:
        A `File` representing a root Info.plist to be embedded within an XCFramework bundle.
    """
    root_info_plist = intermediates.file(
        actions = actions,
        target_name = rule_label.name,
        output_discriminator = None,
        file_name = "Info.plist",
    )

    default_xcframework_plist = {
        "CFBundlePackageType": "XFWK",
        "XCFrameworkFormatVersion": "1.0",
    }

    plisttool_control = struct(
        binary = False,
        output = root_info_plist.path,
        plists = [{"AvailableLibraries": available_libraries}, default_xcframework_plist],
        target = str(rule_label),
    )
    resource_actions.plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = plisttool_control,
        inputs = [],
        mac_exec_group = mac_exec_group,
        mnemonic = "CreateXCFrameworkRootInfoPlist",
        outputs = [root_info_plist],
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )
    return root_info_plist

def _create_xcframework_bundle(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_platform_info,
        apple_xplat_toolchain_info,
        bundle_name,
        framework_archive_files,
        framework_archive_merge_files,
        framework_archive_merge_zips = [],
        label_name,
        mac_exec_group,
        output_archive,
        root_info_plist,
        tree_artifact_is_enabled,
        xcode_config,
        xplat_exec_group):
    """Generates the bundle archive for an XCFramework.

     Args:
        actions: The actions providerx from `ctx.actions`.
        apple_mac_toolchain_info: A AppleMacToolsToolchainInfo provider.
        apple_xplat_toolchain_info: An AppleXPlatToolsToolchainInfo provider.
        bundle_name: The name of the XCFramework bundle.
        framework_archive_files: A list of depsets referencing files to be used as inputs to the
            bundling action. This should include every archive referenced as a "src" of
            framework_archive_merge_zips.
        framework_archive_merge_files: A list of structs representing files that should be merged
            into the bundle. Each struct contains two fields: "src", the path of the file that
            should be merged into the bundle; and "dest", the path inside the bundle where the file
            should be placed. The destination path is relative to `bundle_path`.
        framework_archive_merge_zips: A list of structs representing ZIP archives whose contents
            should be merged into the bundle. Each struct contains two fields: "src", the path of
            the archive whose contents should be merged into the bundle; and "dest", the path inside
            the bundle where the ZIPs contents should be placed. The destination path is relative to
            `bundle_path`.
        label_name: Name of the target being built.
        mac_exec_group: A string. The exec_group for actions using mac toolchain.
        output_archive: The file representing the final bundled archive.
        root_info_plist: A `File` representing a fully formed root Info.plist for this XCFramework.
        tree_artifact_is_enabled: Whether tree artifacts are enabled for the target.
        xcode_config: The `XcodeVersionInfo` provider from the context.
        xplat_exec_group: A string. The exec_group for actions using xplat toolchain.
    """
    control_file_name = "xcframework_bundletool_control.json"
    root_info_plist_merge_file = struct(src = root_info_plist.path, dest = "Info.plist")

    if tree_artifact_is_enabled:
        final_bundle_merge_files = [root_info_plist_merge_file] + framework_archive_merge_files
        bundling_support.generate_tree_artifact_bundle_action(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_platform_info = apple_platform_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundletool_inputs = depset(
                direct = [root_info_plist],
                transitive = framework_archive_files,
            ),
            control_file_name = control_file_name,
            control_merge_files = final_bundle_merge_files,
            control_merge_zips = framework_archive_merge_zips,
            label_name = label_name,
            mac_exec_group = mac_exec_group,
            mnemonic = "CreateXCFrameworkBundle",
            output_archive = output_archive,
            output_discriminator = None,
            progress_message = "Bundling %s" % label_name,
            xcode_config = xcode_config,
            xplat_exec_group = xplat_exec_group,
        )
    else:
        root_bundle_path = "{}.xcframework".format(bundle_name)
        final_bundle_merge_files = [
            struct(
                src = f.src,
                dest = paths.join(root_bundle_path, f.dest),
            )
            for f in [root_info_plist_merge_file] + framework_archive_merge_files
        ]
        final_bundle_merge_zips = [
            struct(
                src = z.src,
                dest = paths.join(root_bundle_path, z.dest),
            )
            for z in framework_archive_merge_zips
        ]
        bundling_support.generate_bundle_archive_action(
            actions = actions,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundletool_inputs = depset(
                direct = [root_info_plist],
                transitive = framework_archive_files,
            ),
            control_file_name = control_file_name,
            control_merge_files = final_bundle_merge_files,
            control_merge_zips = final_bundle_merge_zips,
            enable_zip64_support = True,
            label_name = label_name,
            mnemonic = "CreateXCFrameworkBundle",
            output_archive = output_archive,
            output_discriminator = None,
            progress_message = "Bundling %s" % label_name,
            xplat_exec_group = xplat_exec_group,
        )

def _create_xcframework_codesigning_dossier(
        *,
        actions,
        apple_platform_info,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        mac_exec_group,
        rule_label,
        xcode_config,
        xplat_exec_group):
    """Generates the codesigning dossier for an XCFramework."""
    codesign_identity = codesigning_support.preferred_codesigning_identity(
        build_settings = apple_xplat_toolchain_info.build_settings,
        # Never adhoc sign XCFrameworks; the SDK signing requires a valid code signing identity
        # corresponding to a certificate.
        requires_adhoc_signing = False,
    )

    output_dossier = codesigning_support.generate_dossier_file(
        actions = actions,
        apple_platform_info = apple_platform_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        codesign_identity = codesign_identity,
        dossier_codesigningtool = apple_mac_toolchain_info.dossier_codesigningtool,
        embedded_dossiers = [],
        entitlements = None,
        mac_exec_group = mac_exec_group,
        provisioning_profile = None,
        rule_label = rule_label,
        target_signs_with_entitlements = False,  # Frameworks are never signed with entitlements.
        xcode_config = xcode_config,
        xplat_exec_group = xplat_exec_group,
    )

    return struct(
        output_groups = {
            "dossier": depset([output_dossier]),
        },
        providers = [new_applecodesigningdossierinfo(
            dossier = output_dossier,
        )],
    )

def _apple_xcframework_impl(ctx):
    """Implementation of apple_xcframework."""
    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    bundle_name = ctx.attr.bundle_name or ctx.attr.name
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
        extra_requested_features = [
            "disable_legacy_signing",  # TODO: b/72148898 - Remove when dossier signing by default.
            "link_dylib",
        ],
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    apple_platform_info = apple_support.platform_info_from_rule_ctx(ctx)
    config_vars = ctx.var
    cpp_fragment = ctx.fragments.cpp
    deps = ctx.split_attr.deps
    environment_plist_files = ctx.files._environment_plist_files
    families_required = ctx.attr.families_required
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    minimum_os_versions = ctx.attr.minimum_os_versions
    nested_bundle_id = ctx.attr.bundle_id
    rule_label = ctx.label
    version = ctx.attr.version
    xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo]
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()

    build_settings = apple_xplat_toolchain_info.build_settings

    tree_artifact_is_enabled = False
    outputs_archive = ctx.outputs.archive
    if build_settings.use_tree_artifacts_outputs:
        actions.write(
            output = ctx.outputs.archive,
            content = "This is a dummy file because tree artifacts are enabled",
        )
        tree_artifact_is_enabled = True
        outputs_archive = actions.declare_directory("{}.xcframework".format(bundle_name))

    secure_features = ctx.attr.secure_features

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        require_enhanced_security_for_arm64e = False,
        rule_label = rule_label,
        secure_features = secure_features,
        xcode_version_config = xcode_version_config,
    )

    _validate_resource_attrs(
        all_attrs = ctx.attr,
        bundle_format = "framework",
        rule_label = rule_label,
    )

    _validate_platform_attrs(
        all_attrs = ctx.attr,
        rule_label = rule_label,
    )

    for platform_type, min_os in minimum_os_versions.items():
        required_minimum_os.validate(
            cc_toolchain_forwarder = cc_toolchain_forwarder,
            minimum_os_version = min_os,
            platform_type = platform_type,
            rule_label = rule_label,
            xcode_version_config = xcode_version_config,
        )

    extra_linkopts = []

    # Computing for all deps, rather than a subset via the `ctx.split_attr` interface.
    if swift_support.uses_swift(ctx.attr.deps):
        # This must always go in front of the rpath for Frameworks, as we must prioritize system
        # Swift libraries over the ones supplied by the framework bundle.
        #
        # Further, we need to do this here because we can't supply an accurate structure for
        # platform_preerequisites until the splits are known from the transition on "deps" and the
        # results of link_multi_arch_binary(...).
        extra_linkopts.append("-Wl,-rpath,/usr/lib/swift")

    extra_linkopts_by_os = {
        "macos": [
            "-Wl,-rpath,@executable_path/../Frameworks",
            "-Wl,-rpath,@loader_path/../Frameworks",
            "-install_name",
            "@rpath/{name}.framework/Versions/A/{name}".format(name = bundle_name),
        ],
    }

    # iOS, tvOS, visionOS and watchOS app framework binaries live in
    # Application.app/Frameworks/Framework.framework/Framework
    ios_linkopts = [
        "-Wl,-rpath,@executable_path/Frameworks",
        "-Wl,-rpath,@loader_path/Frameworks",
        "-install_name",
        "@rpath/{name}.framework/{name}".format(name = bundle_name),
    ]

    for os in ["ios", "tvos", "watchos", "visionos"]:
        extra_linkopts_by_os[os] = ios_linkopts

    xcframework_transitive_deps = [
        avoid_framework[XCFrameworkDepsInfo].transitive_framework_deps
        for avoid_framework in ctx.attr.avoid_frameworks
    ]

    xcframework_deps = [
        transitive_framework_dep
        for transitive_framework_deps in xcframework_transitive_deps
        for transitive_framework_dep in transitive_framework_deps.to_list()
    ]

    link_result = linking_support.register_binary_linking_action(
        ctx,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        # Frameworks do not have entitlements.
        entitlements = None,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = extra_linkopts,
        extra_linkopts_by_os = extra_linkopts_by_os,
        # platform_prerequisites only contains knowledge for a specific platform; as we can have
        # multiple set, we supply the platform-specific values through extra_linkopts instead.
        platform_prerequisites = None,
        # All required knowledge for 3P facing frameworks is passed directly through the given
        # `extra_linkopts`; no rule_descriptor is needed to share with this linking action.
        rule_descriptor = None,
        stamp = ctx.attr.stamp,
        # XCFrameworks have a custom transition to select the correct platforms from user input.
        verify_platform_variants = False,
        xcframework_deps = xcframework_deps,
    )

    link_outputs_by_library_identifier = _group_link_outputs_by_library_identifier(
        actions = actions,
        apple_platform_info = apple_platform_info,
        deps = deps,
        label_name = rule_label.name,
        link_result = link_result,
        xcode_config = xcode_version_config,
    )

    bundled_artifacts = _create_framework_outputs(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        config_vars = config_vars,
        cpp_fragment = cpp_fragment,
        environment_plist_files = environment_plist_files,
        families_required = families_required,
        library_type = _LIBRARY_TYPE.dynamic,
        link_outputs_by_library_identifier = link_outputs_by_library_identifier,
        mac_exec_group = mac_exec_group,
        minimum_os_versions = minimum_os_versions,
        nested_bundle_id = nested_bundle_id,
        resource_split_attrs = ctx.split_attr,
        rule_label = rule_label,
        tree_artifact_is_enabled = tree_artifact_is_enabled,
        version = version,
        xcframework_deps = xcframework_deps,
        xcode_version_config = xcode_version_config,
        xplat_exec_group = xplat_exec_group,
    )

    root_info_plist = _create_xcframework_root_infoplist(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        available_libraries = bundled_artifacts.available_libraries,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = _limited_platform_prerequisites(
            apple_platform_info = apple_platform_info,
            build_settings = build_settings,
            xcode_version_config = xcode_version_config,
        ),
        rule_label = rule_label,
        xplat_exec_group = xplat_exec_group,
    )

    _create_xcframework_bundle(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_platform_info = apple_platform_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_name = bundle_name,
        framework_archive_files = bundled_artifacts.framework_archive_files,
        framework_archive_merge_files = bundled_artifacts.framework_archive_merge_files,
        framework_archive_merge_zips = bundled_artifacts.framework_archive_merge_zips,
        label_name = rule_label.name,
        mac_exec_group = mac_exec_group,
        output_archive = outputs_archive,
        root_info_plist = root_info_plist,
        tree_artifact_is_enabled = tree_artifact_is_enabled,
        xcode_config = xcode_version_config,
        xplat_exec_group = xplat_exec_group,
    )

    dossier_outputs = _create_xcframework_codesigning_dossier(
        actions = actions,
        apple_platform_info = apple_platform_info,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        mac_exec_group = mac_exec_group,
        rule_label = rule_label,
        xcode_config = xcode_version_config,
        xplat_exec_group = xplat_exec_group,
    )

    processor_output = [
        # Limiting the contents of AppleBundleInfo to what is necessary for testing and validation.
        new_applebundleinfo(
            archive = outputs_archive,
            bundle_extension = ".xcframework",
            bundle_id = nested_bundle_id,
            bundle_name = bundle_name,
            infoplist = root_info_plist,
            label = rule_label,
            platform_type = None,
        ),
        new_applexcframeworkbundleinfo(),
        XCFrameworkDepsInfo(
            direct_framework_deps = bundled_artifacts.framework_deps,
            transitive_framework_deps = depset(
                bundled_artifacts.framework_deps,
                transitive = xcframework_transitive_deps,
            ),
        ),
        DefaultInfo(
            files = depset(
                [outputs_archive],
                transitive = bundled_artifacts.framework_output_files,
            ),
            runfiles = ctx.runfiles(
                transitive_files = depset([outputs_archive], transitive = bundled_artifacts.framework_output_files),
            ),
        ),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                dossier_outputs.output_groups,
                *bundled_artifacts.framework_output_groups
            )
        ),
    ] + dossier_outputs.providers
    return processor_output

apple_xcframework = rule_factory.create_apple_rule(
    cfg = xcframework_transition_support.xcframework_base_transition,
    doc = "Builds and bundles an XCFramework for third-party distribution.",
    implementation = _apple_xcframework_impl,
    predeclared_outputs = {"archive": "%{name}.xcframework.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        _xcframework_platform_attrs(),
        _xcframework_resource_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.binary_linking_attrs(
            deps_cfg = xcframework_transition_support.xcframework_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                swift_generated_header_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        {
            "avoid_frameworks": attr.label_list(
                providers = [[AppleBundleInfo, XCFrameworkDepsInfo]],
                mandatory = False,
                doc = """
A list of `apple_xcframework` targets that are expected to be direct dependencies of the compiled
frameworks in this target. Any resources provided by these frameworks will be excluded
from the resources of this target. Any source-level dependencies provided by these frameworks
will be excluded from the sources of this target.
""",
            ),
            "bundle_name": attr.string(
                mandatory = False,
                doc = """
The desired name of the xcframework bundle (without the extension) and the bundles for all embedded
frameworks. If this attribute is not set, then the name of the target will be used instead.
""",
            ),
            "public_hdrs": attr.label_list(
                allow_files = [".h"],
                cfg = xcframework_transition_support.xcframework_split_transition,
                doc = """
A list of files directly referencing header files to be used as the publicly visible interface for
each of these embedded frameworks. These header files will be embedded within each bundle,
typically in a subdirectory such as `Headers`.
""",
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target.
""",
            ),
        },
    ],
)

def _create_static_library_outputs(
        *,
        actions,
        bundle_name,
        deps,
        link_outputs_by_library_identifier,
        resource_split_attrs,
        rule_label,
        targets_to_avoid_attr_name):
    """Creates a structure defining static library bundling artifacts for an XCFramework bundle.

    Args:
        actions: The actions provider from `ctx.actions`.
        bundle_name: The name of the XCFramework bundle.
        deps: Label list of dependencies from rule context (ctx.split_attr.deps).
        link_outputs_by_library_identifier: A list of structs with labels generated by the helper
            function `_group_link_outputs_by_library_identifier`.
        resource_split_attrs: A split_attrs interface to retrieve resource attributes from.
        rule_label: The label of the target being analyzed.
        targets_to_avoid_attr_name: String. The name of the attribute to retrieve targets to avoid
            for processing interfaces needed to support library sources.

    Returns:
      `Struct` containing the following fields:

      *   `available_libraries`: A list of dictionaries, each containing keys representing how a
        given library should be referenced in the root Info.plist of a given XCFramework bundle.

      *   `framework_archive_files`: A list of depsets referencing files to be used as inputs to the
        bundling action, which will be referenced as transitive inputs. This should include every
        static library archive artifact.

      *   `framework_archive_merge_files`: A list of structs representing files that should be
        merged into the bundle. Each struct contains two fields: "src", the path of the file that
        should be merged into the bundle; and "dest", the path inside the bundle where the file
        should be placed. The destination path is relative to the root of the XCFramework bundle.

      *   `framework_archive_merge_zips`: A list of structs representing ZIP archives whose contents
        should be merged into the bundle. Each struct contains two fields: "src", the path of the
        archive whose contents should be merged into the bundle; and "dest", the path inside the
        bundle where the ZIPs contents should be placed. The destination path is relative to
        the root of the XCFramework bundle.

      *   `framework_output_files`: A list of depsets representing Files that should be default
        transitive output files of the XCFramework rule.

      *   `framework_output_groups`: A list of dictionaries with keys representing output group
        names and values representing the Files that should be appended to that output group.
    """
    binary_name = bundle_name + ".a"

    available_libraries = []
    framework_archive_files = []
    framework_archive_merge_files = []
    framework_output_groups = []
    for library_identifier, link_output in link_outputs_by_library_identifier.items():
        # Bundle binary artifact for specific library identifier
        binary_artifact = link_output.binary
        framework_archive_merge_files.append(struct(
            src = binary_artifact.path,
            dest = paths.join(library_identifier, binary_name),
        ))
        framework_archive_files.append(depset([binary_artifact]))

        public_hdr_files = _deduplicated_files_by_basename(
            attr_names = ["public_hdrs"],
            split_attr = resource_split_attrs,
            split_attr_keys = link_output.split_attr_keys,
        )

        if link_output.framework_swift_infos:
            if public_hdr_files:
                fail("""
Error: When building a Swift XCFramework, the "public_hdrs" attribute on the XCFramework rule is \
ignored. Use the "hdrs" attribute on the swift_library defining the module instead.
""")

            # Generated Swift interfaces have to be Files to be considered by the resources
            # bundling task,
            # so we can collect them similarly to frameworks and other Apple bundle artifacts to
            # generate the list of Files to determine if any need to be excluded.
            split_avoid_deps = resources.collect(
                attr = resource_split_attrs,
                res_attrs = [targets_to_avoid_attr_name],
                rule_label = rule_label,
                split_attr_keys = link_output.split_attr_keys,
            )

            # Generate headers, modulemaps, and swiftmodules
            interface_artifacts = bundling_tasks.swift_framework(
                actions = actions,
                avoid_swift_infos = targets.providers(split_avoid_deps, SwiftInfo),
                bundle_name = bundle_name,
                framework_modulemap = False,
                generated_headers = link_output.framework_swift_generated_headers,
                label_name = rule_label.name,
                output_discriminator = library_identifier,
                swift_infos = link_output.framework_swift_infos,
            )()
            if hasattr(interface_artifacts, "output_groups") and interface_artifacts.output_groups:
                framework_output_groups.append(interface_artifacts.output_groups)
        else:
            # Generate headers, and modulemaps
            sdk_frameworks = cc_info_support.get_sdk_frameworks(
                deps = deps,
                split_deps_keys = link_output.split_attr_keys,
            )
            sdk_dylibs = cc_info_support.get_sdk_dylibs(
                deps = deps,
                split_deps_keys = link_output.split_attr_keys,
            )
            interface_artifacts = bundling_tasks.framework_header_modulemap(
                actions = actions,
                bundle_name = bundle_name,
                framework_modulemap = False,
                hdrs = public_hdr_files,
                label_name = rule_label.name,
                output_discriminator = library_identifier,
                sdk_frameworks = sdk_frameworks,
                sdk_dylibs = sdk_dylibs,
            )()

        # An XCFramework with static libraries can include Objective-C(++) headers from
        # the `public_hdrs` rule attribute or generated headers from a Swift module.
        # This boolean is required to add/omit headers from the Info.plist accordingly,
        # through the inspection of the bundling task outputs for both Objective-C(++)/Swift.
        found_header_files = False

        # Bundle headers & modulemaps (and swiftmodules if available)
        for _, bundle_relative_path, files in interface_artifacts.bundle_files:
            framework_archive_files.append(files)
            for file in files.to_list():
                if not found_header_files and file.extension == "h":
                    found_header_files = True

                # For Swift based static XCFrameworks, Xcode requires .swiftmodule files to be
                # located under each library identifier directory. While headers and modulemap
                # files need to be under a Headers/ directory. Thus, we default all interface
                # artifacts to be moved to the Headers directory, except for swiftmodule files.
                #
                # e.g.
                #     ios_arm64/
                #       ├── libStatic.a
                #       ├── Headers/<bundle_name>..
                #       └── libStatic.swiftmodule/..
                dest_bundle_relative_path = paths.join("Headers", bundle_name)
                if ".swiftmodule" in bundle_relative_path:
                    dest_bundle_relative_path = bundle_relative_path.replace("Modules/", "")
                framework_archive_merge_files.append(struct(
                    src = file.path,
                    dest = paths.join(
                        library_identifier,
                        dest_bundle_relative_path,
                        file.basename,
                    ),
                ))

        # Save additional library details for the XCFramework's root info plist.
        available_libraries.append(
            _available_library_dictionary(
                architectures = link_output.architectures,
                environment = link_output.environment,
                headers_path = "Headers" if found_header_files else None,
                library_identifier = library_identifier,
                library_path = binary_name,
                platform = link_output.platform,
            ),
        )
    return struct(
        available_libraries = available_libraries,
        framework_archive_files = framework_archive_files,
        framework_archive_merge_files = framework_archive_merge_files,
        framework_archive_merge_zips = [],
        framework_output_files = [],
        framework_output_groups = framework_output_groups,
    )

def _apple_static_xcframework_impl(ctx):
    """Implementation of apple_static_xcframework."""

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    bundle_format = ctx.attr.bundle_format
    bundle_name = ctx.attr.bundle_name or ctx.label.name
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
        extra_requested_features = [
            "disable_legacy_signing",  # TODO: b/72148898 - Remove when dossier signing by default.
        ],
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    apple_platform_info = apple_support.platform_info_from_rule_ctx(ctx)
    config_vars = ctx.var
    cpp_fragment = ctx.fragments.cpp
    deps = ctx.split_attr.deps
    environment_plist_files = ctx.files._environment_plist_files
    families_required = ctx.attr.families_required
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    minimum_os_versions = ctx.attr.minimum_os_versions
    nested_bundle_id = ctx.attr.bundle_id
    rule_label = ctx.label
    version = ctx.attr.version
    xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo]
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()

    build_settings = apple_xplat_toolchain_info.build_settings

    tree_artifact_is_enabled = False
    outputs_archive = ctx.outputs.archive
    if build_settings.use_tree_artifacts_outputs:
        actions.write(
            output = ctx.outputs.archive,
            content = "This is a dummy file because tree artifacts are enabled",
        )
        tree_artifact_is_enabled = True
        outputs_archive = actions.declare_directory("{}.xcframework".format(bundle_name))

    _validate_resource_attrs(
        all_attrs = ctx.attr,
        bundle_format = bundle_format,
        rule_label = rule_label,
    )

    _validate_platform_attrs(
        all_attrs = ctx.attr,
        rule_label = rule_label,
    )

    for platform_type, min_os in minimum_os_versions.items():
        required_minimum_os.validate(
            cc_toolchain_forwarder = cc_toolchain_forwarder,
            minimum_os_version = min_os,
            platform_type = platform_type,
            rule_label = rule_label,
            xcode_version_config = xcode_version_config,
        )

    secure_features = ctx.attr.secure_features

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        require_enhanced_security_for_arm64e = False,
        rule_label = rule_label,
        secure_features = secure_features,
        xcode_version_config = xcode_version_config,
    )

    archive_result = linking_support.register_static_library_archive_action(
        ctx = ctx,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        # XCFrameworks have a custom transition to select the correct platforms from user input.
        verify_platform_variants = False,
    )
    link_outputs_by_library_identifier = _group_link_outputs_by_library_identifier(
        actions = actions,
        apple_platform_info = apple_platform_info,
        deps = deps,
        label_name = bundle_name,
        link_result = archive_result,
        xcode_config = xcode_version_config,
    )

    bundled_artifacts = None
    if bundle_format == "library":
        bundled_artifacts = _create_static_library_outputs(
            actions = actions,
            bundle_name = bundle_name,
            deps = deps,
            link_outputs_by_library_identifier = link_outputs_by_library_identifier,
            resource_split_attrs = ctx.split_attr,
            rule_label = rule_label,
            targets_to_avoid_attr_name = "avoid_deps",
        )
    elif bundle_format == "framework":
        bundled_artifacts = _create_framework_outputs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_name = bundle_name,
            cc_configured_features = cc_configured_features,
            cc_toolchain_forwarder = cc_toolchain_forwarder,
            config_vars = config_vars,
            cpp_fragment = cpp_fragment,
            environment_plist_files = environment_plist_files,
            families_required = families_required,
            library_type = _LIBRARY_TYPE.static,
            link_outputs_by_library_identifier = link_outputs_by_library_identifier,
            mac_exec_group = mac_exec_group,
            minimum_os_versions = minimum_os_versions,
            nested_bundle_id = nested_bundle_id,
            resource_split_attrs = ctx.split_attr,
            rule_label = rule_label,
            targets_to_avoid_attr_name = "avoid_deps",
            targets_to_avoid_must_be_owned = False,
            tree_artifact_is_enabled = tree_artifact_is_enabled,
            version = version,
            xcode_version_config = xcode_version_config,
            xplat_exec_group = xplat_exec_group,
        )

    root_info_plist = _create_xcframework_root_infoplist(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        available_libraries = bundled_artifacts.available_libraries,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = _limited_platform_prerequisites(
            apple_platform_info = apple_platform_info,
            build_settings = build_settings,
            xcode_version_config = xcode_version_config,
        ),
        rule_label = rule_label,
        xplat_exec_group = xplat_exec_group,
    )

    _create_xcframework_bundle(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_platform_info = apple_platform_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_name = bundle_name,
        framework_archive_files = bundled_artifacts.framework_archive_files,
        framework_archive_merge_files = bundled_artifacts.framework_archive_merge_files,
        framework_archive_merge_zips = bundled_artifacts.framework_archive_merge_zips,
        label_name = rule_label.name,
        mac_exec_group = mac_exec_group,
        output_archive = outputs_archive,
        root_info_plist = root_info_plist,
        tree_artifact_is_enabled = tree_artifact_is_enabled,
        xcode_config = xcode_version_config,
        xplat_exec_group = xplat_exec_group,
    )

    dossier_outputs = _create_xcframework_codesigning_dossier(
        actions = actions,
        apple_platform_info = apple_platform_info,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        mac_exec_group = mac_exec_group,
        rule_label = rule_label,
        xcode_config = xcode_version_config,
        xplat_exec_group = xplat_exec_group,
    )

    return [
        # Limiting the contents of AppleBundleInfo to what is necessary for testing and validation.
        new_applebundleinfo(
            archive = outputs_archive,
            bundle_extension = ".xcframework",
            bundle_name = bundle_name,
            infoplist = root_info_plist,
            label = rule_label,
            platform_type = None,
        ),
        new_applestaticxcframeworkbundleinfo(),
        DefaultInfo(
            files = depset(
                [outputs_archive],
                transitive = bundled_artifacts.framework_output_files,
            ),
            runfiles = ctx.runfiles(
                transitive_files = depset([outputs_archive], transitive = bundled_artifacts.framework_output_files),
            ),
        ),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                dossier_outputs.output_groups,
                *bundled_artifacts.framework_output_groups
            )
        ),
    ] + dossier_outputs.providers

apple_static_xcframework = rule_factory.create_apple_rule(
    cfg = xcframework_transition_support.xcframework_base_transition,
    doc = "Generates an XCFramework with static libraries for third-party distribution.",
    implementation = _apple_static_xcframework_impl,
    predeclared_outputs = {"archive": "%{name}.xcframework.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        _xcframework_platform_attrs(),
        _xcframework_resource_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.static_library_archive_attrs(
            deps_cfg = xcframework_transition_support.xcframework_split_transition,
        ),
        {
            "avoid_deps": attr.label_list(
                aspects = [apple_resource_aspect],
                allow_files = True,
                cfg = xcframework_transition_support.xcframework_split_transition,
                mandatory = False,
                doc = """
A list of library targets on which this framework depends in order to compile, but the transitive
closure of which will not be linked into the framework's binary. In addition, resources belonging to
these library targets will not be included in the framework's bundle.
""",
            ),
            "bundle_format": attr.string(
                default = "library",
                doc = """
The type of the embedded artifacts that this target should build. Options are:

*   `framework`: Embeds static frameworks with resources within the XCFramework bundle. In Xcode
    15.3, these resources will *only* be bundled within the target if the XCFramework bundle is
    embedded with the "Embed & Sign" option, instead of the default "Do Not Sign" option.
*   `library` (default): Embeds static libraries within the XCFramework bundle with the necessary
    supporting code interfaces like header files and swift interfaces. Any resources related to the
    given XCFramework are expected to be distributed separately in an unprocessed form, such as in a
    resource bundle generated by a library target in a Swift Package Manager definition referencing
    this static library XCFramework.
""",
                values = ["framework", "library"],
            ),
            "bundle_name": attr.string(
                mandatory = False,
                doc = """
The desired name of the XCFramework bundle (without the extension) and the binaries for all embedded
static libraries. If this attribute is not set, then the name of the target will be used instead.
""",
            ),
            "deps": attr.label_list(
                aspects = [
                    apple_resource_aspect,
                    swift_generated_header_aspect,
                    swift_usage_aspect,
                ],
                allow_files = True,
                cfg = xcframework_transition_support.xcframework_split_transition,
                mandatory = True,
                doc = """
A list of files directly referencing libraries to be represented for each given platform split in
the XCFramework. These libraries will be embedded within each platform split.
""",
            ),
            "public_hdrs": attr.label_list(
                allow_files = [".h"],
                cfg = xcframework_transition_support.xcframework_split_transition,
                doc = """
A list of files directly referencing header files to be used as the publicly visible interface for
each of these embedded libraries. These header files will be embedded within each platform split,
typically in a subdirectory such as `Headers`.
""",
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target.
""",
            ),
        },
    ],
)
