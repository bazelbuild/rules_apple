# Copyright 2022 The Bazel Authors. All rights reserved.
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

"""Common sets of attributes to be shared between the Apple rules."""

load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_apple_support//lib:providers.bzl",
    "ApplePlatformInfo",
)
load(
    "@build_bazel_rules_apple//apple:common.bzl",
    "entitlements_validation_mode",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_support.bzl",
    "bundle_id_suffix_default",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleBaseBundleIdInfo",
    "AppleBundleImportInfo",
    "AppleBundleVersionInfo",
    "AppleResourceBundleInfo",
    "AppleResourceLocalesInfo",
    "AppleSharedCapabilityInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:framework_provider_aspect.bzl",
    "framework_provider_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:swift_usage_aspect.bzl",
    "swift_usage_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/testing:apple_test_bundle_support.bzl",
    "apple_test_info_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _common_attrs():
    """Private attributes on all rules; these should be included in all rule attributes."""
    return apple_support.action_required_attrs() | {
    }

def _common_tool_attrs():
    """Returns the set of attributes to support rules that need rules_apple tools and toolchains."""
    return _common_attrs()

def _common_exec_groups():
    """Returns a set of exec_groups"""
    return apple_toolchain_utils.use_apple_exec_group_toolchain()

def _common_linking_api_attrs(*, deps_cfg):
    """Returns dictionary of required attributes for Bazel Apple linking APIs.

    These rule attributes are required by _link_multi_arch_binary and
    _archive_multi_arch_static_library in rules_apple/apple/internal/linking_support.bzl.

    Args:
        deps_cfg: Bazel split transition to use on binary attrs, such as deps and split toolchains.
            To satisfy native Bazel linking prerequisites, `deps` and this `deps_cfg` attribute must
            use the same transition.
    """
    return _common_attrs() | {
        "_cc_toolchain_forwarder": attr.label(
            cfg = deps_cfg,
            providers = [cc_common.CcToolchainInfo, ApplePlatformInfo],
            default =
                "@build_bazel_rules_apple//apple:default_cc_toolchain_forwarder",
        ),
        "_incompatible_disallow_sdk_frameworks_attributes": attr.label(
            default = Label("@rules_cc//cc:incompatible_disallow_sdk_frameworks_attributes"),
        ),
    }

def _static_library_archive_attrs(*, deps_cfg):
    """Returns dict of required attributes for linking_support._archive_multi_arch_static_library.

    Args:
        deps_cfg: Bazel split transition to use on binary attrs, such as deps and split toolchains.
            To satisfy native Bazel linking prerequisites, `deps` and this `deps_cfg` attribute must
            use the same transition.
    """
    return _common_linking_api_attrs(deps_cfg = deps_cfg)

def _binary_linking_attrs(
        *,
        deps_cfg,
        extra_deps_aspects = [],
        is_bundling_rule = True,
        is_deps_mandatory = False,
        is_test_supporting_rule):
    """Returns dictionary of required attributes for linking_support._link_multi_arch_binary.

    Args:
        deps_cfg: Bazel split transition to use on binary attrs, such as deps and split toolchains.
            To satisfy native Bazel linking prerequisites, `deps` and this `deps_cfg` attribute must
            use the same transition.
        extra_deps_aspects: A list of aspects to apply to deps in addition to the defaults.
            Optional.
        is_bundling_rule: Boolean. Indicates if the binary being linked will be placed inside an
            Apple bundle target (as opposed to a standalone binary, like a command line application
            or dylib).
        is_deps_mandatory: Boolean. Indicates if the `deps` attribute is mandatory.
        is_test_supporting_rule: Boolean. Indicates if this rule is intended to be used as a
            dependency of a test rule, such as a test bundle rule generated by an ios_unit_test
            macro.
    """
    deps_aspects = [
        swift_usage_aspect,
    ]
    deps_aspects.extend(extra_deps_aspects)
    extra_attrs = {}

    if not is_bundling_rule:
        # For bundling rules, the `_building_apple_bundle` attribute will be
        # provided by `common_bundle_attrs`. We require adding it manually for
        # non-bundling rules so that they can override the fallback value of
        # `True` used by the transition (which is needed to prevent spikes in
        # configuration/action counts for other users of the transitions).
        extra_attrs["_building_apple_bundle"] = attr.bool(
            default = False,
            doc = """
Internal attribute read by Apple rule transitions to set the
`building_apple_bundle` build setting.
""",
        )

    default_stamp = -1
    if is_test_supporting_rule:
        deps_aspects.append(apple_test_info_aspect)
        default_stamp = 0

    return extra_attrs | _common_linking_api_attrs(deps_cfg = deps_cfg) | {
        "exported_symbols_lists": attr.label_list(
            allow_files = True,
            doc = """
A list of targets containing exported symbols lists files for the linker to control symbol
resolution.

Each file is expected to have a list of global symbol names that will remain as global symbols in
the compiled binary owned by this framework. All other global symbols will be treated as if they
were marked as `__private_extern__` (aka `visibility=hidden`) and will not be global in the output
file.

See the man page documentation for `ld(1)` on macOS for more details.
""",
        ),
        "linkopts": attr.string_list(
            doc = """
A list of strings representing extra flags that should be passed to the linker.
    """,
        ),
        "retained_avoid_deps_libraries": attr.string_list(
            doc = """
A list of absolute labels (e.g. `//package:target`) of targets whose `alwayslink = False` static
libraries are kept on this binary's link line, after the dynamic frameworks and bundle loader it
links against, instead of being subtracted because those images also depend on them. A library is
matched by the label of the target that created it (for libraries created by an aspect, the target
the aspect was applied to). Labels are given as strings so that they don't add dependencies.
Targets in other repositories must be named by their canonical repository name (e.g.
`@@repo+//package:target`). Listing a target whose library is `alwayslink = True` is an error:
such libraries are fully linked into the images that depend on them and always subtracted.

Like `retained_avoid_deps_library_suffixes`, setting this enables duplicate linked object
validation for this binary if it avoids images (dynamic frameworks or a bundle loader). Not
supported on static frameworks or `apple_xcframework` targets with `avoid_frameworks`. Empty by
default.
""",
        ),
        "retained_avoid_deps_library_suffixes": attr.string_list(
            doc = """
A list of static library basename suffixes (e.g. `_objc_protos.a`). Avoided `alwayslink = False`
static libraries whose basename ends with one of them are kept on this binary's link line, after
the dynamic frameworks and bundle loader it links against, instead of being subtracted because
those images also depend on them. Archive members that those images did not link (e.g. because
they were dead-stripped) can then satisfy references from this binary.

Only list libraries made of independent object files with strong definitions, such as generated
ObjC protos: Apple ld loads an archive member that defines a symbol an avoided image only exports
as a weak definition, so retaining C++ libraries duplicates their template instantiations, inline
functions and weak hooks in this binary.

Setting this (or `retained_avoid_deps_libraries`) enables duplicate linked object validation for
this binary if it avoids images (dynamic frameworks or a bundle loader), which fails the build if a
retained library member is also linked into an image loaded into the same process. A test host
(bundle loader) is only checked if it validates itself (`apple.validate_duplicate_linked_objects`);
otherwise objects duplicated between it (or its frameworks) and this binary are not detected. Not
supported on static frameworks or `apple_xcframework` targets with `avoid_frameworks`. Empty by
default.

Retained proto code calls the protobuf runtime's C API (e.g. `GPBClearOneof`). If the runtime is
only linked into a framework that restricts its exported symbols (`exported_symbols_lists`) or
builds with hidden visibility, that framework must export `_GPB*`, otherwise this binary fails to
link because those functions are hidden or dead-stripped from the framework.
""",
        ),
        "additional_linker_inputs": attr.label_list(
            allow_files = True,
            doc = """
A list of input files to be passed to the linker.
    """,
        ),
        "stamp": attr.int(
            default = default_stamp,
            doc = """
Enable link stamping. Whether to encode build information into the binary. Possible values:

*   `stamp = 1`: Stamp the build information into the binary. Stamped binaries are only rebuilt
    when their dependencies change. Use this if there are tests that depend on the build
    information.
*   `stamp = 0`: Always replace build information by constant values. This gives good build
    result caching.
*   `stamp = -1`: Embedding of build information is controlled by the `--[no]stamp` flag.
""",
            values = [-1, 0, 1],
        ),
        "deps": attr.label_list(
            aspects = deps_aspects,
            cfg = deps_cfg,
            doc = """
A list of dependent targets that will be linked into this target's binary(s). Any resources, such as
asset catalogs, that are referenced by those targets will also be transitively included in the final
bundle(s).
""",
            mandatory = is_deps_mandatory,
            providers = [CcInfo],
        ),
    }

def _platform_attrs(*, platform_type = None, add_environment_plist = False):
    """Returns a dictionary for rules that must know about the Apple platform being targeted.

    Args:
        platform_type: A string value to indicate the default `platform_type`. If none is given, the
            `platform_type` attribute will be assumed mandatory and must be given by the user.
        add_environment_plist: Adds the private `_environment_plist` attribute for the given
            `platform_type`. This requires that `platform_type` is defined by the rule and not the
            user; if the `platform_type` argument is not set, this will raise an internal error.
    """
    platform_attrs = {
        # Minimum OS version is treated as mandatory on all Apple rules. This should always be given
        # by the user or assigned by a macro on platform-aware rules.
        "minimum_os_version": attr.string(
            doc = """
A required string indicating the minimum OS version supported by the target, represented as a
dotted version number (for example, "9.0").
""",
            mandatory = True,
        ),
    }

    if platform_type:
        # If platform_type is given when the rule is constructed, treat the platform_type attribute
        # as predefined and leave it undocumented. In this sense, the platform_type is treated as
        # immutable and an implementation detail of linking even though it is not a private attr.
        platform_attrs |= {
            "platform_type": attr.string(default = platform_type),
        }
    else:
        # Otherwise, require the user of the rule to define the platform_type.
        platform_attrs |= {
            "platform_type": attr.string(
                doc = """
The target Apple platform for which to create a binary. This dictates which SDK
is used for compilation/linking and which flag is used to determine the
architectures to target. For example, if `ios` is specified, then the output
binaries/libraries will be created combining all architectures specified by
`--ios_multi_cpus`. Options are:

*   `ios`: architectures gathered from `--ios_multi_cpus`.
*   `macos`: architectures gathered from `--macos_cpus`.
*   `tvos`: architectures gathered from `--tvos_cpus`.
*   `watchos`: architectures gathered from `--watchos_cpus`.
""",
                mandatory = True,
            ),
        }
    if add_environment_plist:
        if not platform_type:
            fail("Internal Error: An environment plist attribute requires a platform_type to be " +
                 "defined by the rule definition.")
        platform_attrs |= {
            "_environment_plist": attr.label(
                allow_single_file = True,
                default = "@build_bazel_rules_apple//apple/internal:environment_plist_{}".format(
                    platform_type,
                ),
            ),
        }
    return platform_attrs

def _test_bundle_attrs():
    """Attributes required for rules that are built to support test rules like ios_unit_test."""
    return {
        "secure_features": attr.string_list(
            doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this test bundle, independent of the test host (if any). Including
`"apple.enable_enhanced_security"` is required when building for `arm64e` or `arm64e.x1`.
""",
        ),
        # We need to add an explicit output attribute so that the output file name from the test
        # bundle target matches the test name, otherwise, it we'd be breaking the assumption that
        # ios_unit_test(name = "Foo") creates a :Foo.zip target.
        # This is an implementation detail attribute, so it's not documented on purpose.
        "test_bundle_output": attr.output(mandatory = True),
    }

def _test_host_attrs(
        *,
        aspects,
        is_mandatory = False,
        providers):
    """Returns a dictionary of required attributes to handle the test host.

    Args:
        aspects: A list of aspects to apply to the test_host attribute.
        is_mandatory: Bool to indicate if the test_host should be marked as mandatory such that the
            test_host must be given explicitly by the user.
        providers: A list of lists of providers. The resolved test_host must conform to all of the
            providers mentioned in at least one of the inner lists, as the `providers` attribute on
            `attr.label` requires. Can also be expressed as a list of providers for convenience, as
            `attr.label`'s `providers` attribute allows.
    """
    return {
        "test_host": attr.label(
            aspects = aspects,
            mandatory = is_mandatory,
            providers = providers,
        ),
    }

def _signing_attrs(
        *,
        default_bundle_id_suffix = bundle_id_suffix_default.no_suffix,
        supports_capabilities = True,
        profile_extension = ".mobileprovision"):
    """Returns the attribute required to support custom bundle identifiers for the given target.

    Args:
        default_bundle_id_suffix: String. A value from the bundle_id_suffix_default struct that will
            be used to indicate the default source for the bundle ID suffix, if one is composed from
            a base bundle ID.
        supports_capabilities: Boolean. Indicates if the attributes generated should support
            entitlements and capabilities for code signing.
        profile_extension: A file extension that will be required for the provisioning profile.
            Optional. This is `.mobileprovision` by default.
    """
    signing_attrs = {
        "_bundle_id_suffix_default": attr.string(
            default = default_bundle_id_suffix,
            doc = """
An internally-defined string to indicate the default suffix of the bundle ID, independent from the
user-specified `bundle_id_suffix`. This acts as a constraint to force the _signing_attrs-assigned
bundle_id_suffix_default arg to be sourced from a common struct, and allows for better handling
special cases like sourcing the bundle name or handling a no-suffix case.
""",
            values = [
                bundle_id_suffix_default.no_suffix,
                bundle_id_suffix_default.bundle_name,
                bundle_id_suffix_default.watchos_app,
            ],
        ),
        "bundle_id": attr.string(
            doc = """
The bundle ID (reverse-DNS path followed by app name) for this target. Only use this attribute if
the bundle ID is not intended to be composed through an assigned base bundle ID rule found within
`signed_capabilities`.
""" if supports_capabilities else """
The bundle ID (reverse-DNS path followed by app name) for this target. Only use this attribute if
the bundle ID is not intended to be composed through an assigned base bundle ID referenced by
`base_bundle_id`.
""",
        ),
        "bundle_id_suffix": attr.string(
            default = default_bundle_id_suffix,
            doc = """
A string to act as the suffix of the composed bundle ID. If this target's bundle ID is composed from
a base bundle ID rule found within `signed_capabilities`, then this string will be appended to the
end of the bundle ID following a "." separator.
""" if supports_capabilities else """
A string to act as the suffix of the composed bundle ID. If this target's bundle ID is composed from
the base bundle ID rule referenced by `base_bundle_id`, then this string will be appended to the end
of the bundle ID following a "." separator.
""",
        ),
        "provisioning_profile": attr.label(
            allow_single_file = [profile_extension],
            doc = """
The provisioning profile (`{profile_extension}` file) to use when creating the bundle. This value is
optional for simulator builds as the simulator doesn't fully enforce entitlements, but is
required for device builds.
""".format(profile_extension = profile_extension),
        ),
    }
    if supports_capabilities:
        signing_attrs |= {
            "entitlements": attr.label(
                allow_single_file = True,
                doc = """
The entitlements file required for device builds of this target. If absent, the default entitlements
from the provisioning profile will be used.

The following variables are substituted in the entitlements file: `$(CFBundleIdentifier)` with the
bundle ID of the application and `$(AppIdentifierPrefix)` with the value of the
`ApplicationIdentifierPrefix` key from the target's provisioning profile.
""",
            ),
            "entitlements_validation": attr.string(
                default = entitlements_validation_mode.loose,
                doc = """
An `entitlements_validation_mode` to control the validation of the requested entitlements against
the provisioning profile to ensure they are supported.
""",
                values = [
                    entitlements_validation_mode.error,
                    entitlements_validation_mode.warn,
                    entitlements_validation_mode.loose,
                    entitlements_validation_mode.skip,
                ],
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target. Including `"apple.enable_enhanced_security"` is required when building for `arm64e` or
`arm64e.x1`. Opting into runtime Checked Pointer Arithmetic overflow enforcement on `arm64e.x1`
slices additionally requires `"apple.checked_allocations"` and
`"apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"`.
""",
            ),
            "shared_capabilities": attr.label_list(
                providers = [[AppleSharedCapabilityInfo]],
                doc = """
A list of shared `apple_capability_set` rules to represent the capabilities that a code sign aware
Apple bundle rule output should have. These can define the formal prefix for the target's
`bundle_id` and can further be merged with information provided by `entitlements`, if defined by any
capabilities found within the `apple_capability_set`.
""",
            ),
        }
    else:
        signing_attrs |= {
            "base_bundle_id": attr.label(
                providers = [[AppleBaseBundleIdInfo]],
                doc = """
The base bundle ID rule to dictate the form that a given bundle rule's bundle ID prefix should take.
""",
            ),
        }

    return signing_attrs

def _infoplist_attrs(*, default_infoplist = None):
    """Returns the attributes required to support a root Info.plist for the given target.

    Args:
        default_infoplist: A string representing a label to a default Info.plist. Optional. If not
            set or if set to None, the `infoplists` attribute will be considered mandatory for the
            user to set.
    """
    attr_args = {}
    if default_infoplist:
        attr_args["default"] = [Label(default_infoplist)]
    else:
        attr_args["mandatory"] = True
    return {
        "infoplists": attr.label_list(
            allow_empty = False,
            allow_files = [".plist"],
            doc = """
A list of .plist files that will be merged to form the Info.plist for this target. At least one file
must be specified. Please see
[Info.plist Handling](https://github.com/bazelbuild/rules_apple/blob/master/doc/common_info.md#infoplist-handling)
for what is supported.
""",
            **attr_args
        ),
    }

def _common_bundle_attrs():
    """Returns a dictionary of rule attributes common to all rules that produce Apple bundles."""
    return {
        "bundle_name": attr.string(
            mandatory = False,
            doc = """
The desired name of the bundle (without the extension). If this attribute is not set, then the name
of the target will be used instead.
""",
        ),
        "strings": attr.label_list(
            allow_files = [".strings"],
            doc = """
A list of `.strings` files, often localizable. These files are converted to binary plists (if they
are not already) and placed in the root of the final bundle, unless a file's immediate containing
directory is named `*.lproj`, in which case it will be placed under a directory with the same name
in the bundle.
""",
        ),
        "resources": attr.label_list(
            allow_files = True,
            aspects = [apple_resource_aspect, framework_provider_aspect],
            doc = """
A list of resources or files bundled with the bundle. The resources will be stored in the
appropriate resources location within the bundle.
""",
        ),
        "resource_locales": attr.label(
            doc = """
An `apple_resource_locales` target providing an allow list of locales to be included in the bundle.
""",
            providers = [AppleResourceLocalesInfo],
        ),
        "version": attr.label(
            providers = [[AppleBundleVersionInfo]],
            doc = """
An `apple_bundle_version` target that represents the version for this target. See
[`apple_bundle_version`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-general.md?cl=head#apple_bundle_version).
""",
        ),
        "_building_apple_bundle": attr.bool(
            default = True,
            doc = """
Internal attribute read by Apple rule transitions to set the
`building_apple_bundle` build setting.
""",
        ),
    }

def _device_family_attrs(*, allowed_families, is_mandatory = False):
    """Returns the attributes required to define device families for resource assets.

    Args:
        allowed_families: List of strings representing valid device families to compile assets
            compatible for the given target.
        is_mandatory: Boolean. If `True`, the `families` attribute must be set by the user.
            Optional.
    """
    extra_args = {}
    if not is_mandatory:
        extra_args["default"] = allowed_families
    return {
        "families": attr.string_list(
            mandatory = is_mandatory,
            allow_empty = False,
            doc = """
A list of device families supported by this extension. Valid values are `iphone` and `ipad`; at
least one must be specified.
""",
            **extra_args
        ),
    }

def _extensionkit_attrs():
    """Returns the attributes required to define a target as an ExtensionKit extension."""
    return {
        "extensionkit_extension": attr.bool(
            doc = "Indicates if this target should be treated as an ExtensionKit extension.",
        ),
    }

def _ipa_post_processor_attrs():
    """Returns the attributes required to support the deprecated ipa_post_processor feature."""

    return {
        "ipa_post_processor": attr.label(
            allow_files = True,
            executable = True,
            cfg = "exec",
            doc = """
A tool that edits this target's archive after it is assembled but before it is signed. The tool is
invoked with a single command-line argument that denotes the path to a directory containing the
unzipped contents of the archive; this target's bundle will be the directory's only contents.

Any changes made by the tool must be made in this directory, and the tool's execution must be
hermetic given these inputs to ensure that the result can be safely cached.
""",
        ),
    }

def _app_icon_attrs(
        *,
        icon_extension = ".appiconset",
        icon_parent_extension = ".xcassets",
        supports_alternate_icons = False):
    """Returns the attribute required to define app icons for the given target.

    Args:
        icon_extension: A String representing the extension required of the directory containing the
            app icon assets. Optional. Defaults to `.appiconset`.
        icon_parent_extension: A String representing the extension required of the parent directory
            of the directory containing the app icon assets. Optional. Defaults to `.xcassets`.
        supports_alternate_icons: Bool representing if the rule supports alternate icons. False by
            default.
    """
    app_icon_attrs = {
        "app_icons": attr.label_list(
            allow_files = True,
            doc = """
Files that comprise the app icons for the application. Each file must have a containing directory
named `*.{app_icon_parent_extension}/*.{app_icon_extension}` and there may be only one such
`.{app_icon_extension}` directory in the list. In Xcode 26+ for iOS/macOS/watchOS, an `*.icon`
bundle can be provided along with the `*.{app_icon_parent_extension}` bundle to support 26 and
pre-26 Apple OS rendering.""".format(
                app_icon_extension = icon_extension,
                app_icon_parent_extension = icon_parent_extension,
            ),
        ),
    }
    if supports_alternate_icons:
        app_icon_attrs |= {
            "primary_app_icon": attr.string(
                doc = """
An optional String to identify the name of the primary app icon when alternate app icons have been
provided for the app. This should match both the `*.icon` bundle in iOS/macOS/watchOS 26+ and the
`*.{app_icon_parent_extension}/.appiconset` bundle's AppIcon resource in previous versions of
iOS/macOS/watchOS.
""".format(
                    app_icon_parent_extension = icon_parent_extension,
                ),
            ),
        }
    return app_icon_attrs

def _settings_bundle_attrs():
    """Returns the attribute required to support settings bundles for a given target."""
    return {
        "settings_bundle": attr.label(
            aspects = [apple_resource_aspect],
            providers = [[AppleBundleImportInfo], [AppleResourceBundleInfo], [apple_common.Objc]],
            doc = """
A resource bundle (e.g. `apple_bundle_import`) target that contains the files that make up the
application's settings bundle. These files will be copied into the root of the final application
bundle in a directory named `Settings.bundle`.
""",
        ),
    }

def _simulator_runner_template_attr():
    """Returns the attribute required to `bazel run` a *_application target with an Apple sim."""

    return {
        "_runner_template": attr.label(
            allow_single_file = True,
            cfg = "exec",
            default = Label(
                "@build_bazel_rules_apple//apple/internal/templates:apple_simulator_template",
            ),
        ),
    }

# Returns the aspects required to support a test host for a given target.
_TEST_HOST_ASPECTS = [framework_provider_aspect]

# Returns the default root Info.plist required to support a test bundle rule.
_test_bundle_infoplist = "@build_bazel_rules_apple//apple/testing:DefaultTestBundlePlist"

rule_attrs = struct(
    app_icon_attrs = _app_icon_attrs,
    aspects = struct(test_host_aspects = _TEST_HOST_ASPECTS),
    binary_linking_attrs = _binary_linking_attrs,
    common_attrs = _common_attrs,
    common_bundle_attrs = _common_bundle_attrs,
    common_tool_attrs = _common_tool_attrs,
    common_exec_groups = _common_exec_groups,
    device_family_attrs = _device_family_attrs,
    extensionkit_attrs = _extensionkit_attrs,
    infoplist_attrs = _infoplist_attrs,
    ipa_post_processor_attrs = _ipa_post_processor_attrs,
    platform_attrs = _platform_attrs,
    settings_bundle_attrs = _settings_bundle_attrs,
    signing_attrs = _signing_attrs,
    simulator_runner_template_attr = _simulator_runner_template_attr,
    static_library_archive_attrs = _static_library_archive_attrs,
    test_bundle_attrs = _test_bundle_attrs,
    test_host_attrs = _test_host_attrs,
    defaults = struct(
        allowed_families = struct(
            ios = ["iphone", "ipad"],
            macos = ["mac"],
            tvos = ["tv"],
            visionos = ["vision"],
            watchos = ["watch"],
        ),
        test_bundle_infoplist = _test_bundle_infoplist,
    ),
)
