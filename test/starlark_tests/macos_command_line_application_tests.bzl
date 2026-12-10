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

"""macos_command_line_application Starlark tests."""

load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//test/starlark_tests/rules:analysis_output_group_info_files_test.bzl",
    "analysis_output_group_info_files_test",
)
load(
    "//test/starlark_tests/rules:analysis_runfiles_test.bzl",
    "analysis_runfiles_dsym_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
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
load(
    ":common.bzl",
    "common",
)

visibility("private")

analysis_target_actions_macos_adhoc_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_explicit_adhoc_identity_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "-",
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

analysis_target_actions_opt_stripping_with_signing_certificate_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "Apple Development",
        "//command_line_option:macos_cpus": "arm64",
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:objc_enable_binary_stripping": True,
    },
)

def macos_command_line_application_test_suite(name):
    """Test suite for macos_command_line_application.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that an unprovisioned, unentitled binary ad-hoc signed by the linker (skipping
    # SignBinary) passes `codesign --verify` on macOS even when signing_certificate_name is set.
    apple_verification_test(
        name = "{}_xplat_codesigning_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_universal_binary_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        cpus = {
            "macos_cpus": ["x86_64", "arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_unstripped_identifier_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        env = {
            "EXPECTED_IDENTIFIER": ["cmd_app_basic"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/linker_signed_codesign_identifier_verifier.sh",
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
            "EXPECTED_IDENTIFIER": ["cmd_app_basic"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/linker_signed_codesign_identifier_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_opt_stripped_universal_codesign_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        objc_enable_binary_stripping = "True",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        cpus = {
            "macos_cpus": ["x86_64", "arm64"],
        },
        env = {
            "EXPECTED_IDENTIFIER": ["cmd_app_basic"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/linker_signed_codesign_identifier_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_linker_codesign_opt_stripped_no_lld_codesign_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        objc_enable_binary_stripping = "True",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        env = {
            "EXPECTED_IDENTIFIER": ["cmd_app_basic"],
        },
        target_features = ["-lld_compatible"],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        verifier_script = "verifier_scripts/linker_signed_codesign_identifier_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_xplat_codesigning_opt_stripped_info_plist_bundle_id_codesign_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        objc_enable_binary_stripping = "True",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        verifier_script = "verifier_scripts/bundle_id_codesigning_verifier.sh",
        tags = [name],
    )

    # Verifies that an unprovisioned universal binary with an embedded Info.plist signed via
    # SignBinary using adhoc_sign passes `codesign --verify` and binds the embedded Info.plist
    # bundle ID even when signing_certificate_name is set globally.
    apple_verification_test(
        name = "{}_xplat_codesigning_unprovisioned_info_plist_universal_binary_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        cpus = {
            "macos_cpus": ["x86_64", "arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_xplat_codesigning_unprovisioned_info_plist_bundle_id_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "Apple Development",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        verifier_script = "verifier_scripts/bundle_id_codesigning_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_info_plist_universal_binary_codesign_test".format(name),
        build_type = "device",
        cpus = {
            "macos_cpus": ["x86_64", "arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_swift_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic_swift",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    binary_contents_test(
        name = "{}_merged_info_plist_binary_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        embedded_plist_test_values = {
            "AnotherKey": "AnotherValue",
            "BuildMachineOSBuild": "*",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "cmd_app_info_plists",
            "CFBundleVersion": "1.0",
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
        tags = [name],
    )

    binary_contents_test(
        name = "{}_merged_info_and_launchd_plists_info_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        embedded_plist_test_values = {
            "AnotherKey": "AnotherValue",
            "BuildMachineOSBuild": "*",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "cmd_app_info_and_launchd_plists",
            "CFBundleVersion": "1.0",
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
        tags = [name],
    )

    binary_contents_test(
        name = "{}_merged_info_and_launchd_plists_launchd_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        embedded_plist_test_values = {
            "AnotherKey": "AnotherValue",
            "Label": "com.test.bundle",
        },
        plist_section_name = "__launchd_plist",
        tags = [name],
    )

    binary_contents_test(
        name = "{}_custom_linkopts_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_special_linkopts",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_linkopts_test_main"],
        tags = [name],
    )

    binary_contents_test(
        name = "{}_exported_symbols_list_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_dead_stripped",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionMain"],
        binary_not_contains_symbols = ["_dontCallMeMain"],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        output_group_name = "dsyms",
        expected_outputs = [
            "cmd_app_basic.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        expected_direct_dsyms = ["cmd_app_basic.dSYM"],
        expected_transitive_dsyms = ["cmd_app_basic.dSYM"],
        tags = [name],
    )

    analysis_runfiles_dsym_test(
        name = "{}_runfiles_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        expected_runfiles = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/cmd_app_basic.dSYM",
        ],
        tags = [name],
    )

    binary_contents_test(
        name = "{}_version_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic_version",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        embedded_plist_test_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleShortVersionString": "1.2",
            "CFBundleVersion": "1.2.3",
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
        tags = [name],
    )

    binary_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_with_capability_set_derived_bundle_id",
        binary_test_file = "$BINARY",
        compilation_mode = "opt",
        embedded_plist_test_values = {
            "CFBundleIdentifier": "com.bazel.app.example.cmd-app-with-capability-set-derived-bundle-id",
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_bundle_id_entitlements_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        verifier_script = "verifier_scripts/bundle_id_entitlements_verifier.sh",
        tags = [name],
    )

    # Verifies that XML and DER entitlements embedded into a standalone binary on Linux via
    # adhoc_sign (SignBinary on xplat) are readable via `codesign --display` on macOS.
    apple_verification_test(
        name = "{}_xplat_codesigning_bundle_id_entitlements_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        verifier_script = "verifier_scripts/bundle_id_entitlements_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_entitlements_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_xplat_codesigning_enhanced_security_without_entitlements_or_profile_entitlements_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        target_mnemonic = "SignBinary",
        expected_argv = ["--entitlements"],
        expected_inputs = [
            "cmd_app_enhanced_security_without_entitlements_or_profile_entitlements.entitlements",
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_xplat_codesigning_enhanced_security_without_entitlements_or_profile_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        target_mnemonic = "SignBinary",
        expected_argv = [
            "--codesign",
            "--identity '-'",
            "--entitlements",
        ],
        expected_inputs = [
            "cmd_app_enhanced_security_without_entitlements_or_profile_entitlements.entitlements",
        ],
        not_expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_dossier_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_argv = ["--entitlements-file-path"],
        expected_inputs = [
            "cmd_app_enhanced_security_without_entitlements_or_profile_entitlements.entitlements",
        ],
        not_expected_argv = ["--provisioning-profile-path"],
        tags = [name],
    )

    binary_contents_test(
        name = "{}_is_building_apple_bundle_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_to_test_building_apple_bundle",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_IsNotBuildingAppleBundle"],
        binary_not_contains_symbols = ["_IsBuildingAppleBundle"],
        tags = [name],
    )

    analysis_target_actions_macos_adhoc_signing_test(
        name = "{}_sign_binary_legacy_signing_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_macos_explicit_adhoc_identity_test(
        name = "{}_sign_binary_legacy_signing_explicit_adhoc_identity_uses_codesign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign", "--identity '-'"],
        not_expected_argv = ["--mobileprovision"],
        not_expected_inputs = ["_macos.provisionprofile"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_macos_signing_certificate_test(
        name = "{}_sign_binary_legacy_signing_with_signing_certificate_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    # cmd_app_basic has no provisioning_profile, entitlements, or embedded Info.plist, so when
    # force_codesigningtool_on_mac is False it relies on link-time ad-hoc signing and skips
    # SignBinary entirely.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_linker_signing_skips_sign_binary_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        target_mnemonic = "ObjcLink",
        expected_argv = ["-Wl,-adhoc_codesign"],
        not_expected_mnemonic = ["SignBinary"],
        tags = [name],
    )

    # cmd_app_basic skips SignBinary even when a global signing_certificate_name is set, because it
    # has no provisioning_profile, entitlements, or embedded Info.plist.
    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_linker_signing_with_signing_certificate_skips_sign_binary_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        target_mnemonic = "ObjcLink",
        expected_argv = ["-Wl,-adhoc_codesign"],
        not_expected_mnemonic = ["SignBinary"],
        tags = [name],
    )

    analysis_target_actions_opt_stripping_with_signing_certificate_test(
        name = "{}_linker_signing_opt_stripping_wires_strip_postprocess_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        target_mnemonic = "ObjcLink",
        expected_argv = ["-Wl,-adhoc_codesign"],
        not_expected_mnemonic = ["SignBinary"],
        tags = [name],
    )

    # Unprovisioned targets with an embedded __TEXT,__info_plist section run SignBinary with
    # adhoc_sign on xplat so special slot -1 (Info.plist) is bound deterministically, even when a
    # global signing_certificate_name is set.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_sign_binary_xplat_codesigning_embedded_info_plist_uses_adhoc_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        target_mnemonic = "SignBinary",
        expected_argv = [
            "--codesign",
            "--identity '-'",
        ],
        not_expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_sign_binary_xplat_codesigning_embedded_info_plist_with_signing_certificate_uses_adhoc_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_and_launchd_plists",
        target_mnemonic = "SignBinary",
        expected_argv = [
            "--codesign",
            "--identity '-'",
        ],
        not_expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_sign_binary_xplat_codesigning_version_only_with_signing_certificate_uses_adhoc_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic_version",
        target_mnemonic = "SignBinary",
        expected_argv = [
            "--codesign",
            "--identity '-'",
        ],
        not_expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # cmd_app_info_plists declares a provisioning_profile, which requires macOS signing.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_sign_binary_xplat_codesigning_with_provisioning_profile_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign", "--mobileprovision"],
        expected_inputs = ["_macos.provisionprofile"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    # Unprovisioned entitled targets run SignBinary with adhoc_sign on xplat even when
    # signing_certificate_name is set globally.
    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_sign_binary_xplat_codesigning_entitled_with_signing_certificate_uses_adhoc_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_enhanced_security_without_entitlements_or_profile",
        target_mnemonic = "SignBinary",
        expected_argv = [
            "--codesign",
            "--identity '-'",
            "--entitlements",
        ],
        not_expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_with_signing_certificate_test(
        name = "{}_sign_binary_signing_certificate_omits_provisioning_profile_input_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_info_plists",
        target_mnemonic = "SignBinary",
        expected_argv = ["--codesign /usr/bin/codesign", "--identity 'Apple Development'"],
        not_expected_argv = ["--mobileprovision"],
        not_expected_inputs = ["_macos.provisionprofile"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
