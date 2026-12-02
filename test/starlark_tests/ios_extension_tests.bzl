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

"""ios_extension Starlark tests."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "asserts",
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
    "entry_point_test",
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
load("//tools/build_defs/build_test:build_test.bzl", "build_test")
load(
    ":common.bzl",
    "common",
)

visibility("private")

def _app_extension_plist_generator_action_test_impl(ctx):
    env = analysistest.begin(ctx)
    actions = [
        a
        for a in analysistest.target_actions(env)
        if a.mnemonic == "AppExtensionPlistGenerator"
    ]
    asserts.equals(env, 1, len(actions))
    if actions:
        action = actions[0]
        asserts.false(
            env,
            "--module-name" in action.argv,
            "AppExtensionPlistGenerator must omit --module-name when module_name is None, got: {}".format(
                action.argv,
            ),
        )
        constvalues_args = [
            arg
            for arg in action.argv
            if arg.endswith(".swiftconstvalues")
        ]
        asserts.equals(
            env,
            1,
            len(constvalues_args),
            "Expected a single deduplicated .swiftconstvalues argument, got: {}".format(
                constvalues_args,
            ),
        )
        constvalues_inputs = [
            f
            for f in action.inputs.to_list()
            if f.basename.endswith(".swiftconstvalues")
        ]
        asserts.equals(
            env,
            1,
            len(constvalues_inputs),
            "Expected a single deduplicated .swiftconstvalues input, got: {}".format(
                constvalues_inputs,
            ),
        )
    return analysistest.end(env)

app_extension_plist_generator_multi_cpus_action_test = analysistest.make(
    _app_extension_plist_generator_action_test_impl,
    config_settings = {
        "//command_line_option:ios_multi_cpus": "sim_arm64,x86_64",
        "//command_line_option:macos_cpus": "arm64",
    },
)

def ios_extension_test_suite(name):
    """Test suite for ios_extension.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_provisioned_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_fmwk_provisioned_codesign_asan_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": ["sim_arm64"],
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_fmwk_provisioned",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        sanitizer = "asan",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        output_group_name = "dsyms",
        expected_outputs = [
            "ext.appex.dSYM",
        ],
        tags = [name],
    )

    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        expected_direct_dsyms = ["ext.appex.dSYM"],
        expected_transitive_dsyms = ["ext.appex.dSYM"],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "ext",
            "CFBundleIdentifier": "com.google.example.ext",
            "CFBundleName": "ext",
            "CFBundlePackageType": "XPC!",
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
            "UIDeviceFamily:1": "2",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "ext_multiple_infoplists",
        },
        tags = [name],
    )

    # Tests that the linkmap outputs are produced when `--objc_generate_linkmap`
    # is present.
    linkmap_test(
        name = "{}_linkmap_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        tags = [name],
    )
    analysis_output_group_info_files_test(
        name = "{}_linkmaps_output_group_info_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        output_group_name = "linkmaps",
        expected_outputs = [
            "ext_x86_64.linkmap",
            "ext_arm64.linkmap",
        ],
        tags = [name],
    )

    # Tests that the provisioning profile is present when built for device.
    archive_contents_test(
        name = "{}_contains_provisioning_profile_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        contains = [
            "$BUNDLE_ROOT/embedded.mobileprovision",
        ],
        tags = [name],
    )

    entry_point_test(
        name = "{}_entry_point_nsextensionmain_test".format(name),
        build_type = "simulator",
        entry_point = "_NSExtensionMain",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_with_imported_static_fmwk_contains_symbols_and_bundles_resources".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_static_fmwk_and_ext",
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
        name = "{}_with_imported_dynamic_fmwk_bundles_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_dynamic_fmwk_and_ext",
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

    # Test ext with App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_app_intents",
        contains = [
            "$BUNDLE_ROOT/Metadata.appintents/extract.actionsdata",
            "$BUNDLE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_app_intents",
        validation_file_name = "ext_with_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_hinted_app_intent_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    # Test ext with enhanced security extension compiles.
    archive_contents_test(
        name = "{}_enhanced_security_extension_compiles_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_enhanced_security_extension",
        contains = [
            "$BUNDLE_ROOT/ext_with_enhanced_security_extension",
        ],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_capability_set_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example.ext-with-capability-set-derived-bundle-id",
        },
        tags = [name],
    )

    # Test that an ExtensionKit extension is bundled in Extensions and not PlugIns.
    archive_contents_test(
        name = "{}_extensionkit_bundling_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_extensionkit_ext",
        contains = ["$BUNDLE_ROOT/Extensions/extensionkit_ext.appex/extensionkit_ext"],
        not_contains = ["$BUNDLE_ROOT/PlugIns/extensionkit_ext.appex/extensionkit_ext"],
        tags = [name],
    )

    # Test that an app with a framework-defined App Intents bundle is properly referenced by the
    # extension bundle's Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_metadata_app_intents_packagedata_bundle_contents_has_framework_defined_intents_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_framework_app_intents",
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
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_framework_app_intents",
        validation_file_name = "ext_with_framework_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_defined_app_intent_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_framework_app_intents",
        validation_file_name = "framework_defined_app_intent_app_intents_validation.txt",
        expected_contents = [
            "FrameworkDefinedHelloWorldIntents",
        ],
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_framework_app_intents_framework_app_intent_dependent_main_aspect_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_framework_app_intents",
        validation_file_name = "framework_app_intent_dependent_main_app_intents_validation.txt",
        expected_contents = [
            "HelloWorldAppIntentsPackage",
        ],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_missing_extensionkit_extension_attribute_test".format(name),
        target_under_test = (
            "//test/starlark_tests/targets_under_test/ios:" +
            "ext_missing_extensionkit_extension_attribute"
        ),
        expected_error = (
            "depends on ExtensionFoundation dependencies, but 'extensionkit_extension' is not " +
            "set to True"
        ),
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_invalid_dep_on_extension_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:objc_invalid_dep_on_extension",
        expected_error = "does not have mandatory providers",
        tags = [name],
    )

    build_test(
        name = "{}_min_os_lower_than_extension_test".format(name),
        targets = [
            "//test/starlark_tests/targets_under_test/ios:app_min_os_lower_than_extension",
        ],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_valid_extension_version_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_w_valid_extension",
        expected_values = {
            "CFBundleVersion": "1.2.3",
            "CFBundleShortVersionString": "1.2.3",
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_exappextensionattributes_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_enhanced_security_extension",
        expected_values = {
            "EXAppExtensionAttributes:EXExtensionPointIdentifier": "com.apple.example.extension-point",
        },
        tags = [name],
    )

    app_extension_plist_generator_multi_cpus_action_test(
        name = "{}_app_extension_plist_generator_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_enhanced_security_extension",
        tags = [name],
    )

    # Test that the validation action in _validation was actually executed during
    # the build and produced the expected conformance typename.
    validation_output_contents_test(
        name = "{}_enhanced_security_extension_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_enhanced_security_extension",
        validation_file_name = "hinted_enhanced_security_extension_extension_foundation_validation.txt",
        expected_contents = [
            "EnhancedSecurityExtension",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_transitive_enhanced_security_extension_validation_execution_contents_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext_with_transitive_enhanced_security_extension",
        validation_file_name = "hinted_enhanced_security_extension_extension_foundation_validation.txt",
        expected_contents = [
            "EnhancedSecurityExtension",
        ],
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_requires_version_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ext",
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
