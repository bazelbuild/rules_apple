# Copyright 2019 The Bazel Authors. All rights reserved.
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

"""ios_unit_test Starlark tests."""

load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "make_analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_output_group_info_files_test.bzl",
    "analysis_output_group_info_files_test",
)
load(
    "//test/starlark_tests/rules:apple_dsym_bundle_info_test.bzl",
    "apple_dsym_bundle_info_test",
)
load(
    "//test/starlark_tests/rules:apple_test_coverage_test.bzl",
    "apple_test_coverage_test",
)
load(
    "//test/starlark_tests/rules:apple_verification_test.bzl",
    "apple_verification_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:infoplist_contents_test.bzl",
    "infoplist_contents_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

analysis_failure_message_with_device_platform_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:platforms": "//buildenv/platforms/apple:ios_arm64",
    },
)

def ios_unit_test_test_suite(name):
    """Test suite for ios_unit_test.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_device_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_resources_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
            "$BUNDLE_ROOT/Another.plist",
        ],
        plist_test_file = "$BUNDLE_ROOT/Info.plist",
        plist_test_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "unit_test",
            "CFBundleIdentifier": "com.google.exampleTests",
            "CFBundleName": "unit_test",
            "CFBundlePackageType": "BNDL",
            "CFBundleSupportedPlatforms:0": "iPhone*",
            "DTCompiler": "com.apple.compilers.llvm.clang.1_0",
            "DTPlatformBuild": "*",
            "DTPlatformName": "iphone*",
            "DTPlatformVersion": "*",
            "DTSDKBuild": "*",
            "DTSDKName": "iphone*",
            "DTXcode": "*",
            "DTXcodeBuild": "*",
            "MinimumOSVersion": common.min_os_ios.min_deployment_target,
            "UIDeviceFamily:0": "1",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        output_group_name = "dsyms",
        expected_outputs = [
            "app.app.dSYM",
            "unit_test.xctest.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_apple_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        expected_direct_dsyms = ["unit_test.xctest.dSYM"],
        expected_transitive_dsyms = ["app.app.dSYM", "unit_test.xctest.dSYM"],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_test_bundle_id_override".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_custom_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "my.test.bundle.id",
        },
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_test_bundle_id_same_as_test_host_error".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_invalid_bundle_id",
        expected_error = "The test bundle's identifier of 'com.google.example' can't be the same as the test host's bundle identifier. Please change one of them.",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_test_bundle_families_different_from_test_host_error".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_different_families",
        expected_error = "ERROR: The test at //test/starlark_tests/targets_under_test/ios:unit_test_different_families does not support the exact same families as its test host at //test/starlark_tests/targets_under_test/ios:app. These must match for correctness.",
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "unit_test_multiple_infoplists",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_bundles_framework".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_fmwk",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_bundles_framework_from_objc_library_data".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resources.framework/fmwk_with_resources",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_fmwk_from_objc_library_data",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_bundles_imported_framework".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_imported_fmwk",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_does_not_bundle_framework_if_host_does".format(name),
        build_type = "simulator",
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_host_importing_same_fmwk",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_does_not_bundle_resources_from_host_or_shared_framework".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/nonlocalized.strings",
        ],
        not_contains = [
            "$BUNDLE_ROOT/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/basic.bundle/nested/should_be_nested.strings",
            "$BUNDLE_ROOT/basic.bundle/should_be_binary.plist",
            "$BUNDLE_ROOT/basic.bundle/should_be_binary.strings",
            "$BUNDLE_ROOT/empty.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:dedupe_test_test",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_builds_without_test_host".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_no_host",
        cpus = {
            "ios_multi_cpus": ["x86_64"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_builds_with_swift_dep".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_swift_deps",
        cpus = {
            "ios_multi_cpus": ["x86_64"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.min_deployment_target, "platform IOSSIMULATOR"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compilation_mode_on_apple_resource_locales_filter_test".format(name),
        build_type = "device",
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_it",
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_base_bundle_id_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_base_bundle_id_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example.unit-test-with-base-bundle-id-derived-bundle-id",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_with_pointer_authentication_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_unit_test",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_pointer_authentication_arm64_device_archs_with_pointer_authentication_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_unit_test",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_secure_features_disabled_at_rule_level_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_unit_test_with_rule_level_disabled_features",
        expected_error = "Attempted to enable the secure feature `trivial_auto_var_init` for the target at `//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_unit_test_with_rule_level_disabled_features.__internal__.__test_bundle`",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_non_entitled_target_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_checked_allocations",
        expected_error = """
Hardware Memory Tagging (ARM MTE) secure_features ["apple.checked_allocations"] are process-level \
entitlements and cannot be set on non-entitled target \
`//test/starlark_tests/targets_under_test/ios:unit_test_with_checked_allocations.__internal__.__test_bundle`.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_trivial_auto_var_init_without_xcode_opt_in_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_trivial_auto_var_init_unit_test",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_apple_runfiles_data_in_resource_rule_fails_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_resource_group_with_runfiles",
        expected_error = "apple_runfiles_data targets cannot be included in Apple resource rules because runfiles reside on the host filesystem (TEST_SRCDIR) and are not bundled into Apple packages.",
        tags = [name],
    )

    # Coverage: `TEST_BINARIES_FOR_LLVM_COV` must list the binary of every bundle whose code can run
    # in the test (the test bundle, its test host, and any embedded frameworks), and those binaries
    # must be in the runfiles. Sources from dependencies are not needed by `llvm-cov`.
    coverage_targets_dir = "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios"
    test_lib_source = "third_party/bazel_rules/rules_apple/test/starlark_tests/resources/test.m"

    apple_test_coverage_test(
        name = "{}_coverage_no_host_test".format(name),
        expected_covered_binaries = [
            coverage_targets_dir + "/unit_test_no_host.__internal__.__test_bundle-intermediates/unit_test_no_host",
        ],
        not_expected_env_keys = ["APPLE_COVERAGE"],
        not_expected_runfiles = [test_lib_source],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_no_host",
        tags = [name],
    )

    apple_test_coverage_test(
        name = "{}_coverage_with_host_test".format(name),
        expected_covered_binaries = [
            coverage_targets_dir + "/app-intermediates/app",
            coverage_targets_dir + "/unit_test.__internal__.__test_bundle-intermediates/unit_test",
        ],
        not_expected_env_keys = ["APPLE_COVERAGE"],
        not_expected_runfiles = [test_lib_source],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test",
        tags = [name],
    )

    apple_test_coverage_test(
        name = "{}_coverage_with_fmwk_test".format(name),
        expected_covered_binaries = [
            coverage_targets_dir + "/fmwk-intermediates/fmwk",
            coverage_targets_dir + "/unit_test_with_fmwk.__internal__.__test_bundle-intermediates/unit_test_with_fmwk",
        ],
        not_expected_env_keys = ["APPLE_COVERAGE"],
        not_expected_runfiles = [test_lib_source],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_fmwk",
        tags = [name],
    )

    apple_test_coverage_test(
        name = "{}_coverage_with_fmwk_and_host_with_fmwk_test".format(name),
        expected_covered_binaries = [
            coverage_targets_dir + "/app_with_fmwk-intermediates/app_with_fmwk",
            coverage_targets_dir + "/fmwk-intermediates/fmwk",
            coverage_targets_dir + "/unit_test_with_fmwk_and_host_with_fmwk.__internal__.__test_bundle-intermediates/unit_test_with_fmwk_and_host_with_fmwk",
        ],
        not_expected_env_keys = ["APPLE_COVERAGE"],
        not_expected_runfiles = [test_lib_source],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:unit_test_with_fmwk_and_host_with_fmwk",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
