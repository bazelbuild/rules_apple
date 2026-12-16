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

"""ios_application Starlark tests."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "unittest",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//apple/internal/aspects:swift_const_values_aspect.bzl",
    "swift_const_values_aspect",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_arm64e_target_test",
    "make_analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_output_group_info_files_test.bzl",
    "analysis_output_group_info_files_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
    "analysis_target_actions_tree_artifacts_outputs_test",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_outputs_test.bzl",
    "analysis_target_outputs_test",
    "analysis_target_tree_artifacts_outputs_test",
)
load(
    "//test/starlark_tests/rules:apple_codesigning_dossier_info_provider_test.bzl",
    "apple_codesigning_dossier_info_provider_test",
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
    "binary_contents_test",
)
load(
    "//test/starlark_tests/rules:directory_test.bzl",
    "directory_test",
)
load(
    "//test/starlark_tests/rules:infoplist_contents_test.bzl",
    "infoplist_contents_test",
)
load(
    "//test/starlark_tests/rules:linkmap_test.bzl",
    "linkmap_test",
)
load(
    "//test/starlark_tests/rules:output_group_zip_contents_test.bzl",
    "output_group_zip_contents_test",
)
load(
    "//test/starlark_tests/rules:plisttool_action_test.bzl",
    "plisttool_action_test",
)
load(
    "//test/starlark_tests/rules:validation_action_artifact_test.bzl",
    "validation_output_contents_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

analysis_failure_message_with_mismatched_universal_architechtures_test = make_analysis_failure_message_test(
    config_settings = {"//command_line_option:ios_multi_cpus": "arm64,x86_64"},
)

analysis_failure_message_with_arm64_and_arm64e_target_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e"],
        "//command_line_option:watchos_cpus": [],
    },
)

analysis_failure_message_with_arm64e_x1_target_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64e.x1"],
        "//command_line_option:watchos_cpus": [],
    },
)

analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
        "//command_line_option:watchos_cpus": [],
    },
)

analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_ios_and_watchos_target_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
        "//command_line_option:watchos_cpus": ["arm64", "arm64e", "arm64e.x1"],
    },
)

analysis_failure_message_with_arm64_and_arm64e_ios_and_watchos_target_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e"],
        "//command_line_option:watchos_cpus": ["arm64", "arm64e"],
    },
)

analysis_failure_message_with_arm64_and_arm64e_flag_select_off_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e"],
        "//command_line_option:watchos_cpus": [],
        "//test/starlark_tests/targets_under_test/ios:enable_enhanced_security_test_flag": False,
    },
)

analysis_target_actions_multi_cpus_default_platform_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": "arm64,arm64e",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_multi_cpus_ios_arm64e_platform_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": "arm64,arm64e",
        "//command_line_option:macos_cpus": "arm64",
        "//command_line_option:platforms": "//buildenv/platforms/apple:ios_arm64e",
    },
)

analysis_target_actions_disable_legacy_signing_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_disable_legacy_signing_compressed_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_disable_legacy_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_no_codesign_simulator_bundles_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.codesign_simulator_bundles: "false",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_no_codesign_simulator_bundles_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.codesign_simulator_bundles: "false",
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_macos_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_device_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_device_signing_certificate_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "Apple Development",
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_device_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_device_signing_certificate_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "Apple Development",
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_asan_default_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:features": ["asan"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_asan_no_zip_writer_on_mac_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.use_zip_writer_on_mac: False,
        "//command_line_option:features": ["asan"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_asan_xplat_clangrttool_default_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_clangrttool_on_mac: False,
        "//command_line_option:features": ["asan"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_imported_framework_processor_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_imported_framework_processor_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_imported_framework_processor_no_zip_writer_on_mac_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: True,
        build_settings_labels.use_zip_writer_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_xplat_imported_framework_processor_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_imported_framework_processor_device_disable_legacy_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_imported_framework_processor_device_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_imported_framework_processor_macos_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_dossier_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_dossier_codesigningtool_on_mac: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_dossier_codesigning_no_zip_writer_on_mac_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_dossier_codesigningtool_on_mac: True,
        build_settings_labels.use_zip_writer_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_dossier_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_dossier_codesigningtool_on_mac: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_dossier_codesigning_device_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_dossier_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:ios_multi_cpus": "arm64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

def _swift_const_values_validation_analysis_test_impl(ctx):
    """Verifies validation actions and `_validation` outputs on a target or aspect."""
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    target_actions = target_under_test.actions

    if ctx.attr.target_mnemonic:
        matching_actions = [
            a
            for a in target_actions
            if a.mnemonic == ctx.attr.target_mnemonic
        ]
        if not matching_actions:
            unittest.fail(
                env,
                "Could not find any action with mnemonic '{}'".format(ctx.attr.target_mnemonic),
            )
        else:
            action_argvs = [
                " " + " ".join(a.argv) + " "
                for a in matching_actions
                if a.argv != None
            ]
            if not action_argvs and (ctx.attr.expected_argv or ctx.attr.not_expected_argv):
                unittest.fail(
                    env,
                    "Actions with mnemonic '{}' had no inspectable argv".format(
                        ctx.attr.target_mnemonic,
                    ),
                )
            for expected_argv in ctx.attr.expected_argv:
                if not any([" " + expected_argv + " " in argv for argv in action_argvs]):
                    unittest.fail(
                        env,
                        "Expected '{}' in '{}' argv, got: {}".format(
                            expected_argv,
                            ctx.attr.target_mnemonic,
                            action_argvs,
                        ),
                    )
            for not_expected_argv in ctx.attr.not_expected_argv:
                if any([" " + not_expected_argv + " " in argv for argv in action_argvs]):
                    unittest.fail(
                        env,
                        "Did not expect '{}' in '{}' argv, got: {}".format(
                            not_expected_argv,
                            ctx.attr.target_mnemonic,
                            action_argvs,
                        ),
                    )

    for action in target_actions:
        if action.mnemonic in ctx.attr.not_expected_mnemonic:
            unittest.fail(
                env,
                "Unexpected '{}' action found on target {}".format(
                    action.mnemonic,
                    target_under_test.label,
                ),
            )

    validation_basenames = []
    if OutputGroupInfo in target_under_test:
        validation_files = getattr(target_under_test[OutputGroupInfo], "_validation", None)
        if validation_files:
            validation_basenames = [f.basename for f in validation_files.to_list()]

    for expected_name in ctx.attr.expected_validation_outputs:
        if expected_name not in validation_basenames:
            unittest.fail(
                env,
                "Expected '{}' in _validation outputs, got: {}".format(
                    expected_name,
                    validation_basenames,
                ),
            )

    for not_expected_name in ctx.attr.not_expected_validation_outputs:
        if not_expected_name in validation_basenames:
            unittest.fail(
                env,
                "Did not expect '{}' in _validation outputs, got: {}".format(
                    not_expected_name,
                    validation_basenames,
                ),
            )

    return analysistest.end(env)

_SWIFT_CONST_VALUES_VALIDATION_TEST_ATTRS = {
    "expected_argv": attr.string_list(),
    "expected_validation_outputs": attr.string_list(),
    "not_expected_argv": attr.string_list(),
    "not_expected_mnemonic": attr.string_list(),
    "not_expected_validation_outputs": attr.string_list(),
    "target_mnemonic": attr.string(),
}

_swift_const_values_aspect_validation_test = analysistest.make(
    _swift_const_values_validation_analysis_test_impl,
    attrs = _SWIFT_CONST_VALUES_VALIDATION_TEST_ATTRS,
    config_settings = {
        "//command_line_option:ios_minimum_os": common.min_os_ios.extension_point_support,
        "//command_line_option:platforms": "//buildenv/platforms/apple/simulator:ios_arm64",
    },
    extra_target_under_test_aspects = [swift_const_values_aspect],
)

def ios_application_test_suite(name):
    """Test suite for ios_application.

    Args:
      name: the base name to be used in things created by this macro
    """

    analysis_failure_message_with_mismatched_universal_architechtures_test(
        name = "{}_fails_when_building_device_and_sim_architectures_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_error = """
ERROR: Attempted to build a universal binary with the following platforms, but their environments \
(device or simulator) are not consistent:

ios_arm64, ios_x86_64

First mismatched environment was simulator from ios_x86_64.

Expected all environments to be device.

All requested architectures must be either device or simulator architectures.""",
        tags = [name],
    )

    analysis_target_outputs_test(
        name = "{}_ipa_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        expected_outputs = ["app.ipa"],
        tags = [name],
    )
    analysis_target_tree_artifacts_outputs_test(
        name = "{}_tree_artifact_outputs_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_outputs = ["app_minimal.app"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_tree_artifact_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app_minimal",
        ],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_test(
        name = "{}_registers_action_for_tree_artifact_bundling_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        not_expected_mnemonic = ["BundleApp"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_ext_and_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_ext_and_fmwk_provisioned_codesign_asan_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": ["sim_arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        sanitizer = "asan",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that a bundle ad-hoc signed on Linux via adhoc_sign (ProcessAndSign on xplat) passes
    # `codesign --verify` on macOS.
    # TODO: b/565907020 - Add an end-to-end verification test for tree-artifact (BundleTreeApp)
    # outputs in a follow-up CL once `apple_verification_test` dereferences Bazel runfiles
    # symlinks when staging tree-artifact bundles for `codesign --verify`.
    apple_verification_test(
        name = "{}_xplat_codesigning_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that a bundle pinned to macOS by ipa_post_processor and ad-hoc signed via
    # adhoc_sign (ProcessAndSign on Darwin when force_codesigningtool_on_mac is False) passes
    # `codesign --verify`.
    apple_verification_test(
        name = "{}_xplat_codesigning_with_post_processor_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that an imported dynamic framework left unsigned by ImportedDynamicFrameworkProcessor
    # is signed by the bundle's own adhoc_sign pass on xplat and passes `codesign --verify` on
    # macOS.
    apple_verification_test(
        name = "{}_imported_xcframework_xplat_codesigning_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that ImportedDynamicFrameworkProcessor running on xplat produces valid frameworks
    # (both archive and tree-artifact outputs, plus universal Mach-O slicing) that pass signing and
    # verification on macOS.
    apple_verification_test(
        name = "{}_imported_xcframework_xplat_processor_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_imported_xcframework_tree_artifacts_xplat_processor_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "False",
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    binary_contents_test(
        name = "{}_imported_xcframework_universal_xplat_processor_binary_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "False",
        },
        cpus = {
            "ios_multi_cpus": [
                "sim_arm64",
                "x86_64",
            ],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_contains_file_info = [
            "Mach-O universal binary with 2 architectures:",
            "x86_64:Mach-O 64-bit dynamically linked shared library x86_64",
            "arm64:Mach-O 64-bit dynamically linked shared library arm64",
        ],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_tree_artifact_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verify that Swift dylibs are no longer packaged with the application for iOS 15+, when the
    # application uses Swift.
    archive_contents_test(
        name = "{}_device_swift_dylibs_not_present".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_requiring_support_libs",
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$ARCHIVE_ROOT/SwiftSupport/iphoneos/libswiftCore.dylib",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_simulator_swift_dylibs_not_present".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_requiring_support_libs",
        not_contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        tags = [name],
    )

    # Verify that the SwiftCompatibilitySpan.dylib is packaged with the application to support older
    # versions of iOS than 26, when Span features are used by the binary.
    archive_contents_test(
        name = "{}_device_swift_span_compatibility_dylib_present_on_older_os".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_pre_26",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCompatibilitySpan.dylib",
            "$ARCHIVE_ROOT/SwiftSupport/iphoneos/libswiftCompatibilitySpan.dylib",
        ],
        tags = [
            name,
        ],
    )
    archive_contents_test(
        name = "{}_simulator_swift_span_compatibility_dylib_present_on_older_os".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_pre_26",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCompatibilitySpan.dylib",
        ],
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_device_swift_span_compatibility_dylib_not_present_on_newer_os".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_post_26",
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCompatibilitySpan.dylib",
            "$ARCHIVE_ROOT/SwiftSupport/iphoneos/libswiftCompatibilitySpan.dylib",
        ],
        tags = [
            name,
        ],
    )
    archive_contents_test(
        name = "{}_simulator_swift_span_compatibility_dylib_not_present_on_newer_os".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_post_26",
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCompatibilitySpan.dylib",
        ],
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_swift_embedded_span_compatibility_dylib_not_thinned_for_device".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_pre_26",
        cpus = {
            "ios_multi_cpus": ["arm64"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/Frameworks/libswiftCompatibilitySpan.dylib",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [
            name,
        ],
    )
    archive_contents_test(
        name = "{}_swift_support_span_compatibility_dylib_not_thinned_for_device".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_using_span_pre_26",
        cpus = {
            "ios_multi_cpus": ["arm64"],
            "watchos_cpus": [],
        },
        binary_test_file = "$ARCHIVE_ROOT/SwiftSupport/iphoneos/libswiftCompatibilitySpan.dylib",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [
            name,
        ],
    )

    # Verifies pre-signed imported frameworks are not re-signed by ProcessAndSign.
    apple_verification_test(
        name = "{}_imported_fmwk_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verify ios_application with imported dynamic framework bundles files for Objective-C/Swift
    archive_contents_test(
        name = "{}_zip_output_with_imported_dynamic_fmwk_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Another.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/SharedClass.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Modules/module.modulemap",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_zip_output_swift_with_imported_dynamic_fmwk_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_dynamic_fmwk",
        contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Another.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/SharedClass.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Modules/module.modulemap",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundle_output_with_imported_dynamic_fmwk_bundles_files".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Another.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/SharedClass.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Modules/module.modulemap",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundle_output_swift_with_imported_dynamic_fmwk_bundles_files".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_dynamic_fmwk",
        contains = [
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Another.plist",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/iOSDynamicFramework",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/SharedClass.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
            "$BUNDLE_ROOT/Frameworks/iOSDynamicFramework.framework/Modules/module.modulemap",
        ],
        tags = [name],
    )

    # Verify ios_application with imported static framework contains symbols for Objective-C/Swift,
    # and resource bundles; but does not bundle the static library.
    archive_contents_test(
        name = "{}_with_imported_static_fmwk_contains_symbols_and_bundles_resources".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_static_fmwk",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/SharedStaticFrameworkResources.bundle/sample.plist"],
        not_contains = ["$BUNDLE_ROOT/Frameworks/iOSStaticFramework.framework"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_with_imported_swift_static_fmwk_contains_symbols_and_not_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_static_fmwk",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC23iOSSwiftStaticFramework11SharedClass",
        ],
        not_contains = ["$BUNDLE_ROOT/Frameworks/iOSSwiftStaticFramework.framework"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_with_imported_swift_static_fmwk_and_no_swift_module_interface_file_contains_symbols_and_not_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_static_fmwk_without_module_interface_files",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC46iOSSwiftStaticFrameworkWithoutModuleInterfaces11SharedClass",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$BUNDLE_ROOT/Frameworks/iOSSwiftStaticFramework.framework",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_with_imported_static_fmwk_contains_symbols_and_not_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_static_fmwk",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$BUNDLE_ROOT/Frameworks/iOSStaticFramework.framework",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_with_imported_swift_static_fmwk_contains_symbols_and_not_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_swift_static_fmwk",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_OBJC_CLASS_$__TtC23iOSSwiftStaticFramework11SharedClass"],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",
            "$BUNDLE_ROOT/Frameworks/iOSSwiftStaticFramework.framework",
        ],
        tags = [name],
    )

    # Verifies pre-signed frameworks (including imported frameworks) are not re-signed.
    apple_verification_test(
        name = "{}_fmwk_with_imported_fmwk_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk_importing_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_in_fmwk_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_in_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk_with_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_two_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_two_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_dbg_resources_simulator_test".format(name),
        build_type = "simulator",
        compilation_mode = "dbg",
        is_binary_plist = ["$BUNDLE_ROOT/resource_bundle.bundle/Info.plist"],
        is_not_binary_plist = ["$BUNDLE_ROOT/Another.plist"],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_resources_simulator_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
            "$BUNDLE_ROOT/Another.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_dbg_resources_device_test".format(name),
        build_type = "device",
        compilation_mode = "dbg",
        is_binary_plist = ["$BUNDLE_ROOT/resource_bundle.bundle/Info.plist"],
        is_not_binary_plist = ["$BUNDLE_ROOT/Another.plist"],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_resources_device_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
            "$BUNDLE_ROOT/Another.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_strings_simulator_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        contains = [
            "$RESOURCE_ROOT/localization.bundle/en.lproj/files.stringsdict",
            "$RESOURCE_ROOT/localization.bundle/en.lproj/greetings.strings",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        output_group_name = "dsyms",
        expected_outputs = [
            "app.app.dSYM",
        ],
        tags = [name],
    )

    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        expected_direct_dsyms = [
            "app.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app.app.dSYM",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_transitive_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_fmwk_provisioned",
        output_group_name = "dsyms",
        expected_outputs = [
            "app_with_ext_and_fmwk_provisioned.app.dSYM",
            "ext_with_fmwk_provisioned.appex.dSYM",
            "fmwk_with_provisioning.framework.dSYM",
        ],
        tags = [name],
    )

    apple_dsym_bundle_info_test(
        name = "{}_transitive_dsyms_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_fmwk_provisioned",
        expected_direct_dsyms = [
            "app_with_ext_and_fmwk_provisioned.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "fmwk_with_provisioning.framework.dSYM",
            "ext_with_fmwk_provisioned.appex.dSYM",
            "app_with_ext_and_fmwk_provisioned.app.dSYM",
        ],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "app",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "app",
            "CFBundlePackageType": "APPL",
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

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "app_multiple_infoplists",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_merge_info_plist_icons_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_overlapping_icons",
        expected_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName": "AppIcon",
            "CFBundleIcons:CFBundleAlternateIcons:Premium:CFBundleIconFiles:0": "Icon-Premium",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_apple_resource_locales_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_it",
        build_type = "device",
        expected_values = {
            "CFBundleLocalizations": """\"Array {
    it
}\"""",
        },
        tags = [name],
    )

    # Tests that the linkmap outputs are produced when `--objc_generate_linkmap`
    # is present.
    linkmap_test(
        name = "{}_linkmap_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )
    analysis_output_group_info_files_test(
        name = "{}_linkmaps_output_group_info_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        output_group_name = "linkmaps",
        expected_outputs = [
            "app_x86_64.linkmap",
            "app_arm64.linkmap",
        ],
        tags = [name],
    )

    # Tests that the provisioning profile is present when built for device.
    archive_contents_test(
        name = "{}_contains_provisioning_profile_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        contains = [
            "$BUNDLE_ROOT/embedded.mobileprovision",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_asan_dylib_simulator_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.asan_iossim_dynamic.dylib",
        ],
        cpus = {
            "ios_multi_cpus": ["sim_arm64"],
        },
        sanitizer = "asan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_asan_dylib_device_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.asan_ios_dynamic.dylib",
        ],
        sanitizer = "asan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_tsan_dylib_simulator_test".format(name),
        build_type = "simulator",  # There is no thread sanitizer for the device, so only test sim.
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.tsan_iossim_dynamic.dylib",
        ],
        sanitizer = "tsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_ubsan_dylib_simulator_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.ubsan_iossim_dynamic.dylib",
        ],
        sanitizer = "ubsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_ubsan_dylib_device_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.ubsan_ios_dynamic.dylib",
        ],
        sanitizer = "ubsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_swift_contains_asan_dylib_simulator_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.asan_iossim_dynamic.dylib",
        ],
        cpus = {
            "ios_multi_cpus": ["sim_arm64"],
        },
        sanitizer = "asan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_swift_contains_asan_dylib_device_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.asan_ios_dynamic.dylib",
        ],
        sanitizer = "asan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_swift_contains_tsan_dylib_simulator_test".format(name),
        build_type = "simulator",  # There is no thread sanitizer for the device, so only test sim.
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.tsan_iossim_dynamic.dylib",
        ],
        sanitizer = "tsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_swift_contains_ubsan_dylib_simulator_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.ubsan_iossim_dynamic.dylib",
        ],
        sanitizer = "ubsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_minimal",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_swift_contains_ubsan_dylib_device_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Frameworks/libclang_rt.ubsan_ios_dynamic.dylib",
        ],
        sanitizer = "ubsan",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_minimal",
        tags = [name],
    )

    directory_test(
        name = "{}_dsym_directory_test".format(name),
        apple_generate_dsym = True,
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        expected_directories = {
            "app.app.dSYM": [
                "Contents/Resources/DWARF/app_bin",
                "Contents/Info.plist",
            ],
        },
        tags = [name],
    )

    output_group_zip_contents_test(
        name = "{}_has_combined_zip_output_group".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        output_group_name = "combined_dossier_zip",
        output_group_file_shortpath = "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/app_dossier_with_bundle.zip",
        contains = [
            "bundle/Payload/app.app/Info.plist",
            "bundle/Payload/app.app/app",
            "dossier/manifest.json",
        ],
        tags = [name],
    )

    # Test app with App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test app with repeated references to the same App Intent generates and bundles a single
    # Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_repeated_references_to_the_same_app_intent_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_repeated_references_to_the_same_app_intent",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test app with transitive App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_transitive_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test that an app with transitive and direct App Intents that aren't distinguished by the
    # shared_library_app_intents_hint fails to build.
    analysis_failure_message_test(
        name = "{}_too_many_app_intents_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_and_direct_app_intents",
        expected_error = """
Error: Expected only one swift_library defining App Intents exclusive to the given top level Apple target at //test/starlark_tests/targets_under_test/ios:app_with_transitive_and_direct_app_intents, but found 2 targets defining App Intents instead.

App Intents bundles were defined by the following targets:
- //test/starlark_tests/resources:hinted_app_intent
- //test/starlark_tests/resources:widget_configuration_intent
""",
        tags = [name],
    )

    # Test that an app with multi-module app intents sharing modules with a framework generates a
    # Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_multi_module_framework_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multi_module_framework_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test that an app with multi-module app intents, one of which defines a Widget Configuration
    # Intent with a computed property, generates and bundles Metadata.appintents bundle with a
    # reference to the Widget Configuration intent's module name.
    archive_contents_test(
        name = "{}_with_multi_module_framework_app_intents_with_widget_configuration_intent_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.packagedata",
        ],
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
        text_test_values = [
            ".*FavoriteSoup.*",
        ],
        tags = [name],
    )

    # Test that an app with no exclusive hinted App Intents fails to build.
    analysis_failure_message_test(
        name = "{}_no_exclusive_app_intents_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_no_exclusive_framework_app_intents",
        expected_error = """
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple target at //test/starlark_tests/targets_under_test/ios:app_with_no_exclusive_framework_app_intents, but only found 1 targets defining App Intents owned by frameworks.

App Intents bundles were defined by the following framework-referenced targets:
- //test/starlark_tests/resources:framework_defined_app_intent
""",
        tags = [name],
    )

    # Test app with a Widget Configuration Intent with a computed property generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_widget_configuration_intent_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_widget_configuration_intent",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test app with App Intents generates and bundles Metadata.appintents bundle for universal binaries.
    archive_contents_test(
        name = "{}_universal_build_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": ["x86_64", "sim_arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    # Test Metadata.appintents bundle contents for simulator and device.
    archive_contents_test(
        name = "{}_metadata_appintents_bundle_contents_for_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
        text_test_values = [
            ".*HelloWorldIntent.*",
            ".*ArmIntent.*",
            ".*iOSIntent.*",
        ],
        text_file_not_contains = [
            ".*IntelIntent.*",
            ".*macOSIntent.*",
            ".*tvOSIntent.*",
            ".*watchOSIntent.*",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_metadata_appintents_bundle_contents_for_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
        text_test_values = [
            ".*HelloWorldIntent.*",
            ".*ArmIntent.*",
            ".*iOSIntent.*",
        ],
        text_file_not_contains = [
            ".*IntelIntent.*",
            ".*macOSIntent.*",
            ".*tvOSIntent.*",
            ".*watchOSIntent.*",
        ],
        tags = [name],
    )

    # Test that the App Intents conformance validation action executed during the build of the app.
    validation_output_contents_test(
        name = "{}_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        validation_file_name = "app_with_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_transitive_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_app_intents",
        validation_file_name = "app_with_transitive_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_repeated_references_to_the_same_app_intent_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_repeated_references_to_the_same_app_intent",
        validation_file_name = "app_with_repeated_references_to_the_same_app_intent_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multi_module_framework_app_intents",
        validation_file_name = "app_with_multi_module_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_with_widget_configuration_intent_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
        validation_file_name = "app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_widget_configuration_intent_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_widget_configuration_intent",
        validation_file_name = "app_with_widget_configuration_intent_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_framework_app_intents",
        validation_file_name = "app_with_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_framework_app_intents",
        validation_file_name = "app_with_ext_and_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    # Test that the App Intents aspect-level validation action executed during the build of the app
    # and produced the expected conforming typenames.
    validation_output_contents_test(
        name = "{}_hinted_app_intent_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_transitive_app_intents_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    _swift_const_values_aspect_validation_test(
        name = "{}_app_intents_aspect_validation_passes_module_name_test".format(name),
        target_under_test = "//test/starlark_tests/resources:unhinted_cross_module_app_intent_extension",
        target_mnemonic = "AppIntentsValidation",
        expected_argv = [
            "--module-name CrossModuleAppIntentExtension",
        ],
        tags = [name],
    )
    _swift_const_values_aspect_validation_test(
        name = "{}_hinted_app_intents_aspect_validation_omits_module_name_test".format(name),
        target_under_test = "//test/starlark_tests/resources:StaticLibraryAppIntentsWithWidgetConfigurationDependency",
        target_mnemonic = "AppIntentsValidation",
        not_expected_argv = [
            "--module-name",
        ],
        tags = [name],
    )
    _swift_const_values_aspect_validation_test(
        name = "{}_extension_foundation_aspect_validation_passes_module_name_test".format(name),
        target_under_test = "//test/starlark_tests/resources:widget_configuration_intent",
        target_mnemonic = "ExtensionFoundationValidation",
        expected_argv = [
            "--module-name FavoriteSoup",
        ],
        tags = [name],
    )
    _swift_const_values_aspect_validation_test(
        name = "{}_hinted_extension_foundation_aspect_validation_omits_module_name_test".format(name),
        target_under_test = "//test/starlark_tests/resources:hinted_enhanced_security_extension",
        target_mnemonic = "ExtensionFoundationValidation",
        not_expected_argv = [
            "--module-name",
        ],
        tags = [name],
    )
    analysis_target_actions_test(
        name = "{}_app_intents_conformances_validation_passes_module_names_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
        target_mnemonic = "AppIntentsConformanceValidation",
        expected_argv = [
            "--static-module-name FavoriteSoup",
            "--static-module-name StaticLibraryAppIntentsWithWidgetConfigurationDependency",
            "--main-module-name StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_cross_module_app_intent_extension_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_cross_module_app_intent_extension",
        validation_file_name = "unhinted_cross_module_app_intent_extension_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_cross_module_app_intent_extension_defining_module_validation_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_cross_module_app_intent_extension",
        validation_file_name = "widget_configuration_intent_app_intents_validation.txt",
        expected_contents = [
            "FavoriteSoup",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_with_widget_configuration_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_widget_configuration_intent",
        validation_file_name = "widget_configuration_intent_app_intents_validation.txt",
        expected_contents = [
            "FavoriteSoup",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_transitive_widget_configuration_intent_dependency_in_app_intents_package_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
        validation_file_name = "StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency_app_intents_validation.txt",
        expected_contents = [
            "StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_app_intent_dependent_main_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_defined_app_intent_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_app_intent_dependent_main_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_framework_app_intent_dependent_main_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )

    targets_under_test_ios = (
        "//test/starlark_tests/targets_under_test/ios:"
    )

    # Test that runtime framework wrapper (without AppleEmbeddedFrameworkBundleInfo)
    # is bundled correctly into the app when dSYMs are enabled, and does not leak
    # .dSYM or .linkmap files into the framework bundling path (b/184668988).
    archive_contents_test(
        name = "{}_bundles_runtime_framework_from_wrapper_with_dsyms".format(name),
        build_type = "device",
        apple_generate_dsym = True,
        compilation_mode = "opt",
        target_under_test = (
            targets_under_test_ios + "app_with_wrapped_runtime_fmwk_using_data"
        ),
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework.dSYM",
            "$BUNDLE_ROOT/Frameworks/fmwk_arm64.linkmap",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = (
            "{}_bundles_runtime_framework_from_wrapper_with_dsyms_and_tree_artifacts".format(
                name,
            )
        ),
        build_type = "device",
        apple_generate_dsym = True,
        compilation_mode = "opt",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = (
            targets_under_test_ios + "app_with_wrapped_runtime_fmwk_using_data"
        ),
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework.dSYM",
            "$BUNDLE_ROOT/Frameworks/fmwk_arm64.linkmap",
        ],
        tags = [name],
    )

    # Test dSYM binaries and linkmaps from runtime framework wrapper are propagated
    # correctly at the top-level ios_application rule through dsyms and linkmaps
    # output groups.
    analysis_output_group_info_files_test(
        name = (
            "{}_with_wrapped_runtime_framework_transitive_dsyms_output_group_test".format(
                name,
            )
        ),
        target_under_test = (
            targets_under_test_ios + "app_with_wrapped_runtime_fmwk_using_data"
        ),
        output_group_name = "dsyms",
        expected_outputs = [
            "app_with_wrapped_runtime_fmwk_using_data.app.dSYM",
            "fmwk.framework.dSYM",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = (
            "{}_with_wrapped_runtime_framework_transitive_linkmaps_output_group_test".format(
                name,
            )
        ),
        target_under_test = (
            targets_under_test_ios + "app_with_wrapped_runtime_fmwk_using_data"
        ),
        output_group_name = "linkmaps",
        expected_outputs = [
            "app_with_wrapped_runtime_fmwk_using_data_arm64.linkmap",
            "app_with_wrapped_runtime_fmwk_using_data_x86_64.linkmap",
            "fmwk_arm64.linkmap",
            "fmwk_x86_64.linkmap",
        ],
        tags = [name],
    )

    # Test transitive runtime framework dSYM bundles are propagated by AppleDsymBundleInfo.
    apple_dsym_bundle_info_test(
        name = (
            "{}_with_wrapped_runtime_framework_dsym_bundle_info_test".format(
                name,
            )
        ),
        target_under_test = (
            targets_under_test_ios + "app_with_wrapped_runtime_fmwk_using_data"
        ),
        expected_direct_dsyms = [
            "app_with_wrapped_runtime_fmwk_using_data.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app_with_wrapped_runtime_fmwk_using_data.app.dSYM",
            "fmwk.framework.dSYM",
        ],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_no_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_no_bundle_id",
        expected_error = """
Error: There are no attributes set on this target that can be used to determine a bundle ID.

Need a `bundle_id` or a reference to an `apple_base_bundle_id` target coming from the rule or (when
applicable) exactly one of the `apple_capability_set` targets found within `shared_capabilities`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_empty_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_empty_bundle_id",
        expected_error = """
Error: There are no attributes set on this target that can be used to determine a bundle ID.

Need a `bundle_id` or a reference to an `apple_base_bundle_id` target coming from the rule or (when
applicable) exactly one of the `apple_capability_set` targets found within `shared_capabilities`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_just_dot_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_just_dot_bundle_id",
        expected_error = "Empty segment in bundle_id: \".\"",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_leading_dot_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_leading_dot_bundle_id",
        expected_error = "Empty segment in bundle_id: \".my.bundle.id\"",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_trailing_dot_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_trailing_dot_bundle_id",
        expected_error = "Empty segment in bundle_id: \"my.bundle.id.\"",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_double_dot_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_double_dot_bundle_id",
        expected_error = "Empty segment in bundle_id: \"my..bundle.id\"",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_invalid_character_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_invalid_character_bundle_id",
        expected_error = "Invalid character(s) in bundle_id: \"my#bundle\"",
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_capability_set_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_custom_bundle_id_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_custom_bundle_id_suffix_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example.bundle-id-suffix",
        },
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_ambiguous_shared_capabilities_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ambiguous_shared_capabilities_bundle_id",
        expected_error = """
Error: Found a `bundle_id` on the rule along with `shared_capabilities` defining a `base_bundle_id`.

This is ambiguous. Please remove the `bundle_id` from your rule definition, or reference
`shared_capabilities` without a `base_bundle_id`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_absent_shared_capabilities_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_absent_shared_capabilities_bundle_id",
        expected_error = """
Error: Expected to find a base_bundle_id from exactly one of the assigned shared_capabilities.
Found none.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_conflicting_shared_capabilities_bundle_id_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_conflicting_shared_capabilities_bundle_id",
        expected_error = """
Error: Received conflicting base bundle IDs from more than one assigned Apple shared capability.

Found "com.bazel.app.example" which does not match previously defined "com.altbazel.app.example".
""",
        tags = [name],
    )

    apple_codesigning_dossier_info_provider_test(
        name = "{}_codesigning_dossier_info_provider_test".format(name),
        expected_dossier = "app_dossier.zip",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Test that an app with a framework-defined App Intents bundle is properly referenced by the app
    # bundle's Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_metadata_app_intents_packagedata_bundle_contents_has_framework_defined_intents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_framework_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.packagedata",
        text_test_values = [
            ".*FrameworkDefinedHelloWorldIntents.*",
        ],
        tags = [
            name,
        ],
    )

    # Test that an app with a framework-defined App Intents bundle is properly referenced by the app
    # bundle's Metadata.appintents bundle even when there is an extension that also references the
    # same framework-defined App Intents bundle.
    archive_contents_test(
        name = "{}_metadata_app_intents_packagedata_bundle_contents_has_extension_and_framework_defined_intents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_framework_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.packagedata",
        text_test_values = [
            ".*FrameworkDefinedHelloWorldIntents.*",
        ],
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_with_spaces_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app minimal has several spaces",
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app minimal has several spaces",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_tree_artifact_with_spaces_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app minimal has several spaces",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app minimal has several spaces",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_bundle_name_with_spaces_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal_bundle_name_with_spaces",
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app minimal bundle name has several spaces",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_tree_artifact_bundle_name_with_spaces_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal_bundle_name_with_spaces",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app minimal bundle name has several spaces",
        ],
        tags = [name],
    )

    # Tests that get-task-allow is not added to the entitlements if no provisioning profile is
    # assigned.
    apple_verification_test(
        name = "{}_no_get_task_allow_entitlements_by_default_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal_no_provisioning_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["get-task-allow"],
        },
        tags = [
            name,
        ],
    )

    # Tests that get-task-allow is added to the entitlements if a provisioning profile is assigned
    # that declares get-task-allow.
    apple_verification_test(
        name = "{}_get_task_allow_entitlements_by_default_with_provisioning_profile_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["get-task-allow"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_get_task_allow_entitlements_by_default_with_provisioning_profile_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["get-task-allow"],
        },
        tags = [
            name,
        ],
    )

    # Tests that get-task-allow is not added to the entitlements if the provisioning profile does
    # not declare get-task-allow.
    apple_verification_test(
        name = "{}_no_get_task_allow_from_provisioning_profile_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_no_get_task_allow_provisioning_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["get-task-allow"],
            "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_no_get_task_allow_from_provisioning_profile_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_no_get_task_allow_provisioning_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["get-task-allow"],
            "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
        },
        tags = [
            name,
        ],
    )

    # Tests that get-task-allow is added from the provisioning profile even when custom
    # entitlements are provided.
    apple_verification_test(
        name = "{}_get_task_allow_from_provisioning_profile_with_custom_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_keychain_access_groups_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["get-task-allow"],
            "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_get_task_allow_from_provisioning_profile_with_custom_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_keychain_access_groups_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["get-task-allow"],
            "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
        },
        tags = [
            name,
        ],
    )

    # Tests that the add_debugger_entitlement build setting forces or omits get-task-allow.
    for setting_value, should_be_present in [
        ("false", False),
        ("true", True),
    ]:
        for build_type in ["device", "simulator"]:
            apple_verification_test(
                name = "{}_debugger_entitlements_forced_{}_{}_test".format(
                    name,
                    setting_value,
                    build_type,
                ),
                build_type = build_type,
                build_settings = {
                    build_settings_labels.add_debugger_entitlement: setting_value,
                },
                target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_no_get_task_allow_provisioning_profile",
                verifier_script = "verifier_scripts/entitlements_verifier.sh",
                env = {
                    "ENTITLEMENTS_KEY": ["get-task-allow"],
                    "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
                } if should_be_present else {
                    "ABSENT_ENTITLEMENT_KEYS": ["get-task-allow"],
                    "ENTITLEMENT_VALUES": ["keychain-access-groups:0=FOOBARBAZ1.com.google.example"],
                },
                tags = [
                    name,
                ],
            )

    apple_verification_test(
        name = "{}_debugger_entitlements_forced_without_provisioning_profile_simulator_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.add_debugger_entitlement: "true",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal_no_provisioning_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["get-task-allow"],
        },
        tags = [
            name,
        ],
    )

    # Tests that custom pass-type-identifiers entitlements are verified against a narrowly scoped
    # provisioning profile and do not include unrelated entitlement keys.
    apple_verification_test(
        name = "{}_pass_type_identifiers_custom_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_pass_type_identifiers_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["keychain-access-groups"],
            "ENTITLEMENT_VALUES": [
                "com.apple.developer.pass-type-identifiers:0=FOOBARBAZ1.com.google.example",
            ],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_pass_type_identifiers_custom_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_pass_type_identifiers_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["keychain-access-groups"],
            "ENTITLEMENT_VALUES": [
                "com.apple.developer.pass-type-identifiers:0=FOOBARBAZ1.com.google.example",
            ],
        },
        tags = [
            name,
        ],
    )

    # Tests that a target name with hyphens is properly sanitized when embedding entitlements in a
    # simulator binary.
    apple_verification_test(
        name = "{}_target_name_with_hyphen_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [
            name,
        ],
    )

    # Tests that the required Xcode 26 entitlements are added when enhanced security features are
    # assigned to a target.
    apple_verification_test(
        name = "{}_enhanced_security_features_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_enhanced_security_features_xcode_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
        },
        tags = [
            name,
        ],
    )

    # Tests that the rules report a user-actionable error when enhanced security features are
    # requested without the required Xcode 26 opt-in feature assigned to a target.
    analysis_failure_message_test(
        name = "{}_enhanced_security_features_missing_xcode_opt_in_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_without_required_opt_in",
        expected_error = """
Apple enhanced security features were requested, but the build is missing the required feature \
"apple.enable_enhanced_security" that is needed to enable required entitlements in Xcode 26.0 or later.
""",
        tags = [
            name,
        ],
    )

    # Tests that trivial_auto_var_init does not trigger a requirement for apple.enable_enhanced_security,
    # and can be used in secure_features without causing errors.
    archive_contents_test(
        name = "{}_trivial_auto_var_init_without_xcode_opt_in_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_trivial_auto_var_init_app",
        contains = [
            "$BUNDLE_ROOT/simple_trivial_auto_var_init_app",
        ],
        tags = [
            name,
        ],
    )

    apple_verification_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_no_entitlements_no_profile",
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
        tags = [
            name,
        ],
    )

    analysis_target_actions_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_no_entitlements_no_profile",
        target_mnemonic = "ProcessEntitlementsFiles",
        tags = [
            name,
        ],
    )

    analysis_target_actions_test(
        name = "{}_trivial_auto_var_init_without_entitlements_or_profile_skips_entitlements_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_trivial_auto_var_init_app_no_entitlements_no_profile",
        target_mnemonic = "BundleApp",
        not_expected_mnemonic = [
            "ProcessDEREntitlements",
            "ProcessEntitlementsFiles",
        ],
        tags = [
            name,
        ],
    )

    analysis_failure_message_with_arm64e_target_test(
        name = "{}_arm64e_without_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_minimal` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    analysis_failure_message_with_arm64_and_arm64e_target_test(
        name = "{}_arm64_and_arm64e_without_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_minimal` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    apple_verification_test(
        name = "{}_pointer_authentication_entitlements_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_pointer_authentication_xcode_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
        },
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64_device_archs_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    analysis_failure_message_with_arm64_and_arm64e_target_test(
        name = "{}_no_pointer_authentication_extension_with_pointer_authentication_arm64e_app_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_fmwk_and_standard_extension",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:ext` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_extension_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/PlugIns/simple_pointer_authentication_extension.appex/simple_pointer_authentication_extension",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    apple_verification_test(
        name = "{}_pointer_authentication_entitlements_extension_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/PlugIns/simple_pointer_authentication_extension.appex/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_xcode_entitlements_extension_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/PlugIns/simple_pointer_authentication_extension.appex/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
        },
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64_device_archs_extension_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/PlugIns/simple_pointer_authentication_extension.appex/simple_pointer_authentication_extension",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_framework_in_app_and_extension_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk_min_os_baseline.framework/fmwk_min_os_baseline",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64_framework_in_app_and_extension_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_and_extension_with_fmwk",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk_min_os_baseline.framework/fmwk_min_os_baseline",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_secure_features_disabled_at_rule_level_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_rule_level_disabled_features",
        expected_error = "Attempted to enable the secure feature `trivial_auto_var_init` for the target at `//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_rule_level_disabled_features`",
        tags = [name],
    )

    analysis_failure_message_with_arm64_and_arm64e_target_test(
        name = "{}_no_pointer_authentication_app_clip_with_pointer_authentication_arm64e_app_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_app_clip",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_clip` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_app_clip_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_app_clip_with_pointer_authentication",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BUNDLE_ROOT/AppClips/app_clip_with_pointer_authentication.app/app_clip_with_pointer_authentication",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    apple_verification_test(
        name = "{}_pointer_authentication_entitlements_app_clip_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_app_clip_with_pointer_authentication",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/AppClips/app_clip_with_pointer_authentication.app/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_xcode_entitlements_app_clip_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_app_clip_with_pointer_authentication",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/AppClips/app_clip_with_pointer_authentication.app/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
        },
        tags = [
            name,
        ],
    )

    analysis_failure_message_with_arm64_and_arm64e_ios_and_watchos_target_test(
        name = "{}_no_pointer_authentication_watch_app_with_pointer_authentication_arm64e_app_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_watchos_app",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/watchos:generic_ext` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pointer_authentication_arm64e_device_archs_watch_app_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_pointer_authentication_watchos_app",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": ["arm64", "arm64e"],
        },
        binary_test_file = "$BUNDLE_ROOT/Watch/simple_pointer_authentication_app.app/simple_pointer_authentication_app",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOS"],
        tags = [name],
    )
    apple_verification_test(
        name = "{}_pointer_authentication_entitlements_watch_app_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_pointer_authentication_watchos_app",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": ["arm64", "arm64e"],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/Watch/simple_pointer_authentication_app.app/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_xcode_entitlements_watch_app_with_pointer_authentication_arm64e_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_pointer_authentication_watchos_app",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": ["arm64", "arm64e"],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "BUNDLE_TEST_ROOT": ["$BUNDLE_ROOT/Watch/simple_pointer_authentication_app.app/"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
        },
        tags = [
            name,
        ],
    )

    # Tests that a target with secure_features = ["apple.enable_enhanced_security"] builds both
    # arm64 and arm64e slices (running AppleLipo) under --ios_multi_cpus=arm64,arm64e both with the
    # default host platform (without --platforms=ios_arm64e) and with --platforms=ios_arm64e.
    analysis_target_actions_multi_cpus_default_platform_test(
        name = "{}_enhanced_security_multi_cpus_default_platform_lipo_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        target_mnemonic = "AppleLipo",
        tags = [name],
    )
    analysis_target_actions_multi_cpus_ios_arm64e_platform_test(
        name = "{}_enhanced_security_multi_cpus_ios_arm64e_platform_lipo_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        target_mnemonic = "AppleLipo",
        tags = [name],
    )

    # Tests that a target using secure_features = select(...) keyed on a config-stable user build
    # flag builds both arm64 and arm64e slices when enabled, and fails analysis when disabled.
    analysis_target_actions_multi_cpus_default_platform_test(
        name = "{}_enhanced_security_flag_select_on_lipo_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_flag_select",
        target_mnemonic = "AppleLipo",
        tags = [name],
    )
    analysis_target_actions_multi_cpus_ios_arm64e_platform_test(
        name = "{}_enhanced_security_flag_select_on_ios_arm64e_platform_lipo_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_flag_select",
        target_mnemonic = "AppleLipo",
        tags = [name],
    )
    analysis_failure_message_with_arm64_and_arm64e_flag_select_off_test(
        name = "{}_enhanced_security_flag_select_off_arm64e_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_flag_select",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_flag_select` \
for the `arm64e` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_enhanced_security_flag_select_arm64_and_arm64e_device_archs_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_flag_select",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    # Test that an app with a compiled binary resource coming from a resource attribute will fail to
    # build and present a user-actionable error message.
    analysis_failure_message_test(
        name = "{}_with_binary_resources_in_transitive_deps_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_binary_resources_in_transitive_deps",
        expected_error = (
            "Error: {parent_target} has a static or dynamic library coming from a target referenced from the resource-only attribute `data`:\n\n{bad_target}"
        ).format(
            parent_target = "//test/starlark_tests/targets_under_test/ios:objc_lib_with_binary_resources",
            bad_target = "//test/starlark_tests/resources:objc_common_lib",
        ),
        tags = [name],
    )

    archive_contents_test(
        name = "{}_post_processor_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        contains = [
            "$RESOURCE_ROOT/post_processed.txt",
        ],
        text_test_file = "$RESOURCE_ROOT/post_processed.txt",
        text_test_values = [
            "^post-processed$",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_enhanced_security_extension_app_bundle_contents_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Extensions/hinted_enhanced_security_extension_point.appexpt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_multiple_enhanced_security_extensions_app_bundle_contents_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Extensions/hinted_enhanced_security_extension_point.appexpt",
            "$BUNDLE_ROOT/Extensions/second_hinted_enhanced_security_extension_point.appexpt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_enhanced_security_extensions",
        tags = [name],
    )

    # Test that the validation action in _validation was actually executed during
    # the build of the app and produced the expected conformance typename for the extension.
    validation_output_contents_test(
        name = "{}_enhanced_security_extension_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        validation_file_name = "hinted_enhanced_security_extension_extension_foundation_validation.txt",
        expected_contents = [
            "EnhancedSecurityExtension",
        ],
        tags = [name],
    )

    # Test that the extension point binding validation action executed during the build of the app.
    validation_output_contents_test(
        name = "{}_enhanced_security_extension_binding_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        validation_file_name = "com_apple_example_extension-point_extension_point_binding_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    # Test that the extension point definition validation action executed during the build of the app.
    validation_output_contents_test(
        name = "{}_enhanced_security_extension_definition_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        validation_file_name = "com_apple_example_extension-point_extension_point_definition_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_process_and_sign_legacy_signing_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_content = ["/usr/bin/codesign"],
        not_expected_content = ["adhoc_sign", "--mobileprovision"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    # Simulator builds (the default configuration) always use ad-hoc signing ("-"), so
    # ProcessAndSign runs on xplat when force_codesigningtool_on_mac is False and does not stage the
    # provisioning profile as an action input.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_process_and_sign_xplat_codesigning_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        not_expected_inputs = ["_ios.mobileprovision"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_process_and_sign_xplat_codesigning_with_post_processor_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign", "should_process"],
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
        ],
        tags = [name],
    )

    # Device builds of app_minimal use its declared provisioning_profile, which requires macOS
    # signing even when force_codesigningtool_on_mac is False.
    analysis_target_actions_xplat_codesigning_device_test(
        name = "{}_process_and_sign_xplat_codesigning_with_provisioning_profile_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["/usr/bin/codesign", "--mobileprovision"],
        not_expected_content = ["adhoc_sign"],
        expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    # Device builds with an explicit signing_certificate_name pass --identity rather than
    # --mobileprovision, so ProcessAndSign does not stage the provisioning profile as an input.
    analysis_target_actions_xplat_codesigning_device_signing_certificate_test(
        name = "{}_process_and_sign_device_signing_certificate_omits_provisioning_profile_input_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["/usr/bin/codesign", "--identity 'Apple Development'"],
        not_expected_content = ["adhoc_sign", "--mobileprovision"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_disable_legacy_signing_archive_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_features = ["disable_legacy_signing"],
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app_minimal",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_disable_legacy_signing_opt_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_features = ["disable_legacy_signing"],
        contains = [
            "$BINARY",
        ],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_test(
        name = "{}_disable_legacy_signing_skips_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleApp",
        expected_argv = ["--control_schema_version=2"],
        expected_content = ["app_minimal.ipa"],
        not_expected_content = ['"compression_level"', "unprocessed_archive.zip"],
        not_expected_mnemonic = ["ProcessAndSign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_compressed_test(
        name = "{}_disable_legacy_signing_compressed_skips_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleApp",
        expected_argv = ["--control_schema_version=2"],
        expected_content = ["app_minimal.ipa", '"compression_level":6'],
        not_expected_content = ["unprocessed_archive.zip"],
        not_expected_mnemonic = ["ProcessAndSign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_test(
        name = "{}_disable_legacy_signing_with_post_processor_keeps_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        target_mnemonic = "ProcessAndSign",
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_xplat_codesigning_keeps_process_and_sign_on_xplat_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_test(
        name = "{}_disable_legacy_signing_app_clip_skips_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_clip_with_pointer_authentication",
        target_mnemonic = "BundleApp",
        expected_argv = ["--control_schema_version=2"],
        expected_content = [
            "app_clip_with_pointer_authentication.ipa",
            "app_clip_with_pointer_authentication.embedding.zip",
        ],
        not_expected_content = [
            "unprocessed_archive.zip",
            "unprocessed_embedded_archive.zip",
        ],
        not_expected_mnemonic = ["ProcessAndSign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_macos_codesigning_test(
        name = "{}_bundle_tree_app_legacy_signing_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["/usr/bin/codesign"],
        not_expected_content = ["adhoc_sign", "--mobileprovision"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_disable_legacy_signing_test(
        name = "{}_bundle_tree_app_disable_legacy_signing_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_disable_legacy_signing_test(
        name = "{}_bundle_tree_app_disable_legacy_signing_with_post_processor_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        target_mnemonic = "BundleTreeApp",
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-remote",
            "no-sandbox",
        ],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_test(
        name = "{}_bundle_tree_app_xplat_codesigning_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        not_expected_inputs = ["_ios.mobileprovision"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_test(
        name = "{}_bundle_tree_app_xplat_codesigning_with_post_processor_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_post_processor",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_execution_requirements = [
            "no-remote",
            "no-sandbox",
        ],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_device_test(
        name = "{}_bundle_tree_app_xplat_codesigning_with_provisioning_profile_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["/usr/bin/codesign", "--mobileprovision"],
        not_expected_content = ["adhoc_sign"],
        expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_device_signing_certificate_test(
        name = "{}_bundle_tree_app_device_signing_certificate_omits_provisioning_profile_input_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["/usr/bin/codesign", "--identity 'Apple Development'"],
        not_expected_content = ["adhoc_sign", "--mobileprovision"],
        not_expected_inputs = ["_ios.mobileprovision"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_disable_legacy_signing_tree_artifact_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_features = ["disable_legacy_signing"],
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        contains = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
            "$BUNDLE_ROOT/app_minimal",
        ],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_with_conflicting_imported_dynamic_fmwks_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_conflicting_imported_dynamic_fmwks",
        expected_error = """
Error: Expected to find only one framework path when bundling the imported framework \
iOSDynamicFramework.framework for app_with_conflicting_imported_dynamic_fmwks, but found multiple \
framework paths instead:

- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/iOSDynamicFramework.framework
- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/second_iOSDynamicFramework/iOSDynamicFramework.framework

Each bundled framework must come from a single framework path. Check that your target does not \
depend on multiple imported framework targets that provide iOSDynamicFramework.framework, or a \
single imported framework target that imports files from multiple iOSDynamicFramework.framework \
directories.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_with_multiple_paths_in_single_imported_dynamic_fmwk_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_paths_in_single_imported_dynamic_fmwk",
        expected_error = """
Error: Expected to find only one framework path when bundling the imported framework \
iOSDynamicFramework.framework for app_with_multiple_paths_in_single_imported_dynamic_fmwk, but \
found multiple framework paths instead:

- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/iOSDynamicFramework.framework
- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/second_iOSDynamicFramework/iOSDynamicFramework.framework

Each bundled framework must come from a single framework path. Check that your target does not \
depend on multiple imported framework targets that provide iOSDynamicFramework.framework, or a \
single imported framework target that imports files from multiple iOSDynamicFramework.framework \
directories.
""",
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_imported_xcframework_legacy_signing_passes_codesign_arg_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_argv = ["--mobileprovision"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_test(
        name = "{}_imported_xcframework_disable_legacy_signing_passes_disable_signing_arg_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_imported_xcframework_legacy_signing_excludes_presigned_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ProcessAndSign",
        expected_content = ["--signed_path"],
        tags = [name],
    )

    # When ad-hoc signing runs on xplat, imported frameworks are left unsigned by
    # ImportedDynamicFrameworkProcessor and signed by the bundle's own signing pass instead.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_imported_xcframework_xplat_codesigning_defers_signing_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_imported_xcframework_xplat_codesigning_signs_framework_in_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ProcessAndSign",
        expected_content = ["adhoc_sign"],
        not_expected_content = ["--signed_path"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_xplat_codesigning_test(
        name = "{}_imported_xcframework_tree_artifacts_xplat_codesigning_defers_signing_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        tags = [name],
    )

    # Verifies pre-signed frameworks (both provisioned ios_framework and imported frameworks)
    # are excluded via --signed_path when codesigningtool signs the app bundle.
    analysis_target_actions_macos_codesigning_test(
        name = "{}_ext_and_fmwk_provisioned_excludes_presigned_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_and_fmwk_provisioned",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_ext_and_fmwk_provisioned.app/Frameworks/fmwk_with_provisioning.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_two_fmwk_provisioned_excludes_presigned_frameworks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_two_fmwk_provisioned",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_two_fmwk_provisioned.app/Frameworks/fmwk_with_provisioning.framework"',
            '--signed_path "$WORK_DIR/Payload/app_with_two_fmwk_provisioned.app/Frameworks/second_fmwk_with_provisioning.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_fmwk_in_fmwk_provisioned_excludes_presigned_frameworks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk_with_fmwk_provisioned",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_with_fmwk_provisioned.app/Frameworks/fmwk_with_fmwk_with_provisioning.framework"',
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_with_fmwk_provisioned.app/Frameworks/fmwk_with_provisioning.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_fmwk_importing_fmwk_excludes_presigned_frameworks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk_importing_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_importing_fmwk.app/Frameworks/fmwk_with_provisioning_importing_fmwk.framework"',
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_importing_fmwk.app/Frameworks/iOSDynamicFramework.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_imported_fmwk_excludes_presigned_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_imported_fmwk.app/Frameworks/iOSDynamicFramework.framework"',
        ],
        tags = [name],
    )

    # Under xplat ad-hoc signing, imported dynamic frameworks defer signing to the bundle's
    # adhoc_sign pass instead of pre-signing in ImportedDynamicFrameworkProcessor.
    analysis_target_actions_xplat_codesigning_test(
        name = "{}_imported_fmwk_xplat_codesigning_defers_signing_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_imported_fmwk_xplat_codesigning_signs_framework_in_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign", "--signed_path"],
        tags = [name],
    )

    # Signing that must happen on a Mac keeps pre-signing imported frameworks.

    analysis_target_actions_xplat_codesigning_device_test(
        name = "{}_imported_xcframework_xplat_codesigning_device_presigns_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--codesign /usr/bin/codesign", "--mobileprovision"],
        expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        not_expected_argv = ["--disable-signing"],
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_device_signing_certificate_test(
        name = "{}_imported_xcframework_device_signing_certificate_omits_provisioning_profile_input_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--codesign /usr/bin/codesign", "--identity Apple Development"],
        not_expected_argv = ["--disable-signing", "--mobileprovision"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        tags = [name],
    )

    # Pin force_imported_dynamic_framework_processor_on_mac=True so this continues testing
    # use_zip_writer_on_mac on macOS ImportedDynamicFrameworkProcessor actions.
    analysis_target_actions_macos_imported_framework_processor_test(
        name = "{}_imported_xcframework_sets_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_env = {
            "RULES_APPLE_USE_ZIP_WRITER": "1",
            "SWIFT_DETERMINISTIC_HASHING": "1",
        },
        tags = [name],
    )

    analysis_target_actions_asan_default_test(
        name = "{}_clang_rt_copy_sets_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ClangRuntimeLibsCopy",
        expected_env = {
            "RULES_APPLE_USE_ZIP_WRITER": "1",
            "SWIFT_DETERMINISTIC_HASHING": "1",
        },
        tags = [name],
    )

    # Pin force_dossier_codesigningtool_on_mac=True so this continues testing
    # use_zip_writer_on_mac on macOS GenerateCodesigningDossier actions.
    analysis_target_actions_macos_dossier_codesigning_test(
        name = "{}_generate_codesigning_dossier_sets_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_env = {
            "RULES_APPLE_USE_ZIP_WRITER": "1",
            "SWIFT_DETERMINISTIC_HASHING": "1",
        },
        tags = [name],
    )

    analysis_target_actions_macos_imported_framework_processor_no_zip_writer_on_mac_test(
        name = "{}_imported_xcframework_omits_zip_writer_env_when_disabled_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    analysis_target_actions_xplat_imported_framework_processor_test(
        name = "{}_xplat_imported_xcframework_omits_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # When force_imported_dynamic_framework_processor_on_mac is True,
    # ImportedDynamicFrameworkProcessor stays on macOS even when signing is disabled.
    analysis_target_actions_macos_imported_framework_processor_test(
        name = "{}_imported_xcframework_forced_on_mac_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        expected_execution_requirements = {"requires-darwin": ""},
        tags = [name],
    )

    # When force_imported_dynamic_framework_processor_on_mac is False, unsigned
    # ImportedDynamicFrameworkProcessor actions (deferred ad-hoc signing and disable_legacy_signing)
    # run on xplat without requires-darwin.
    analysis_target_actions_xplat_imported_framework_processor_test(
        name = "{}_imported_xcframework_xplat_processor_omits_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_xplat_imported_framework_processor_test(
        name = "{}_imported_xcframework_tree_artifacts_xplat_processor_omits_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_xplat_imported_framework_processor_device_disable_legacy_signing_test(
        name = "{}_imported_xcframework_device_disable_legacy_signing_xplat_processor_omits_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Legacy device signing, force_codesigningtool_on_mac=True, and local Mac hosts keep
    # ImportedDynamicFrameworkProcessor on macOS even when
    # force_imported_dynamic_framework_processor_on_mac is False.
    analysis_target_actions_xplat_imported_framework_processor_device_test(
        name = "{}_imported_xcframework_device_presigning_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--codesign /usr/bin/codesign", "--mobileprovision"],
        expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_argv = ["--disable-signing"],
        tags = [name],
    )

    analysis_target_actions_xplat_imported_framework_processor_macos_codesigning_test(
        name = "{}_imported_xcframework_macos_codesigning_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--codesign /usr/bin/codesign"],
        not_expected_inputs = ["_ios_enhanced_security.mobileprovision"],
        expected_execution_requirements = {"requires-darwin": ""},
        not_expected_argv = ["--disable-signing", "--mobileprovision"],
        tags = [name],
    )

    analysis_target_actions_asan_no_zip_writer_on_mac_test(
        name = "{}_clang_rt_copy_omits_zip_writer_env_when_disabled_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ClangRuntimeLibsCopy",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    analysis_target_actions_asan_xplat_clangrttool_default_test(
        name = "{}_xplat_clang_rt_copy_omits_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ClangRuntimeLibsCopy",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    analysis_target_actions_macos_dossier_codesigning_no_zip_writer_on_mac_test(
        name = "{}_generate_codesigning_dossier_omits_zip_writer_env_when_disabled_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "GenerateCodesigningDossier",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_generate_codesigning_dossier_default_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_env = {
            "SWIFT_DETERMINISTIC_HASHING": "1",
        },
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    analysis_target_actions_macos_dossier_codesigning_test(
        name = "{}_generate_codesigning_dossier_forced_on_mac_requires_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_xplat_dossier_codesigning_test(
        name = "{}_generate_codesigning_dossier_xplat_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_env = {
            "SWIFT_DETERMINISTIC_HASHING": "1",
        },
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_dossier_codesigning_device_test(
        name = "{}_generate_codesigning_dossier_xplat_device_entitlements_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_keychain_access_groups_entitlements",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_inputs = [
            "keychain_access_groups_entitlements_entitlements.entitlements",
            "_ios_keychain_access_groups.mobileprovision",
        ],
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_dossier_codesigning_device_test(
        name = "{}_generate_codesigning_dossier_xplat_device_embedded_ext_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_inputs = [
            "_ios.mobileprovision",
            "_dossier.zip",
        ],
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    output_group_zip_contents_test(
        name = "{}_generate_codesigning_dossier_xplat_zip_contents_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_dossier_codesigningtool_on_mac: "False",
            build_settings_labels.signing_certificate_name: "",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext",
        output_group_name = "dossier",
        output_group_file_shortpath = "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/app_with_ext_dossier.zip",
        contains = [
            "manifest.json",
            "entitlements.entitlements",
            "embedded.mobileprovision",
            "embedded/PlugIns/ext.appex/entitlements.entitlements",
            "embedded/PlugIns/ext.appex/embedded.mobileprovision",
        ],
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_bundle_app_omits_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleApp",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_process_and_sign_omits_zip_writer_env_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        not_expected_env = ["RULES_APPLE_USE_ZIP_WRITER"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_use_zip_writer_on_mac_imported_xcframework_contents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "True",
        },
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Info.plist",
        ],
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_pkginfo_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        contains = [
            "$BUNDLE_ROOT/PkgInfo",
        ],
        text_test_file = "$BUNDLE_ROOT/PkgInfo",
        text_test_values = [
            "^APPL????$",
        ],
        tags = [name],
    )

    analysis_target_actions_no_codesign_simulator_bundles_test(
        name = "{}_no_codesign_simulator_bundles_skips_bundle_signing_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "ProcessAndSign",
        expected_content = ["--directory_to_sign"],
        not_expected_content = ["--target_to_sign"],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_no_codesign_simulator_bundles_test(
        name = "{}_tree_artifacts_outputs_no_codesign_simulator_bundles_skips_bundle_signing_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["--directory_to_sign"],
        not_expected_content = ["--target_to_sign"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_tree_artifacts_outputs_no_codesign_simulator_bundles_contents_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.codesign_simulator_bundles: "false",
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        contains = [
            "$BUNDLE_ROOT/app_minimal",
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/PkgInfo",
        ],
        not_contains = [
            "$BUNDLE_ROOT/_CodeSignature/CodeResources",
        ],
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_requires_version_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_validates_extension_child_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "child_plists": {
                    "//test/starlark_tests/targets_under_test/ios:ext": "*/Info.plist",
                },
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_validates_watchos_app_child_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_watchos_app",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "child_plist_required_values": {
                    "//test/starlark_tests/targets_under_test/watchos:single_target_app_with_generic_ext": [
                        [["WKCompanionAppBundleIdentifier"], "com.google"],
                    ],
                },
                "child_plists": {
                    "//test/starlark_tests/targets_under_test/watchos:single_target_app_with_generic_ext": "*/Info.plist",
                },
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.dyld-ro",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.hardened-heap",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.hardened-heap=true",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_extracted_entitlements_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_extracted_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version",
                "com.apple.security.hardened-process.hardened-heap",
                "com.apple.security.hardened-process.platform-restrictions",
                "com.apple.security.hardened-process.platform-restrictions-string",
            ],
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
        name = "{}_extracted_entitlements_without_enhanced_security_strips_all_secure_feature_keys_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_extracted_entitlements_without_enhanced_security",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.hardened-heap",
                "com.apple.security.hardened-process.no-guard-objects",
                "com.apple.security.hardened-process.platform-restrictions",
                "com.apple.security.hardened-process.platform-restrictions-string",
            ],
            "ENTITLEMENTS_KEY": [
                "application-identifier",
                "get-task-allow",
            ],
            "ENTITLEMENT_VALUES": [
                "application-identifier=FOOBARBAZ1.com.google.example",
                "get-task-allow=true",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_adopt_guard_objects_extracted_entitlements_strips_no_guard_objects_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_adopt_guard_objects_with_extracted_entitlements",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version",
                "com.apple.security.hardened-process.hardened-heap",
                "com.apple.security.hardened-process.no-guard-objects",
                "com.apple.security.hardened-process.platform-restrictions",
                "com.apple.security.hardened-process.platform-restrictions-string",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_disabled_unmodified_profile_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_without_enhanced_security_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_unmodified_profile_simulator_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_without_enhanced_security_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_without_profile_simulator_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_no_entitlements_no_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_checked_allocations_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_checked_allocations_all_subfeatures_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_all_subfeatures",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data=true",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive=true",
                "com.apple.security.hardened-process.checked-allocations.soft-mode=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_checked_allocations_all_subfeatures_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_all_subfeatures",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data=true",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive=true",
                "com.apple.security.hardened-process.checked-allocations.soft-mode=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_subfeature_missing_parent_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_subfeature_without_checked_allocations",
        expected_error = """
Requested Hardware Memory Tagging (ARM MTE) sub-feature(s) ["apple.checked_allocations_soft_mode"] at \
`//test/starlark_tests/targets_under_test/ios:app_checked_allocations_subfeature_without_checked_allocations`, \
but the parent "apple.checked_allocations" feature is missing from `secure_features`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_multiple_subfeatures_missing_parent_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_multiple_subfeatures_without_checked_allocations",
        expected_error = """
Requested Hardware Memory Tagging (ARM MTE) sub-feature(s) ["apple.checked_allocations_enable_pure_data", \
"apple.checked_allocations_no_tagged_receive"] at \
`//test/starlark_tests/targets_under_test/ios:app_checked_allocations_multiple_subfeatures_without_checked_allocations`, \
but the parent "apple.checked_allocations" feature is missing from `secure_features`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_non_entitled_target_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_fmwk_with_checked_allocations",
        expected_error = """
Hardware Memory Tagging (ARM MTE) secure_features ["apple.checked_allocations"] are process-level \
entitlements and cannot be set on non-entitled target \
`//test/starlark_tests/targets_under_test/ios:static_fmwk_with_checked_allocations`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_missing_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_without_enhanced_security",
        expected_error = """
Apple enhanced security features were requested, but the build is missing the required feature \
"apple.enable_enhanced_security" that is needed to enable required entitlements in Xcode 26.0 or later.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_cpa_missing_parent_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa_without_checked_allocations",
        expected_error = """
Requested Checked Pointer Arithmetic sub-feature(s) ["apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"] at \
`//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa_without_checked_allocations`, \
but the parent "apple.checked_allocations" feature is missing from `secure_features`.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_cpa_non_entitled_target_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_fmwk_with_cpa",
        expected_error = """
Hardware Memory Tagging (ARM MTE) / Checked Pointer Arithmetic secure_features \
["apple.checked_allocations", \
"apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"] are process-level \
entitlements and cannot be set on non-entitled target \
`//test/starlark_tests/targets_under_test/ios:static_fmwk_with_cpa`.
""",
        tags = [name],
    )

    # OSS-visible embedded `arm64e.x1` enforcement tests (independent of internal allowlists).
    # An embedded watchos_application does not inherit arm64e.x1 from ios_multi_cpus (it transitions
    # to arm64_32/arm64), so the embedded watch app analyzes cleanly and only the parent iOS app
    # fails when watchos_cpus is unset.
    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test(
        name = "{}_embedded_watchos_app_does_not_inherit_ios_arm64e_x1_without_enhanced_security_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:ios_app_with_watchos_app_with_generic_ext",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/watchos:ios_app_with_watchos_app_with_generic_ext` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    # Embedded ios_extension and ios_app_clip targets also require apple.enable_enhanced_security
    # when building arm64e.x1.
    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test(
        name = "{}_embedded_extension_arm64e_x1_without_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_fmwk_and_standard_extension",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:ext` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test(
        name = "{}_embedded_app_clip_arm64e_x1_without_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_app_clip",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_clip` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    # When watchos_cpus explicitly includes arm64e.x1, the embedded watchos_extension fails first
    # because it lacks apple.enable_enhanced_security.
    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_ios_and_watchos_target_test(
        name = "{}_embedded_watchos_extension_arm64e_x1_without_enhanced_security_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_watchos_app",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/watchos:generic_ext` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    analysis_failure_message_with_arm64e_x1_target_test(
        name = "{}_single_slice_arm64e_x1_without_secure_features_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_minimal` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_arm64e_x1_only_slice_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_arm64e_x1_only",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_only_omits_mte_and_cpa_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_arm64e_x1_only",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_only_extracted_entitlements_strips_unrequested_keys_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_arm64e_x1_only_with_extracted_entitlements",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version",
                "com.apple.security.hardened-process.hardened-heap",
                "com.apple.security.hardened-process.platform-restrictions",
                "com.apple.security.hardened-process.platform-restrictions-string",
            ],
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
        name = "{}_arm64e_x1_mte_soft_without_cpa_omits_cpa_entitlement_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_all_subfeatures",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data=true",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive=true",
                "com.apple.security.hardened-process.checked-allocations.soft-mode=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_arm64e_x1_checked_pointer_arithmetic_slice_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_checked_pointer_arithmetic_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_cpa_with_soft_mode_rollback_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa_with_soft_mode",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow=true",
                "com.apple.security.hardened-process.checked-allocations.soft-mode=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64_and_arm64e_omits_cpa_entitlement_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa",
        cpus = {
            "ios_multi_cpus": ["arm64", "arm64e"],
            "watchos_cpus": [],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test(
        name = "{}_arm64e_x1_without_secure_features_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_minimal",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:app_minimal` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.

Please add `secure_features = ["apple.enable_enhanced_security"]` (along with any other desired \
Enhanced Security features) to \
`//test/starlark_tests/targets_under_test/ios:app_minimal`, \
or remove `arm64e.x1` from the requested target CPUs. Note that for App Store distribution, \
`arm64e.x1` should be built alongside `arm64` and `arm64e` (for example, \
`--ios_multi_cpus=arm64,arm64e,arm64e.x1`).
""",
        tags = [name],
    )

    analysis_failure_message_with_arm64_arm64e_and_arm64e_x1_target_test(
        name = "{}_non_entitled_static_fmwk_arm64e_x1_without_enhanced_security_recommends_3_slices_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:static_framework_from_objc_library",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/ios:static_framework_from_objc_library` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.

Please add `secure_features = ["apple.enable_enhanced_security"]` (along with any other desired \
Enhanced Security features) to \
`//test/starlark_tests/targets_under_test/ios:static_framework_from_objc_library`, \
or remove `arm64e.x1` from the requested target CPUs. Note that for App Store distribution, \
`arm64e.x1` should be built alongside `arm64` and `arm64e` (for example, \
`--ios_multi_cpus=arm64,arm64e,arm64e.x1`).
""",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
