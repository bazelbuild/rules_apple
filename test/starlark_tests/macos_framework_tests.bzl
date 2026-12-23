# Copyright 2026 The Bazel Authors. All rights reserved.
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

"""macos_framework Starlark tests."""

load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_tree_artifact_outputs_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:apple_embedded_framework_bundle_info_test.bzl",
    "apple_embedded_framework_bundle_info_test",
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
    "//test/starlark_tests/rules:output_group_zip_contents_test.bzl",
    "output_group_zip_contents_test",
)
load(
    "//test/starlark_tests/rules:symlink_contents_test.bzl",
    "symlink_contents_test",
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

analysis_target_actions_macos_adhoc_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "",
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

analysis_target_actions_tree_artifact_dossier_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

def macos_framework_test_suite(name):
    """Test suite for macos_framework.

    Args:
      name: the base name to be used in things created by this macro
    """
    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "fmwk",
            "CFBundleIdentifier": "com.google.example.framework",
            "CFBundleName": "fmwk",
            "CFBundlePackageType": "FMWK",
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
        tags = [name],
    )

    archive_contents_test(
        name = "{}_archive_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        binary_test_file = "$BUNDLE_ROOT/Versions/A/fmwk",
        macho_load_commands_contain = [
            "name @rpath/fmwk.framework/Versions/A/fmwk (offset 24)",
            "path @executable_path/../Frameworks (offset 12)",
            "path @loader_path/Frameworks (offset 12)",
        ],
        contains = [
            "$BUNDLE_ROOT/Versions/A/fmwk",
            "$BUNDLE_ROOT/Versions/A/Resources/Info.plist",
            "$BUNDLE_ROOT/Versions/Current",
            "$BUNDLE_ROOT/fmwk",
            "$BUNDLE_ROOT/Resources",
        ],
        tags = [name],
    )

    analysis_failure_message_with_tree_artifact_outputs_test(
        name = "{}_failing_with_tree_artifacts_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        expected_error = "does not support versioned frameworks with the bundle outputs feature/build setting without disabling legacy signing",
        tags = [name],
    )

    # Tests that a macos_framework builds fine without any version info
    # since it isn't required.
    infoplist_contents_test(
        name = "{}_no_version_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk_no_version",
        not_expected_keys = ["CFBundleShortVersionString", "CFBundleVersion"],
        tags = [name],
    )

    # Verify that dynamic frameworks are embedded in the application package, but not
    # duplicated in any embedded extension packages.
    archive_contents_test(
        name = "{}_extensions_do_not_duplicate_frameworks_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_ext_and_fmwk",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/fmwk",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/Resources/Info.plist",
            "$BUNDLE_ROOT/Contents/PlugIns/ext_with_fmwk.appex",
        ],
        not_contains = ["$BUNDLE_ROOT/Contents/PlugIns/ext_with_fmwk.appex/Contents/Frameworks"],
        tags = [name],
    )

    # Verify that dynamic frameworks depended on by an extension are still packaged in the parent
    # application bundle's Frameworks directory, not the extension bundle's PlugIns directory.
    archive_contents_test(
        name = "{}_extensions_framework_propagates_to_app_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_ext_with_fmwk",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/fmwk",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/Resources/Info.plist",
            "$BUNDLE_ROOT/Contents/PlugIns/ext_with_fmwk.appex",
        ],
        not_contains = ["$BUNDLE_ROOT/Contents/PlugIns/ext_with_fmwk.appex/Contents/Frameworks"],
        tags = [name],
    )

    # Verify that resources with the same name from the framework and application do not get
    # deduplicated.
    archive_contents_test(
        name = "{}_same_resource_names_not_deduped".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_same_resource_names_as_framework",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_duplicate_resource_names.framework/Versions/A/Resources/Another.plist",
            "$BUNDLE_ROOT/Contents/Resources/Another.plist",
        ],
        tags = [name],
    )

    # Verify that resource bundles from transitive dependencies of the framework remain packaged
    # inside the framework's bundle rather than being promoted to the parent application's bundle.
    archive_contents_test(
        name = "{}_resource_bundle_in_framework_stays_in_framework".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_with_bundle_resources",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_min_os_baseline_with_bundle.framework/Versions/A/Resources/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_min_os_baseline_with_bundle.framework/Versions/A/Resources/basic.bundle/nested/should_be_nested.strings",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Contents/Resources/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/Contents/Resources/basic.bundle/nested/should_be_nested.strings",
        ],
        tags = [name],
    )

    # Verify that resources with explicit owners on both the framework and the application are NOT
    # deduplicated and exist in both targets.
    archive_contents_test(
        name = "{}_shared_resources_with_explicit_owners_in_framework_and_app".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_framework_and_shared_resources",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_resources.framework/Versions/A/Resources/Another.plist",
            "$BUNDLE_ROOT/Contents/Resources/Another.plist",
        ],
        tags = [name],
    )

    # Verify that symbols from a library depended on by the framework are present in the framework's
    # binary, but NOT in the application's binary.
    archive_contents_test(
        name = "{}_symbols_from_shared_library_in_framework".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_framework_and_resources",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_architecture = "arm64",
        binary_test_file = "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_resources.framework/Versions/A/fmwk_with_resources",
        binary_contains_symbols = ["_dontCallMeShared"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_symbols_from_shared_library_not_in_application".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_framework_and_resources",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_file = "$BUNDLE_ROOT/Contents/MacOS/app_with_framework_and_resources",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = ["_dontCallMeShared"],
        tags = [name],
    )

    # Verify that dynamic frameworks transitively depended on by another dynamic framework are
    # packaged in the parent application bundle's Frameworks directory.
    archive_contents_test(
        name = "{}_app_includes_transitive_framework_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_with_fmwk",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_file = "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/fmwk",
        binary_test_architecture = "arm64",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_fmwk.framework/Versions/A/fmwk_with_fmwk",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_fmwk.framework/Versions/A/Resources/Info.plist",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/Resources/nonlocalized.plist",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/fmwk",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/Resources/Info.plist",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_fmwk.framework/Versions/A/Frameworks/",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_fmwk.framework/Versions/A/Resources/nonlocalized.plist",
        ],
        binary_contains_symbols = ["_anotherFunctionShared"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_app_includes_transitive_framework_symbols_not_in_app".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_with_fmwk",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_file = "$BUNDLE_ROOT/Contents/MacOS/app_with_fmwk_with_fmwk",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = ["_anotherFunctionShared"],
        tags = [name],
    )

    # Tests that multiple infoplists can be merged into the framework's plist.
    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "fmwk_multiple_infoplists",
        },
        tags = [name],
    )

    # Tests that the exported_symbols_lists attribute is respected and dead-code stripping occurs,
    # retaining only the exported symbols in an opt build.
    archive_contents_test(
        name = "{}_exported_symbols_list_stripped_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk_stripped",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_file = "$BUNDLE_ROOT/Versions/A/fmwk_stripped",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionShared"],
        binary_not_contains_symbols = ["_dontCallMeShared", "_anticipatedDeadCode"],
        tags = [name],
    )

    # Tests that the exported_symbols_lists attribute is respected and dead-code stripping occurs
    # when using -dead_strip in linkopts, retaining only the exported symbols in an opt build.
    archive_contents_test(
        name = "{}_exported_symbols_list_dead_stripped_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk_dead_stripped",
        cpus = {"macos_cpus": ["arm64"]},
        binary_test_file = "$BUNDLE_ROOT/Versions/A/fmwk_dead_stripped",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionShared"],
        binary_not_contains_symbols = ["_dontCallMeShared", "_anticipatedDeadCode"],
        tags = [name],
    )

    # Verify that prebuilt dynamic frameworks depended on by a dynamic framework propagate to the
    # parent application.
    archive_contents_test(
        name = "{}_prebuild_framework_propagated_to_application".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_inner_and_outer_fmwk",
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_imported_fmwk.framework/Versions/A/fmwk_with_imported_fmwk",
            "$BUNDLE_ROOT/Contents/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/generated_macos_dynamic_versioned_fmwk",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_imported_fmwk.framework/Versions/A/Frameworks",
        ],
        tags = [name],
    )

    # Tests that if frameworks and applications have different minimum versions that a user
    # actionable error is raised.
    analysis_failure_message_test(
        name = "{}_app_with_baseline_min_os_and_nplus1_fmwk_produces_error".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_baseline_min_os_and_nplus1_fmwk",
        expected_error = """
ERROR: minimum_os_version {framework_version} on the framework //test/starlark_tests/targets_under_test/macos:fmwk_min_os_nplus1 is too high compared to //test/starlark_tests/targets_under_test/macos:app_with_baseline_min_os_and_nplus1_fmwk's minimum_os_version of {app_version}

Please address the minimum_os_version on framework //test/starlark_tests/targets_under_test/macos:fmwk_min_os_nplus1 to match //test/starlark_tests/targets_under_test/macos:app_with_baseline_min_os_and_nplus1_fmwk's minimum_os_version.
""".format(app_version = common.min_os_macos.min_deployment_target, framework_version = common.min_os_macos.nplus1),
        tags = [name],
    )

    # Test framework with App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:framework_with_app_intents",
        contains = [
            "$BUNDLE_ROOT/Versions/A/Resources/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Versions/A/Resources/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_app_intents_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:framework_with_app_intents",
        validation_file_name = "framework_with_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:framework_with_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )

    # Test that an app with multi-module app intents sharing modules with a framework generates a
    # Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_multi_module_framework_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_settings = {
            build_settings_labels.enable_wip_features: "True",
        },
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_multi_module_framework_app_intents",
        contains = [
            "$BUNDLE_ROOT/Contents/Resources/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Contents/Resources/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_multi_module_framework_app_intents",
        validation_file_name = "app_with_multi_module_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_defined_app_intent_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_app_intent_dependent_main_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_app_intents_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:framework_with_multi_module_app_intents",
        validation_file_name = "framework_with_multi_module_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_app_intents_framework_defined_app_intent_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:framework_with_multi_module_app_intents",
        validation_file_name = "framework_defined_app_intent_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )

    # Test that an app intents within load deferred framework produces an actionable error.
    analysis_failure_message_test(
        name = "{}_app_intents_within_load_deferred_framework_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_load_deferred_framework_app_intents",
        expected_error = "An App Intents metadata bundle was found in the following framework that is not directly loaded by an app/extension:",
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_bundle_app_declares_versioned_symlinks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        target_mnemonic = "BundleApp",
        expected_argv = [
            "--control_schema_version=3",
        ],
        expected_content = [
            "\"bundle_merge_symlinks\"",
            "\"bundle_root_prefix\":\"fmwk.framework\"",
            "\"link_source\":\"fmwk.framework/Versions/Current\"",
            "\"link_destination\":\"A\"",
            "\"link_source\":\"fmwk.framework/Resources\"",
            "\"link_destination\":\"Versions/Current/Resources\"",
            "\"link_source\":\"fmwk.framework/fmwk\"",
            "\"link_destination\":\"Versions/Current/fmwk\"",
        ],
        tags = [name],
    )

    symlink_contents_test(
        name = "{}_symlinks_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        output_file = "fmwk.zip",
        expected_symlinks = {
            "fmwk.framework/Resources": "Versions/Current/Resources",
            "fmwk.framework/Versions/Current": "A",
            "fmwk.framework/fmwk": "Versions/Current/fmwk",
        },
        tags = [name],
    )

    analysis_target_actions_macos_adhoc_signing_test(
        name = "{}_process_and_sign_legacy_signing_uses_codesign_on_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["/usr/bin/codesign"],
        not_expected_content = ["adhoc_sign", "ln -sfh", "ln -sfn"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_process_and_sign_xplat_codesigning_does_not_require_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["adhoc_sign"],
        not_expected_content = ["/usr/bin/codesign", "ln -sfh", "ln -sfn"],
        not_expected_execution_requirements = [
            "no-cache",
            "no-sandbox",
            "requires-darwin",
        ],
        tags = [name],
    )

    apple_embedded_framework_bundle_info_test(
        name = "{}_unprovisioned_signed_frameworks_empty_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        expected_signed_frameworks = [],
        expected_framework_bundle_names = ["fmwk.framework"],
        expect_framework_bundle_symlinks = "nonempty",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_arm64e_x1_slice_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:fmwk",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        binary_test_file = "$BUNDLE_ROOT/fmwk",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    # Verify tree-artifact macos_application with disable_legacy_signing propagates embedded
    # macos_framework versioned symlinks into its BundleTreeApp control file and dossier.
    analysis_target_actions_tree_artifact_dossier_test(
        name = "{}_app_tree_artifact_propagates_framework_symlinks_to_dossier_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_argv = ["--symlinks-json"],
        tags = [name],
    )

    # Verify tree-artifact macos_application with additional_contents forwards framework
    # versioned symlinks into its BundleTreeApp control file and dossier.
    analysis_target_actions_tree_artifact_dossier_test(
        name = "{}_app_additional_contents_propagates_framework_symlinks_to_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_additional_contents_fmwk",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["Contents/SharedFrameworks/fmwk.framework/Versions/Current"],
        tags = [name],
    )

    analysis_target_actions_tree_artifact_dossier_test(
        name = "{}_app_additional_contents_propagates_framework_symlinks_to_dossier_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_additional_contents_fmwk",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_argv = ["--symlinks-json"],
        tags = [name],
    )

    output_group_zip_contents_test(
        name = "{}_app_tree_artifact_dossier_manifest_symlinks_test".format(name),
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        build_type = "device",
        target_features = ["disable_legacy_signing"],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk",
        output_group_name = "dossier",
        output_group_file_shortpath = "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/app_with_fmwk_dossier.zip",
        contains = [
            "manifest.json",
        ],
        file_contents_contain = {
            "manifest.json": [
                "\"bundle_merge_symlinks\"",
                "Contents\\/Frameworks\\/fmwk.framework\\/Versions\\/Current",
                "Contents\\/Frameworks\\/fmwk.framework\\/fmwk",
            ],
        },
        tags = [name],
    )

    output_group_zip_contents_test(
        name = "{}_app_additional_contents_dossier_manifest_symlinks_test".format(name),
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        build_type = "device",
        target_features = ["disable_legacy_signing"],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_additional_contents_fmwk",
        output_group_name = "dossier",
        output_group_file_shortpath = "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/app_with_additional_contents_fmwk_dossier.zip",
        contains = [
            "manifest.json",
        ],
        file_contents_contain = {
            "manifest.json": [
                "\"bundle_merge_symlinks\"",
                "Contents\\/SharedFrameworks\\/fmwk.framework\\/Versions\\/Current",
                "Contents\\/SharedFrameworks\\/fmwk.framework\\/fmwk",
            ],
        },
        tags = [name],
    )
    native.test_suite(
        name = name,
        tags = [name],
    )
