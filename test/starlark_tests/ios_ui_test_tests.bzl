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

"""ios_ui_test Starlark tests."""

load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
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
    "//test/starlark_tests/rules:output_text_match_test.bzl",
    "output_text_match_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

def ios_ui_test_test_suite(name):
    """Test suite for ios_ui_test.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_device_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "ui_test",
            "CFBundleIdentifier": "com.google.exampleTests",
            "CFBundleName": "ui_test",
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
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test",
        output_group_name = "dsyms",
        expected_outputs = [
            "app.app.dSYM",
            "ui_test.xctest.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_apple_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test",
        expected_direct_dsyms = ["ui_test.xctest.dSYM"],
        expected_transitive_dsyms = ["app.app.dSYM", "ui_test.xctest.dSYM"],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_test_bundle_id_override".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_custom_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "my.test.bundle.id",
        },
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_test_bundle_id_same_as_test_host_error".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_invalid_bundle_id",
        expected_error = "The test bundle's identifier of 'com.google.example' can't be the same as the test host's bundle identifier. Please change one of them.",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_test_bundle_families_different_from_test_host_error".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_different_families",
        expected_error = "ERROR: The test at //test/starlark_tests/targets_under_test/ios:ui_test_different_families does not support the exact same families as its test host at //test/starlark_tests/targets_under_test/ios:app. These must match for correctness.",
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "ui_test_multiple_infoplists",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_test_target_bundles_framework".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_with_fmwk",
        tags = [name],
    )

    output_text_match_test(
        name = "{}_custom_test_host_bundle_name_test_runner_script_text_match".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_custom_test_host_bundle_name",
        files_match = {
            "ui_test_custom_test_host_bundle_name": [
                "TEST_HOST_BUNDLE_NAME=custom_test_host_bundle",
            ],
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_base_bundle_id_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_with_base_bundle_id_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example.ui-test-with-base-bundle-id-derived-bundle-id",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_with_pointer_authentication_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_ui_test",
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
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_ui_test",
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
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_ui_test_with_rule_level_disabled_features",
        expected_error = "Attempted to enable the secure feature `trivial_auto_var_init` for the target at `//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_ui_test_with_rule_level_disabled_features.__internal__.__test_bundle`",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_trivial_auto_var_init_without_xcode_opt_in_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_trivial_auto_var_init_ui_test",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    # Coverage: a UI test reports the binaries of the test bundle, its test host, and the
    # frameworks that the test bundle embeds.
    apple_test_coverage_test(
        name = "{}_coverage_with_fmwk_test".format(name),
        expected_covered_binaries = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/app-intermediates/app",
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/fmwk-intermediates/fmwk",
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/ui_test_with_fmwk.__internal__.__test_bundle-intermediates/ui_test_with_fmwk",
        ],
        not_expected_env_keys = ["APPLE_COVERAGE"],
        not_expected_runfiles = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/resources/test.m",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ui_test_with_fmwk",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
