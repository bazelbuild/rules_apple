# Copyright 2022 The Bazel Authors. All rights reserved.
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

"""apple_dynamic_xcframework_import Starlark tests."""

load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_arm64e_target_test",
    "analysis_failure_message_with_tree_artifact_outputs_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "make_analysis_target_actions_test",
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

visibility("private")

analysis_ios_sim_target_actions_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:apple_platform_type": "ios",
        "//command_line_option:cpu": "ios_sim_arm64",
        "//command_line_option:platforms": ["//buildenv/platforms/apple/simulator:ios_arm64"],
    },
)

def apple_dynamic_xcframework_import_test_suite(name):
    """Test suite for apple_dynamic_xcframework_import.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Verify ios_application bundles Framework files from imported XCFramework.
    archive_contents_test(
        name = "{}_contains_imported_xcframework_framework_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Headers/",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Modules/",
        ],
        binary_test_file = "$BINARY",
        macho_load_commands_contain = [
            "name @rpath/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers (offset 24)",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_contains_imported_xcframework_framework_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_objc_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Headers/",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/Modules/",
            "$BUNDLE_ROOT/Frameworks/libswiftCore.dylib",  # Only required for iOS before 15.0.
        ],
        binary_test_file = "$BINARY",
        macho_load_commands_contain = [
            "name @rpath/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers (offset 24)",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_contains_imported_swift_xcframework_framework_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Headers/",
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Modules/",
        ],
        binary_test_file = "$BINARY",
        macho_load_commands_contain = [
            "name @rpath/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader (offset 24)",
        ],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_contains_imported_swift_xcframework_framework_files".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_swift_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Headers/",
            "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Modules/",
        ],
        binary_test_file = "$BINARY",
        macho_load_commands_contain = [
            "name @rpath/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader (offset 24)",
        ],
        tags = [name],
    )

    analysis_ios_sim_target_actions_test(
        name = "{}_compiles_public_swiftinterface_by_default_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_imported_swift_dynamic_xcframework",
        target_mnemonic = "SwiftCompileModuleInterface",
        expected_argv = ["arm64.swiftinterface"],
        tags = [name],
    )
    analysis_ios_sim_target_actions_test(
        name = "{}_prefers_package_swiftinterface_when_imported_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_imported_swift_dynamic_xcframework_with_package_swiftinterface",
        target_mnemonic = "SwiftCompileModuleInterface",
        expected_argv = ["arm64.package.swiftinterface"],
        tags = [name],
    )

    # Verify that if xcframework_files is set and the input is an unsigned XCFramework, the
    # signatures plist is not written out.
    archive_contents_test(
        name = "{}_with_unsigned_xcframework_bundles_signatures_xml_plist".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64", "arm64e"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        not_contains = [
            "$ARCHIVE_ROOT/Signatures/generated_dynamic_xcframework_with_headers.xcframework-ios.signature",
        ],
        tags = [name],
    )

    # Verify the correct XCFramework library was bundled and sliced for the required architecture.
    binary_contents_test(
        name = "{}_xcframework_binary_file_info_test_x86_64".format(name),
        build_type = "simulator",
        cpus = {"ios_multi_cpus": ["x86_64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_contains_file_info = ["Mach-O 64-bit dynamically linked shared library x86_64"],
        tags = [name],
    )
    binary_contents_test(
        name = "{}_xcframework_binary_file_info_test_arm64".format(name),
        build_type = "simulator",
        cpus = {"ios_multi_cpus": ["sim_arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_contains_file_info = ["Mach-O 64-bit dynamically linked shared library arm64"],
        tags = [name],
    )
    binary_contents_test(
        name = "{}_xcframework_binary_file_info_test_arm64_device".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_contains_file_info = ["Mach-O 64-bit dynamically linked shared library arm64"],
        tags = [name],
    )
    binary_contents_test(
        name = "{}_xcframework_binary_file_info_test_universal".format(name),
        build_type = "simulator",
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
    binary_contents_test(
        name = "{}_xcframework_swift_binary_file_info_test_universal".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader",
        binary_contains_file_info = ["Mach-O 64-bit dynamically linked shared library arm64"],
        tags = [name],
    )

    # Verify bundled frameworks from imported XCFrameworks are codesigned.
    apple_verification_test(
        name = "{}_imported_xcframework_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )
    apple_verification_test(
        name = "{}_imported_swift_xcframework_codesign_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verify ios_application links correct XCFramework library for arm64* architectures.
    archive_contents_test(
        name = "{}_links_ios_arm64_macho_load_cmd_for_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_test_architecture = "arm64",
        cpus = {"ios_multi_cpus": ["sim_arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_ios_arm64_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_ios_arm64e_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64e"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    # Verify watchos_application links correct XCFramework library for arm64* architectures.
    archive_contents_test(
        name = "{}_links_watchos_arm64_macho_load_cmd_for_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_watchos_xcframework.framework/generated_dynamic_watchos_xcframework",
        binary_test_architecture = "arm64",
        cpus = {"watchos_cpus": ["sim_arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_watchos_arm64_32_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_watchos_xcframework.framework/generated_dynamic_watchos_xcframework",
        binary_test_architecture = "arm64_32",
        cpus = {"watchos_cpus": ["arm64_32"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOS"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_links_watchos_arm64_macho_load_cmd_for_multiplatform_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_multiplatform_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_multiplatform_dynamic_xcframework.framework/generated_multiplatform_dynamic_xcframework",
        binary_test_architecture = "arm64",
        cpus = {"watchos_cpus": ["sim_arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_watchos_arm64_32_macho_load_cmd_for_multiplatform_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_multiplatform_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_multiplatform_dynamic_xcframework.framework/generated_multiplatform_dynamic_xcframework",
        binary_test_architecture = "arm64_32",
        cpus = {"watchos_cpus": ["arm64_32"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_watchos_arm64_macho_load_cmd_for_multiplatform_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_multiplatform_xcframework",
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_multiplatform_dynamic_xcframework.framework/generated_multiplatform_dynamic_xcframework",
        binary_test_architecture = "arm64",
        cpus = {"watchos_cpus": ["arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOS"],
        tags = [name],
    )

    # Verify tvos_application bundles XCFramework library for device and simulator architectures.
    archive_contents_test(
        name = "{}_bundles_imported_tvos_xcframework_to_application_device_build".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_dynamic_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        ],
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_tvos_xcframework_to_application_simulator_arm64_build".format(name),
        build_type = "simulator",
        cpus = {"tvos_cpus": ["sim_arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_dynamic_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        ],
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_tvos_xcframework_to_application_simulator_x86_64_build".format(name),
        build_type = "simulator",
        cpus = {"tvos_cpus": ["x86_64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_dynamic_xcframework",
        contains = [
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/Info.plist",
            "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        ],
        binary_test_file = "$BUNDLE_ROOT/Frameworks/generated_dynamic_tvos_xcframework.framework/generated_dynamic_tvos_xcframework",
        binary_test_architecture = "x86_64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOSSIMULATOR"],
        tags = [name],
    )

    # Verify macos_application links XCFramework library for device and simulator architectures.
    archive_contents_test(
        name = "{}_bundles_imported_macos_xcframework_to_application_x86_64_build".format(name),
        build_type = "device",
        cpus = {"macos_cpus": ["x86_64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "x86_64",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_macos_xcframework_to_application_arm64_build".format(name),
        build_type = "device",
        cpus = {"macos_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_macos_xcframework_to_application_arm64e_build".format(name),
        build_type = "simulator",
        cpus = {"macos_cpus": ["arm64e"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    # Verify importing static library XCFrameworks with the dynamic XCFramework rule fails.
    analysis_failure_message_test(
        name = "{}_fails_importing_xcframework_with_static_xcframework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mismatched_xcframework_import",
        expected_error = "Error: Importing XCFrameworks with dynamic libraries, specifically \".dylib\" files rather than \".framework\" files, is not supported by the apple_dynamic_xcframework_import rule.",
        tags = [name],
    )

    # Verify macos_application links XCFramework versioned framework for device and simulator
    # architectures.
    archive_contents_test(
        name = "{}_bundles_imported_macos_versioned_xcframework_to_application_x86_64_build".format(name),
        build_type = "device",
        cpus = {"macos_cpus": ["x86_64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "x86_64",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_macos_versioned_xcframework_to_application_arm64_build".format(name),
        build_type = "device",
        cpus = {"macos_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "arm64",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_bundles_imported_macos_versioned_xcframework_to_application_arm64e_build".format(name),
        build_type = "simulator",
        cpus = {"macos_cpus": ["arm64e"]},
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        binary_test_file = "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        binary_test_architecture = "arm64e",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    # Verify importing Dynamic Framework XCFrameworks with versioned frameworks and tree artifacts
    # requires disabling legacy signing.
    analysis_failure_message_with_tree_artifact_outputs_test(
        name = "{}_fails_with_versioned_frameworks_and_tree_artifact_outputs_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        expected_error = (
            "Error: \"imported_dynamic_versioned_xcframework\" does not support versioned " +
            "frameworks with the bundle outputs feature/build setting without disabling legacy " +
            "signing."
        ),
        tags = [name],
    )

    analysis_failure_message_with_arm64e_target_test(
        name = "{}_secure_features_app_fails_importing_xcframework_with_no_expected_secure_features_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:secure_features_app_with_imported_dynamic_xcframework_and_no_expected_secure_features",
        expected_error = """The precompiled artifact at `//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework_with_missing_expected_secure_features` was expected to be compatible with the following secure features requested from the build, but they were not indicated as supported by the target's `expected_secure_features` attribute:
- cpp_typed_allocator_support

Please contact the owner of this target to supply a precompiled artifact (likely a framework or XCFramework) that is built with the required Enhanced Security features enabled, and update the "expected_secure_features" attribute to match.""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_secure_features_app_fails_importing_xcframework_with_mismatched_secure_features_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:secure_features_app_with_imported_dynamic_xcframework_and_mismatched_secure_features",
        expected_error = """The precompiled artifact at `//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework` was expected to be compatible with the following secure features requested from the build, but they were not indicated as supported by the target's `expected_secure_features` attribute:
- trivial_auto_var_init

Please contact the owner of this target to supply a precompiled artifact (likely a framework or XCFramework) that is built with the required Enhanced Security features enabled, and update the "expected_secure_features" attribute to match.""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_app_fails_importing_xcframework_with_unsupported_expected_secure_features_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_dynamic_xcframework_and_unsupported_expected_secure_features",
        expected_error = """Unsupported expected_secure_features declared at `//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework_with_unsupported_expected_secure_features`:
["pointer_authentication"]

Please remove these from this target's "expected_secure_features" attribute.

The full list of supported expected_secure_features is:
["apple.additional_runtime_platform_restrictions", "apple.adopt_guard_objects", "apple.enable_enhanced_security", "apple.read_only_platform_memory", "c_bounds_safety", "c_typed_allocator_support", "cpp_bounds_safe_buffers", "cpp_typed_allocator_support", "libcxx_hardened_mode", "security_compiler_warnings", "trivial_auto_var_init", "typed_allocator_support", "warn_unsafe_buffer_usage"]""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_app_fails_importing_xcframework_with_checked_allocations_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_dynamic_xcframework_and_checked_allocations",
        expected_error = """
Hardware Memory Tagging (ARM MTE) secure_features ["apple.checked_allocations"] are process-level \
entitlements and cannot be set in `expected_secure_features` on precompiled import \
`//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework_with_checked_allocations`.

Remove them from `expected_secure_features` and set them on the consuming application or \
extension target instead.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_app_fails_importing_xcframework_with_cpa_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_dynamic_xcframework_and_cpa",
        expected_error = """
Checked Pointer Arithmetic secure_features \
["apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"] are process-level \
entitlements and cannot be set in `expected_secure_features` on precompiled import \
`//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework_with_cpa`.

Remove them from `expected_secure_features` and set them on the consuming application or \
extension target instead.
""",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_imported_unversioned_xcframework_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_unversioned_xcframework",
        expected_error = "Error: The contents of macOS frameworks must be defined within a Versions/A directory.",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_with_conflicting_imported_dynamic_xcframeworks_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_conflicting_imported_dynamic_xcframeworks",
        expected_error = """
Error: Expected to find only one framework path when bundling the imported framework \
generated_dynamic_xcframework_with_headers.framework for \
app_with_conflicting_imported_dynamic_xcframeworks, but found multiple framework paths instead:

- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework
- third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/ios/second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework

Each bundled framework must come from a single framework path. Check that your target does not \
depend on multiple imported framework targets that provide \
generated_dynamic_xcframework_with_headers.framework, or a single imported framework target that \
imports files from multiple generated_dynamic_xcframework_with_headers.framework directories.
""",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
