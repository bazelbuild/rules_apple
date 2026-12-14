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

"""macos_dylib Starlark tests."""

load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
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
    "//test/starlark_tests/rules:apple_dsym_bundle_info_test.bzl",
    "apple_dsym_bundle_info_test",
)
load(
    "//test/starlark_tests/rules:apple_verification_test.bzl",
    "apple_verification_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "binary_contents_test",
)

visibility("private")

analysis_target_actions_macos_adhoc_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_signing_certificate_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "Apple Development",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_with_signing_certificate_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "Apple Development",
        "//command_line_option:macos_cpus": "arm64",
    },
)

def macos_dylib_test_suite(name):
    """Test suite for macos_dylib.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    binary_contents_test(
        name = "{}_exported_symbols_list_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionShared"],
        binary_not_contains_symbols = ["_dontCallMeShared"],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib",
        output_group_name = "dsyms",
        expected_outputs = [
            "dylib.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib",
        expected_direct_dsyms = ["dylib.dSYM"],
        expected_transitive_dsyms = ["dylib.dSYM"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_bundle_id_in_codesigning_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib",
        verifier_script = "verifier_scripts/bundle_id_codesigning_verifier.sh",
        tags = [name],
    )

    # Tests secure features support for pointer authentication retains both the arm64 and arm64e
    # slices.
    binary_contents_test(
        name = "{}_pointer_authentication_arm64_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:pointer_authentication_dylib",
        cpus = {
            "macos_cpus": ["arm64", "arm64e"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    binary_contents_test(
        name = "{}_pointer_authentication_arm64e_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:pointer_authentication_dylib",
        cpus = {
            "macos_cpus": ["arm64", "arm64e"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    binary_contents_test(
        name = "{}_pointer_authentication_arm64e_x1_slice_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:pointer_authentication_dylib",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    # Tests secure features support for validating features at the rule level.
    analysis_failure_message_test(
        name = "{}_secure_features_disabled_at_rule_level_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_dylib_with_rule_level_disabled_features",
        expected_error = "Attempted to enable the secure feature `trivial_auto_var_init` for the target at `//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_dylib_with_rule_level_disabled_features`",
        tags = [name],
    )

    binary_contents_test(
        name = "{}_trivial_auto_var_init_without_xcode_opt_in_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_trivial_auto_var_init_dylib",
        cpus = {
            "macos_cpus": ["arm64"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    analysis_target_actions_macos_adhoc_signing_test(
        name = "{}_sign_binary_legacy_signing_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_macos_signing_certificate_test(
        name = "{}_sign_binary_legacy_signing_with_signing_certificate_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    # Verifies multiarch linker ad-hoc signing (arm64 + arm64e and arm64 + x86_64) passes
    # `codesign --verify` on macOS even when signing_certificate_name is set globally.
    apple_verification_test(
        name = "{}_linker_codesign_universal_arm64_arm64e_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        cpus = {
            "macos_cpus": ["arm64", "arm64e"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:pointer_authentication_dylib_unprovisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_universal_x86_64_arm64_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        cpus = {
            "macos_cpus": ["x86_64", "arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_opt_stripped_codesign_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        objc_enable_binary_stripping = "True",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        env = {
            "EXPECTED_IDENTIFIER": ["dylib_dead_stripped"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        verifier_script = "verifier_scripts/linker_signed_codesign_identifier_verifier.sh",
        tags = [name],
    )

    # dylib_dead_stripped has no provisioning_profile, so when force_codesigningtool_on_mac is False
    # it relies on link-time ad-hoc signing and skips SignBinary entirely.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_linker_signing_skips_sign_binary_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        target_mnemonic = "ObjcLink",
        expected_argv = ["-Wl,-adhoc_codesign"],
        not_expected_mnemonic = ["SignBinary"],
        tags = [name],
    )

    # dylib_dead_stripped skips SignBinary even when a global signing_certificate_name is set.
    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_linker_signing_with_signing_certificate_skips_sign_binary_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_dead_stripped",
        target_mnemonic = "ObjcLink",
        expected_argv = ["-Wl,-adhoc_codesign"],
        not_expected_mnemonic = ["SignBinary"],
        tags = [name],
    )

    # dylib declares a provisioning_profile, which requires macOS signing.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_sign_binary_xplat_codesigning_with_provisioning_profile_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign"],
        expected_inputs = ["_macos.provisionprofile"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_non_entitled_target_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:dylib_with_checked_allocations",
        expected_error = """
Hardware Memory Tagging (ARM MTE) secure_features ["apple.checked_allocations"] are process-level \
entitlements and cannot be set on non-entitled target \
`//test/starlark_tests/targets_under_test/macos:dylib_with_checked_allocations`.
""",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
