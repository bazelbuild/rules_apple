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

"""macos_bundle Starlark tests."""

load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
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
    "//test/starlark_tests/rules:apple_dsym_bundle_info_test.bzl",
    "apple_dsym_bundle_info_test",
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
    "//test/starlark_tests/rules:plisttool_action_test.bzl",
    "plisttool_action_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

analysis_target_actions_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

def macos_bundle_test_suite(name):
    """Test suite for macos_bundle.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that a macOS bundle pinned to macOS by ipa_post_processor and ad-hoc signed via
    # adhoc_sign (ProcessAndSign and BundleTreeApp on Darwin when force_codesigningtool_on_mac is
    # False) passes `codesign --verify`.
    apple_verification_test(
        name = "{}_xplat_codesigning_with_post_processor_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_w_post_processor",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_xplat_codesigning_tree_artifact_with_post_processor_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_w_post_processor",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_additional_contents_test".format(name),
        build_type = "device",
        contains = [
            "$CONTENT_ROOT/Additional/additional.txt",
            "$CONTENT_ROOT/Nested/non_nested.txt",
            "$CONTENT_ROOT/Nested/nested/nested.txt",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "bundle",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "bundle",
            "CFBundlePackageType": "BNDL",
            "CFBundleSupportedPlatforms:0": "MacOSX",
            "DTCompiler": "com.apple.compilers.llvm.clang.1_0",
            "DTPlatformBuild": "*",
            "DTPlatformName": "macosx",
            "DTPlatformVersion": "*",
            "DTSDKBuild": "*",
            "DTSDKName": "macosx*",
            "DTXcode": "*",
            "DTXcodeBuild": "*",
            "LSMinimumSystemVersion": common.min_os_macos.min_deployment_target,
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_correct_rpath_header_value_test".format(name),
        build_type = "device",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundle",
        macho_load_commands_contain = ["path @executable_path/../Frameworks (offset 12)"],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_loader_macos_application_symbols_deduped_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_for_app",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundle_for_app",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_OBJC_CLASS_$_ObjectiveCSharedClass"],
        binary_not_contains_symbols = ["_OBJC_CLASS_$_ObjectiveCCommonClass"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_loader_macos_command_line_application_symbols_deduped_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_for_cmd_app",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundle_for_cmd_app",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_OBJC_CLASS_$_ObjectiveCSharedClass"],
        binary_not_contains_symbols = ["_OBJC_CLASS_$_ObjectiveCCommonClass"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_exported_symbols_list_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_dead_stripped",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundle_dead_stripped",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionShared"],
        binary_not_contains_symbols = ["_dontCallMeShared", "_anticipatedDeadCode"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_custom_linkopts_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_special_linkopts",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundle_special_linkopts",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_linkopts_test_anotherFunctionShared"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_bundle_name_with_different_extension_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_with_different_extension",
        compilation_mode = "opt",
        contains = [
            "$ARCHIVE_ROOT/bundle_with_different_extension.prefPane",
        ],
        not_contains = [
            "$ARCHIVE_ROOT/bundle_with_different_extension.bundle",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        output_group_name = "dsyms",
        expected_outputs = [
            "bundle.bundle.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        expected_direct_dsyms = ["bundle.bundle.dSYM"],
        expected_transitive_dsyms = ["bundle.bundle.dSYM"],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle_with_capability_set_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example.bundle-with-capability-set-derived-bundle-id",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_structure_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_fixture",
        contains = [
            "$CONTENT_ROOT/Info.plist",
            "$CONTENT_ROOT/MacOS/macos_bundle_fixture",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_post_processor_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_w_post_processor",
        contains = [
            "$RESOURCE_ROOT/post_processed.txt",
        ],
        text_test_file = "$RESOURCE_ROOT/post_processed.txt",
        text_test_values = [
            "^post-processed$",
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_process_and_sign_xplat_codesigning_with_post_processor_uses_adhoc_sign_on_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_w_post_processor",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign", "should_process"],
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
        ],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_xplat_codesigning_test(
        name = "{}_bundle_tree_app_xplat_codesigning_with_post_processor_uses_adhoc_sign_on_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_bundle_w_post_processor",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-remote",
            "no-sandbox",
        ],
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_requires_version_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundle",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
