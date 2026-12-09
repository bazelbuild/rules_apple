# Copyright 2020 The Bazel Authors. All rights reserved.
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

"""ios_static_framework Starlark tests."""

load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_output_group_info_files_test.bzl",
    "analysis_output_group_info_files_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

analysis_ios_sim_target_actions_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:apple_platform_type": "ios",
        "//command_line_option:cpu": "ios_sim_arm64",
        "//command_line_option:platforms": ["//buildenv/platforms/apple/simulator:ios_arm64"],
    },
)

analysis_ios_sim_x86_64_target_actions_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:apple_platform_type": "ios",
        "//command_line_option:cpu": "ios_x86_64",
        "//command_line_option:platforms": ["//buildenv/platforms/apple/simulator:ios_x86_64"],
    },
)

def ios_static_framework_test_suite(name):
    """Test suite for ios_static_framework.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Tests Swift ios_static_framework builds correctly for sim_arm64 and x86_64 cpus.
    archive_contents_test(
        name = "{}_swift_sim_arm64_builds_using_ios_multi_cpus".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        cpus = {
            "ios_multi_cpus": ["x86_64", "sim_arm64"],
        },
        binary_test_file = "$BUNDLE_ROOT/SwiftFmwk",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        macho_load_commands_not_contain = ["cmd LC_VERSION_MIN_IPHONEOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_x86_64_builds_using_ios_multi_cpus".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        cpus = {
            "ios_multi_cpus": ["x86_64", "sim_arm64"],
        },
        binary_test_file = "$BUNDLE_ROOT/SwiftFmwk",
        binary_test_architecture = "x86_64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        macho_load_commands_not_contain = ["cmd LC_VERSION_MIN_IPHONEOS"],
        tags = [name],
    )

    # Tests Swift ios_static_framework builds correctly for platforms.
    archive_contents_test(
        name = "{}_swift_sim_arm64_builds_using_platform".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        cpus = {
            "platforms": ["//buildenv/platforms/apple/simulator:ios_arm64"],
            "ios_multi_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/SwiftFmwk",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        macho_load_commands_not_contain = ["cmd LC_VERSION_MIN_IPHONEOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_x86_64_builds_using_platform".format(name),
        build_type = "simulator",
        binary_test_file = "$BUNDLE_ROOT/SwiftFmwk",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        cpus = {
            "platforms": ["//buildenv/platforms/apple/simulator:ios_x86_64"],
            "ios_multi_cpus": [],
        },
        binary_test_architecture = "x86_64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        macho_load_commands_not_contain = ["cmd LC_VERSION_MIN_IPHONEOS"],
        tags = [name],
    )

    # Test that it's permitted for a static framework to have multiple
    # `swift_library` dependencies if only one module remains after excluding
    # the transitive closure of `avoid_deps`. Likewise, make sure that the
    # symbols from the avoided deps aren't linked in. (In a situation like
    # this, the user must provide those dependencies separately if they are
    # needed.)
    archive_contents_test(
        name = "{}_swift_avoid_deps_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_fmwk_with_swift_and_avoid_deps",
        contains = [
            "$BUNDLE_ROOT/Modules/SwiftFmwkUpperLib.swiftmodule/arm64.swiftdoc",
            "$BUNDLE_ROOT/Modules/SwiftFmwkUpperLib.swiftmodule/arm64.swiftinterface",
        ],
        binary_test_file = "$BUNDLE_ROOT/SwiftFmwkUpperLib",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_$s17SwiftFmwkUpperLib5DummyVMn"],
        binary_not_contains_symbols = [
            "_$s17SwiftFmwkLowerLib5DummyVMn",
            "_$s18SwiftFmwkLowestLib5DummyVMn",
        ],
        tags = [name],
    )

    # Test that the Swift generated header is propagated to the Headers visible
    # within this iOS framework along with the swift interfaces and modulemap.
    archive_contents_test(
        name = "{}_swift_generates_header_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_with_generated_header",
        contains = [
            "$BUNDLE_ROOT/Headers/SwiftStaticFmwkWithGenHeader.h",
            "$BUNDLE_ROOT/Modules/module.modulemap",
            "$BUNDLE_ROOT/Modules/SwiftStaticFmwkWithGenHeader.swiftmodule/arm64.swiftdoc",
            "$BUNDLE_ROOT/Modules/SwiftStaticFmwkWithGenHeader.swiftmodule/arm64.swiftinterface",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Modules/SwiftStaticFmwkWithGenHeader.swiftmodule/arm64.package.swiftinterface",
            "$BUNDLE_ROOT/Modules/SwiftStaticFmwkWithGenHeader.swiftmodule/arm64.private.swiftinterface",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_package_swiftinterfaces_output_group_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        output_group_name = "package_swiftinterfaces",
        expected_outputs = [
            "swift_ios_static_framework-intermediates/SwiftFmwk.framework/Modules/SwiftFmwk.swiftmodule/arm64.package.swiftinterface",
            "swift_ios_static_framework-intermediates/SwiftFmwk.framework/Modules/SwiftFmwk.swiftmodule/x86_64.package.swiftinterface",
        ],
        tags = [name],
    )

    analysis_ios_sim_target_actions_test(
        name = "{}_import_compiles_public_swiftinterface_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:iOSImportedSwiftStaticFramework",
        target_mnemonic = "SwiftCompileModuleInterface",
        expected_argv = ["arm64.swiftinterface"],
        tags = [name],
    )
    analysis_ios_sim_target_actions_test(
        name = "{}_import_prefers_package_swiftinterface_when_imported_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:iOSImportedSwiftStaticFrameworkWithPackageSwiftinterface",
        target_mnemonic = "SwiftCompileModuleInterface",
        expected_argv = ["arm64.package.swiftinterface"],
        tags = [name],
    )
    analysis_ios_sim_x86_64_target_actions_test(
        name = "{}_import_prefers_x86_64_package_swiftinterface_when_imported_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:iOSImportedSwiftStaticFrameworkWithPackageSwiftinterface",
        target_mnemonic = "SwiftCompileModuleInterface",
        expected_argv = ["x86_64.package.swiftinterface"],
        tags = [name],
    )
    analysis_failure_message_test(
        name = "{}_import_fails_with_multi_slice_package_swiftinterfaces_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:iOSImportedSwiftStaticFrameworkWithMultiSlicePackageSwiftinterfaces",
        expected_error = "Found conflicting 'arm64.package.swiftinterface' files in 'Swift3PFmwkWithGenHeader.swiftmodule' across multiple directories",
        tags = [name],
    )

    # Tests that attempting to generate dSYMs does not cause the build to fail
    # (apple_static_library does not generate dSYMs, and the bundler should not
    # unconditionally assume that the provider will be present).
    archive_contents_test(
        name = "{}_builds_with_dsyms_enabled_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_ios_static_framework",
        apple_generate_dsym = True,
        contains = ["$BUNDLE_ROOT/SwiftFmwk"],
        tags = [name],
    )

    # Verifies that bundle_name attribute changes the embedded static library, Clang module map,
    # and the name of the framework bundle.
    archive_contents_test(
        name = "{}_bundle_name_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_with_generated_header",
        contains = [
            "$ARCHIVE_ROOT/SwiftStaticFmwkWithGenHeader.framework/SwiftStaticFmwkWithGenHeader",
        ],
        text_test_file = "$BUNDLE_ROOT/Modules/module.modulemap",
        text_test_values = [
            "module SwiftStaticFmwkWithGenHeader",
            "header \"SwiftStaticFmwkWithGenHeader.h\"",
        ],
        tags = [name],
    )

    # Tests sdk_dylib and sdk_framework attributes are captured into the modulemap.
    archive_contents_test(
        name = "{}_generated_modulemap_file_content_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_from_objc_library",
        text_test_file = "$BUNDLE_ROOT/Modules/module.modulemap",
        text_test_values = [
            "link \"c++\"",
            "link \"sqlite3\"",
        ],
        tags = [name],
    )

    # Tests framework bundle does not contain resources when "exclude_resources = True",
    # but does include headers set in the "hdrs" attribute.
    archive_contents_test(
        name = "{}_excludes_transitive_resources_and_contains_header_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_with_header_and_exclude_resources",
        contains = [
            "$BUNDLE_ROOT/static_framework_with_header_and_exclude_resources",
            "$BUNDLE_ROOT/Headers/shared.h",
            "$BUNDLE_ROOT/Modules/module.modulemap",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/view_ios.nib",
        ],
        tags = [name],
    )

    # Tests framework bundle does not contain resources and headers
    # when "exclude_resources = True" and "hdrs" is not set.
    archive_contents_test(
        name = "{}_excludes_transitive_resources_and_header_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_with_no_header_and_exclude_resources",
        contains = [
            "$BUNDLE_ROOT/static_framework_with_no_header_and_exclude_resources",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Headers/shared.h",
            "$BUNDLE_ROOT/Modules/module.modulemap",
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/view_ios.nib",
        ],
        tags = [name],
    )

    # Tests framework bundle contains the expected transitive resources
    # when "exclude_resources = False".
    archive_contents_test(
        name = "{}_includes_transitive_resources_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_with_transitive_resources",
        contains = [
            "$BUNDLE_ROOT/static_framework_with_transitive_resources",
            "$BUNDLE_ROOT/Headers/shared.h",
            "$BUNDLE_ROOT/Modules/module.modulemap",
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/view_ios.nib",
        ],
        not_contains = ["$BUNDLE_ROOT/Info.plist"],
        asset_catalog_test_file = "$BUNDLE_ROOT/Assets.car",
        # The jq script iterate over all the assets in the asset catalog and verifies that one of
        # the assets is named "star_iphone".
        asset_catalog_test_jq_script = 'any(.[].Name; . == "star_iphone")',
        tags = [name],
    )

    # Tests secure features support for pointer authentication retains both the arm64 and arm64e
    # slices.
    archive_contents_test(
        name = "{}_pointer_authentication_arm64_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:pointer_authentication_static_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
        },
        binary_test_file = "$BUNDLE_ROOT/pointer_authentication_static_fmwk",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:pointer_authentication_static_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
        },
        binary_test_file = "$BUNDLE_ROOT/pointer_authentication_static_fmwk",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_x1_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:pointer_authentication_static_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        binary_test_file = "$BUNDLE_ROOT/pointer_authentication_static_fmwk",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    # Tests secure features support for validating features at the rule level.
    analysis_failure_message_test(
        name = "{}_secure_features_disabled_at_rule_level_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:enhanced_security_static_fmwk_with_rule_level_disabled_features",
        expected_error = "Attempted to enable the secure feature `trivial_auto_var_init` for the target at `//test/starlark_tests/targets_under_test/ios:enhanced_security_static_fmwk_with_rule_level_disabled_features`",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_trivial_auto_var_init_without_xcode_opt_in_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:trivial_auto_var_init_static_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64"],
        },
        binary_test_file = "$BUNDLE_ROOT/trivial_auto_var_init_static_fmwk",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
