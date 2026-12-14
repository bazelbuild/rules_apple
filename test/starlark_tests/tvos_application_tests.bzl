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

"""tvos_application Starlark tests."""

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
    "archive_contents_test",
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

visibility([
    "//test/starlark_tests/...",
])

analysis_target_actions_macos_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

def tvos_application_test_suite(name):
    """Test suite for tvos_application.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_in_fmwk_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_in_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_two_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_two_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies pre-signed imported frameworks are not re-signed by ProcessAndSign.
    apple_verification_test(
        name = "{}_imported_fmwk_codesign_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_resources_simulator_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/Another.plist",
            "$BUNDLE_ROOT/launch_screen_tvos.storyboardc/",
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_resources_device_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Another.plist",
            "$BUNDLE_ROOT/launch_screen_tvos.storyboardc/",
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_strings_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        contains = [
            "$RESOURCE_ROOT/localization.bundle/en.lproj/files.stringsdict",
            "$RESOURCE_ROOT/localization.bundle/en.lproj/greetings.strings",
        ],
        tags = [name],
    )

    # Tests xcasset tool is passed the correct arguments.
    analysis_target_actions_test(
        name = "{}_xcasset_actool_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        target_mnemonic = "AssetCatalogCompile",
        expected_argv = [
            "--compile",
            "--minimum-deployment-target " + common.min_os_tvos.min_deployment_target,
            "--platform appletvsimulator",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        output_group_name = "dsyms",
        expected_outputs = [
            "app.app.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        expected_direct_dsyms = [
            "app.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app.app.dSYM",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_transitive_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk_provisioned",
        output_group_name = "dsyms",
        expected_outputs = [
            "app_with_fmwk_with_fmwk_provisioned.app.dSYM",
            "fmwk_with_provisioning.framework.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_transitive_dsyms_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk_provisioned",
        expected_direct_dsyms = [
            "app_with_fmwk_with_fmwk_provisioned.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "fmwk_with_provisioning.framework.dSYM",
            "app_with_fmwk_with_fmwk_provisioned.app.dSYM",
        ],
        tags = [name],
    )

    directory_test(
        name = "{}_dsym_directory_test".format(name),
        apple_generate_dsym = True,
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        expected_directories = {
            "app.app.dSYM": [
                "Contents/Resources/DWARF/app_bin",
                "Contents/Info.plist",
            ],
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "app",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "app",
            "CFBundlePackageType": "APPL",
            "CFBundleShortVersionString": "1.0",
            "CFBundleSupportedPlatforms:0": "AppleTV*",
            "CFBundleVersion": "1.0",
            "DTCompiler": "com.apple.compilers.llvm.clang.1_0",
            "DTPlatformBuild": "*",
            "DTPlatformName": "appletvsimulator",
            "DTPlatformVersion": "*",
            "DTSDKBuild": "*",
            "DTSDKName": "appletvsimulator*",
            "DTXcode": "*",
            "DTXcodeBuild": "*",
            "MinimumOSVersion": common.min_os_tvos.min_deployment_target,
            "UIDeviceFamily:0": "3",
            "UILaunchStoryboardName": "launch_screen_tvos",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "app_multiple_infoplists",
        },
        tags = [name],
    )

    # Tests that the linkmap outputs are produced when `--objc_generate_linkmap`
    # is present.
    linkmap_test(
        name = "{}_linkmap_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        tags = [name],
    )
    analysis_output_group_info_files_test(
        name = "{}_linkmaps_output_group_info_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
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
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app",
        contains = [
            "$BUNDLE_ROOT/embedded.mobileprovision",
        ],
        tags = [name],
    )

    # Test that if a tvos_framework target depends on a prebuilt framework (i.e.,
    # apple_dynamic_framework_import), that the inner framework is propagated up
    # to the application and not nested in the outer framework.
    archive_contents_test(
        name = "{}_contains_framework_depends_on_prebuilt_apple_framework_import".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_runtime_framework_using_import_framework_dep",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_imported_dynamic_framework.framework/fmwk_with_imported_dynamic_framework",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_imported_dynamic_framework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_tvos_dynamic_fmwk.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_tvos_dynamic_fmwk.framework/generated_tvos_dynamic_fmwk",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/generated_tvos_dynamic_fmwk.framework/Frameworks/fmwk_with_imported_dynamic_framework.framework/",
        ],
        tags = [name],
    )

    # Tests that the bundled application contains the framework but that the
    # extension inside it does *not* contain another copy.
    archive_contents_test(
        name = "{}_contains_framework_and_framework_depending_extension_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_and_framework_depending_ext",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Headers/shared.h",
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/Info.plist",
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/ext_with_framework",
        ],
        not_contains = [
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/Frameworks/",
        ],
        tags = [name],
    )

    # Tests that resources that both apps and frameworks depend on are present
    # in the .framework directory and that the symbols are only present in the
    # framework binary.
    archive_contents_test(
        name = "{}_with_resources_and_framework_resources_contains_files_only_on_framework".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_transitive_structured_resources",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_transitive_structured_resources.framework/Images/foo.png",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_transitive_structured_resources.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_transitive_structured_resources.framework/fmwk_with_transitive_structured_resources",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Images/foo.png",
        ],
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk_with_transitive_structured_resources.framework/fmwk_with_transitive_structured_resources",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "_dontCallMeShared",
            "_anotherFunctionShared",
            "_anticipatedDeadCode",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_with_resources_and_framework_resources_app_binary_not_contains_symbols".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_transitive_structured_resources",
        binary_test_file = "$BUNDLE_ROOT/app_with_fmwk_with_transitive_structured_resources",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = [
            "_dontCallMeShared",
            "_anotherFunctionShared",
            "_anticipatedDeadCode",
        ],
        tags = [name],
    )

    # Tests that a framework is present in the top level application
    # bundle in the case that only extensions depend on the framework
    # and the application itself does not.
    archive_contents_test(
        name = "{}_propagates_framework_from_tvos_extension_and_not_bundles_framework_on_extension".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_depending_ext",
        contains = [
            # The main bundle should contain the framework...
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Headers/shared.h",
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/Info.plist",
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/ext_with_framework",
        ],
        not_contains = [
            # The extension bundle should be intact, but have no inner framework.
            "$BUNDLE_ROOT/PlugIns/ext_with_framework.appex/Frameworks/",
        ],
        tags = [name],
    )

    # Tests that resource bundles that are dependencies of a framework are
    # bundled with the framework if no deduplication is happening.
    archive_contents_test(
        name = "{}_contains_resource_bundles_in_framework_and_not_in_app".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_resource_bundles",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/simple_bundle_library.bundle/generated.strings",
        ],
        not_contains = [
            "$BUNDLE_ROOT/simple_bundle_library.bundle",
            "$BUNDLE_ROOT/basic.bundle",
        ],
        tags = [name],
    )

    # Tests that an App->Framework->Framework dependency is handled properly. (That
    # a framework that is not directly depended on by the app is still pulled into
    # the app, and symbols end up in the correct binaries.)
    archive_contents_test(
        name = "{}_contains_shared_framework_resource_files_only_in_inner_framework".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        contains = [
            # Contains expected framework files...
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_fmwk.framework/fmwk_with_fmwk",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_fmwk.framework/Info.plist",
            # Contains expected shared framework resource file...
            "$BUNDLE_ROOT/Frameworks/fmwk.framework/Images/foo.png",
        ],
        not_contains = [
            # Doesn't contains shared framework resource file...
            "$BUNDLE_ROOT/Images/foo.png",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_fmwk.framework/Images/foo.png",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_shared_lib_symbols_in_inner_framework_binary".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["-[ObjectiveCCommonClass doSomethingCommon]"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_shared_lib_symbols_not_in_outer_framework_binary".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk_with_fmwk.framework/fmwk_with_fmwk",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = ["-[ObjectiveCCommonClass doSomethingCommon]"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_shared_lib_symbols_not_in_app_binary".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        binary_test_file = "$BUNDLE_ROOT/app_with_fmwk_with_fmwk",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = ["-[ObjectiveCCommonClass doSomethingCommon]"],
        tags = [name],
    )

    # They all have Info.plists with the right bundle ids (even though the
    # frameworks share a comment infoplists entry for it).
    # They also all share a common file to add a custom key, ensure that
    # isn't duped away because of the overlap.
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_app_plist_content".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        plist_test_file = "$BUNDLE_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "com.google.example",
            "AnotherKey": "AnotherValue",
        },
        tags = [name],
    )
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_outer_framework_plist_content".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        plist_test_file = "$BUNDLE_ROOT/Frameworks/fmwk.framework/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "com.google.example.framework",
            "AnotherKey": "AnotherValue",
        },
        tags = [name],
    )
    archive_contents_test(
        name = "{}_depending_fmwk_with_fmwk_inner_framework_plist_content".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk",
        plist_test_file = "$BUNDLE_ROOT/Frameworks/fmwk_with_fmwk.framework/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "com.google.example.frameworkception",
            "AnotherKey": "AnotherValue",
        },
        tags = [name],
    )

    # Verifies that, when an extension depends on a framework with different
    # minimum_os, symbol subtraction still occurs.
    archive_contents_test(
        name = "{}_with_ext_min_os_nplus1_extension_binary_not_contains_lib_symbols".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_min_os_nplus1",
        binary_test_file = "$BUNDLE_ROOT/PlugIns/ext_min_os_nplus1.appex/ext_min_os_nplus1",
        binary_test_architecture = "arm64",
        binary_not_contains_symbols = ["_anotherFunctionShared"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_with_ext_min_os_nplus1_framework_binary_contains_lib_symbols".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_min_os_nplus1",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/fmwk.framework/fmwk",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_anotherFunctionShared"],
        tags = [name],
    )

    # Tests that different root-level resources with the same name are not
    # deduped between framework and app.
    archive_contents_test(
        name = "{}_does_not_dedup_structured_resources_from_framework_and_app".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_structured_resources_and_fmwk_with_structured_resources",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_structured_resources.framework/Images/foo.png",
            "$BUNDLE_ROOT/Images/foo.png",
        ],
        tags = [name],
    )

    # Tests that root-level resources depended on by both an application and its
    # framework end up in both bundles given that both bundles have explicit owners
    # on the resources
    archive_contents_test(
        name = "{}_contains_root_level_resource_smart_dedupe_resources".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_and_fmwk_with_common_structured_resources",
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_structured_resources.framework/Images/foo.png",
            "$BUNDLE_ROOT/Images/foo.png",
            "$BUNDLE_ROOT/PlugIns/ext_with_framework_with_structured_resources.appex/Images/foo.png",
        ],
        tags = [name],
    )

    # Verifies that resource bundles that are dependencies of a framework are
    # bundled with the framework if no deduplication is happening.
    # tvOS application and framework have the same minimum os version.
    archive_contents_test(
        name = "{}_does_not_contain_common_resource_bundle_from_framework".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_resource_bundles_and_fmwk_with_resource_bundles",
        # Assert that the framework contains the bundled files...
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/basic.bundle",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/simple_bundle_library.bundle",
        ],
        # ...and that the application doesn't.
        not_contains = [
            "$BUNDLE_ROOT/simple_bundle_library.bundle",
            "$BUNDLE_ROOT/basic.bundle",
        ],
        tags = [name],
    )

    # Verifies that resource bundles that are dependencies of a framework are
    # bundled with the framework if no deduplication is happening.
    # tvOS application has baseline minimum os version and framework has baseline plus one.
    archive_contents_test(
        name = "{}_nplus1_does_not_contain_common_resource_bundle_from_framework_baseline".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_nplus1_with_resource_bundles_and_fmwk_baseline_with_resource_bundles",
        # Assert that the framework contains the bundled files...
        contains = [
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/basic.bundle",
            "$BUNDLE_ROOT/Frameworks/fmwk_with_resource_bundles.framework/simple_bundle_library.bundle",
        ],
        # ...and that the application doesn't.
        not_contains = [
            "$BUNDLE_ROOT/simple_bundle_library.bundle",
            "$BUNDLE_ROOT/basic.bundle",
        ],
        tags = [name],
    )

    # Test app with App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_contains_app_intents_metadata_bundle".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_app_intents",
        validation_file_name = "app_with_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_hinted_app_intent_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_capability_set_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example",
        },
        tags = [name],
    )

    # Test app with transitive App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_transitive_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_transitive_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_with_transitive_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_transitive_app_intents",
        validation_file_name = "app_with_transitive_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    # Test that an app with transitive and direct App Intents that aren't distinguished by the
    # shared_library_app_intents_hint fails to build.
    analysis_failure_message_test(
        name = "{}_too_many_app_intents_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_transitive_and_direct_app_intents",
        expected_error = """
Error: Expected only one swift_library defining App Intents exclusive to the given top level Apple target at //test/starlark_tests/targets_under_test/tvos:app_with_transitive_and_direct_app_intents, but found 2 targets defining App Intents instead.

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
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_multi_module_framework_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_conformances_validation_execution_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_multi_module_framework_app_intents",
        validation_file_name = "app_with_multi_module_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_defined_app_intent_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_multi_module_framework_app_intents_framework_app_intent_dependent_main_with_dependency_aspect_validation_execution_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_multi_module_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_with_dependency_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )

    # Test that an app with no exclusive hinted App Intents fails to build.
    analysis_failure_message_test(
        name = "{}_no_exclusive_app_intents_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_no_exclusive_framework_app_intents",
        expected_error = """
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple target at //test/starlark_tests/targets_under_test/tvos:app_with_no_exclusive_framework_app_intents, but only found 1 targets defining App Intents owned by frameworks.

App Intents bundles were defined by the following framework-referenced targets:
- //test/starlark_tests/resources:framework_defined_app_intent
""",
        tags = [name],
    )

    # Test that an app with a framework-defined App Intents bundle is properly referenced by the app
    # bundle's Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_metadata_app_intents_packagedata_bundle_contents_has_framework_defined_intents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.packagedata",
        text_test_values = [
            ".*FrameworkDefinedHelloWorldIntents.*",
        ],
        tags = [
            name,
        ],
    )

    validation_output_contents_test(
        name = "{}_with_framework_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_app_intents",
        validation_file_name = "app_with_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_app_intent_dependent_main_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )

    # Test that an app with a framework-defined App Intents bundle is properly referenced by the app
    # bundle's Metadata.appintents bundle even when there is an extension that also references the
    # same framework-defined App Intents bundle.
    archive_contents_test(
        name = "{}_metadata_app_intents_packagedata_bundle_contents_has_extension_and_framework_defined_intents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_and_framework_app_intents",
        text_test_file = "$BUNDLE_ROOT/Metadata.appintents/extract.packagedata",
        text_test_values = [
            ".*FrameworkDefinedHelloWorldIntents.*",
        ],
        tags = [
            name,
        ],
    )

    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_and_framework_app_intents",
        validation_file_name = "app_with_ext_and_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_and_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_ext_and_framework_app_intents_framework_app_intent_dependent_main_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext_and_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_validates_extension_child_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_ext",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "child_plists": {
                    "//test/starlark_tests/targets_under_test/tvos:ext": "*/Info.plist",
                },
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_two_fmwk_provisioned_excludes_presigned_frameworks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_two_fmwk_provisioned",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_two_fmwk_provisioned.app/Frameworks/fmwk_with_provisioning.framework"',
            '--signed_path "$WORK_DIR/Payload/app_with_two_fmwk_provisioned.app/Frameworks/second_fmwk_with_provisioning.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_fmwk_in_fmwk_provisioned_excludes_presigned_frameworks_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_fmwk_with_fmwk_provisioned",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_with_fmwk_provisioned.app/Frameworks/fmwk_with_fmwk_with_provisioning.framework"',
            '--signed_path "$WORK_DIR/Payload/app_with_fmwk_with_fmwk_provisioned.app/Frameworks/fmwk_with_provisioning.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_imported_fmwk_excludes_presigned_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/Payload/app_with_imported_fmwk.app/Frameworks/generated_tvos_dynamic_fmwk.framework"',
        ],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_unsupported_os_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_checked_allocations",
        expected_error = """
Target `//test/starlark_tests/targets_under_test/tvos:app_with_checked_allocations` \
requested ["apple.checked_allocations"] for `tvos`, but Hardware Memory Tagging (ARM MTE) is only \
supported on ["ios", "macos", "visionos", "watchos"].
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_checked_allocations_cpa_unsupported_os_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_checked_allocations_cpa",
        expected_error = """
Target `//test/starlark_tests/targets_under_test/tvos:app_with_checked_allocations_cpa` \
requested ["apple.checked_allocations", \
"apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"] for `tvos`, but Hardware \
Memory Tagging (ARM MTE) is only supported on ["ios", "macos", "visionos", "watchos"] and Checked \
Pointer Arithmetic is only supported on ["ios", "macos", "watchos"].
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_cpa_only_unsupported_os_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_cpa_only",
        expected_error = """
Target `//test/starlark_tests/targets_under_test/tvos:app_with_cpa_only` \
requested "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow" for `tvos`, but \
Checked Pointer Arithmetic is only supported on ["ios", "macos", "watchos"].
""",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
