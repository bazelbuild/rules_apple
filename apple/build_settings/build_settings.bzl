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

"""List of Bazel's rules_apple build settings."""

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

_BUILD_SETTINGS_PACKAGE = "@build_bazel_rules_apple//apple/build_settings"

# List of all registered build settings with command line flags at
# `rules_apple/apple/build_settings/BUILD`.
build_flags = {
    "add_debugger_entitlement": struct(
        doc = """
Forces adding the `get-task-allow` debugger entitlement when true.
""",
        default = False,
    ),
    "allow_asset_catalog_collisions": struct(
        doc = """
Downgrades `actool` duplicate asset-set ("is used by multiple") errors to warnings when true.
""",
        default = True,
    ),
    "direct_bundle_archive": struct(
        doc = """
When true, `BundleApp` (`bundletool_swift archive`) directly produces the final archive (including
optional DEFLATE compression) without spawning `ProcessAndSign` whenever legacy signing is disabled
and no `ipa_post_processor` is present. Enabling this setting requires a `bundletool_swift` binary
that supports `--control_schema_version=2`.
""",
        default = True,
    ),
    "force_clangrttool_on_mac": struct(
        doc = """
Indicates that `clangrttool` should be run on the Mac, rather than on Linux. This is an emergency
valve so the default can be flipped if we ever have a problem with the Apple `clangrttool` binary on
Linux, and should not be used or set by anyone except Apple BUILD rule maintainers.
""",
        default = True,
    ),
    "force_codesigningtool_on_mac": struct(
        doc = """
Indicates that `codesigningtool` should run on the Mac with `/usr/bin/codesign`, keeping
`adhoc_sign` inactive when ad-hoc signing is used. This is an emergency valve so the default can be
flipped if we ever have a problem with `codesigningtool` or `adhoc_sign`, and should not be used or
set by anyone except Apple BUILD rule maintainers.
""",
        default = False,
    ),
    "force_derq_on_mac": struct(
        doc = """
Indicates that `derq` should be run on the Mac, rather than on Linux. This is an emergency
valve so the default can be flipped if we ever have a problem with the Apple `derq` binary on
Linux, and should not be used or set by anyone except Apple BUILD rule maintainers.
""",
        default = False,
    ),
    "force_dossier_codesigningtool_on_mac": struct(
        doc = """
Indicates that `dossier_codesigningtool` should be run on the Mac, rather than on Linux. This is an
emergency valve so the default can be flipped if we ever have a problem with the Apple
`dossier_codesigningtool` binary on Linux, and should not be used or set by anyone except Apple
BUILD rule maintainers.
""",
        default = True,
    ),
    "force_imported_dynamic_framework_processor_on_mac": struct(
        doc = """
Indicates that `imported_dynamic_framework_processor` should be run on the Mac, rather than on
Linux. This is an emergency valve so the default can be flipped if we ever have a problem with the
Apple `imported_dynamic_framework_processor` binary on Linux, and should not be used or set by
anyone except Apple BUILD rule maintainers.
""",
        default = False,
    ),
    "force_plisttool_on_mac": struct(
        doc = """
Indicates that `plisttool` should be run on the Mac, rather than on Linux. This is an emergency
valve so the default can be flipped if we ever have a problem with the `plisttool` binary on Linux,
and should not be used or set by anyone except Apple BUILD rule maintainers.
""",
        default = False,
    ),
    "force_provisioning_profile_tool_on_mac": struct(
        doc = """
Indicates that `provisioning_profile_tool` should be run on the Mac, rather than on Linux. This is
an emergency valve so the default can be flipped if we ever have a problem with the Apple
`provisioning_profile_tool` binary on Linux, and should not be used or set by anyone except Apple
BUILD rule maintainers.
""",
        default = False,
    ),
    "signing_certificate_name": struct(
        doc = """
Declare a code signing identity, to be used in all code signing flows related to the rules.
""",
        default = "",
    ),
    "use_property_list_encoder": struct(
        doc = """
Encodes binary property lists emitted by `plisttool` (actions with `binary = True`) using Swift's
`PropertyListEncoder` instead of `PropertyListSerialization`.
""",
        default = True,
    ),
    "use_tree_artifacts_outputs": struct(
        doc = """
Enables Bazel's tree artifacts for Apple bundle rules (instead of archives).
""",
        default = False,
    ),
    "use_zip_writer_on_mac": struct(
        doc = """
Enables `ZipWriter` instead of `/usr/bin/ditto` when creating archives on macOS in `Archive` actions
(`ImportedDynamicFrameworkProcessor`, `ClangRuntimeLibsCopy`, and `GenerateCodesigningDossier`). Can
be set to false as an emergency rollback valve.
""",
        default = True,
    ),
    "warnings_as_errors": struct(
        doc = """
Elevates Apple rule compiler and validation warnings to errors.
""",
        default = False,
    ),
    "validate_app_intents": struct(
        doc = """
Enables App Intents validation to verify that all necessary targets correctly
advertise their required App Intents aspect hints.
""",
        default = True,
    ),
    "validate_strings_with_plisttool": struct(
        doc = """
Validates `.strings` and `.stringsdict` files (including `*.mergeable.strings`) in a single batched
`ValidateStrings` validation action per bundle using `plisttool` in non-optimized builds.
""",
        default = False,
    ),
}

# List of all registered build settings without command line flags at
# `rules_apple/apple/build_settings/BUILD`.
build_settings = {
    "building_apple_bundle": struct(
        doc = """
This is set to True if the target configuration is building a bundled Apple binary. For example,
an `ios_application`, `watchos_extension`, or `macos_unit_test`, but *not* a
`macos_command_line_application`.

This can be tested by clients to provide conditional behavior depending on whether or not a
library is being built as a dependency of a bundled executable.
""",
        default = False,
    ),
    "enable_wip_features": struct(
        doc = """
Enables functionality that is still a work in progress, with interfaces and output that can change
at any time, that is only ready for automated testing now.

This could indicate functionality intended for a future release of the Apple BUILD rules, or
functionality that is never intended to be production-ready but is required of automated testing.
""",
        default = False,
    ),
    "thin_for_device_model": struct(
        doc = """
A target device model string (e.g. 'iPhone14,6') used to thin the application via actool.
""",
        default = "",
    ),
    "thin_for_os_version": struct(
        doc = """
A target OS version string (e.g. '15.0') used to thin the application via actool.
""",
        default = "",
    ),
    "bundle_watch_apps": struct(
        doc = """
Toggle whether to bundle included watchOS applications within an iOS application.
""",
        default = True,
    ),
    "codesign_simulator_bundles": struct(
        doc = """
Tri-state string ('true', 'false', or '') to force simulator bundle codesigning on or off, overrides standard define behaviour.
""",
        default = "",
        values = ["true", "false", ""],
    ),
    "compress_zip": struct(
        doc = """
Tri-state string ('true', 'false', or '') to force zip compression on or off, overrides standard define behaviour.
""",
        default = "",
        values = ["true", "false", ""],
    ),
    "locales_to_include": struct(
        doc = """
Comma-separated list of locales to include in the bundle, overriding `--define=apple.locales_to_include` when non-empty.
""",
        default = "",
    ),
}

_local_build_settings_packages_by_name = {k: _BUILD_SETTINGS_PACKAGE for k in build_settings.keys()}
_local_build_flags_packages_by_name = {k: _BUILD_SETTINGS_PACKAGE for k in build_flags.keys()}

_all_starlark_build_config_packages_by_name = (
    _local_build_settings_packages_by_name |
    _local_build_flags_packages_by_name
)

build_settings_labels = struct(
    all_labels = [
        "{package}:{target_name}".format(
            package = package,
            target_name = target_name,
        )
        for target_name, package in _all_starlark_build_config_packages_by_name.items()
    ],
    **{
        target_name: "{package}:{target_name}".format(
            package = package,
            target_name = target_name,
        )
        for target_name, package in _all_starlark_build_config_packages_by_name.items()
    }
)
