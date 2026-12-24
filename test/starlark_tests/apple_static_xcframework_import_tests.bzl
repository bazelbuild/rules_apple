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

"""apple_static_xcframework_import Starlark tests."""

load(
    "//apple:ios.bzl",
    "ios_build_test",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//test/starlark_tests/rules:action_inputs_test.bzl",
    "make_action_inputs_test_rule",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_contains_xcframework_processor_action_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    ":common.bzl",
    "common",
)

_action_inputs_with_ios_x86_64_import_via_swiftinterface_platform_test = make_action_inputs_test_rule({
    "//command_line_option:features": [
        "apple._import_framework_via_swiftinterface",
    ],
    "//command_line_option:platforms": str(Label("@apple_support//platforms:ios_x86_64")),
})

def apple_static_xcframework_import_test_suite(name):
    """Test suite for apple_static_xcframework_import.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Verify the dependent app target successfully builds
    archive_contents_test(
        name = "{}_swift_multi_level_static_xcframework".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_swift_multi_level_static_xcframework",
        contains = ["$ARCHIVE_ROOT/Payload"],
        build_type = "simulator",
        tags = [name],
    )

    _action_inputs_with_ios_x86_64_import_via_swiftinterface_platform_test(
        name = "{}_compiles_module_from_swiftinterface".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_imported_swift_static_xcframework",
        mnemonic = "SwiftCompileModuleInterface",
        expected_inputs = [
            "generated_swift_static_xcframework.xcframework/ios-x86_64-simulator/generated_swift_static_xcframework.swiftmodule/x86_64.swiftinterface",
            "generated_swift_static_xcframework.xcframework/ios-x86_64-simulator/generated_swift_static_xcframework.swiftmodule/x86_64.private.swiftinterface",
        ],
        tags = [name],
    )

    # Verify ios_application with XCFramework with static library dependency contains symbols and
    # does not bundle anything under Frameworks/
    archive_contents_test(
        name = "{}_ios_application_with_imported_static_xcframework_includes_symbols".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        not_contains = ["$BUNDLE_ROOT/Frameworks/"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_ios_application_with_imported_static_xcframework_includes_symbols_device".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        not_contains = ["$BUNDLE_ROOT/Frameworks/"],
        tags = [name],
    )

    # Verify ios_application with XCFramework with Swift static library dependency contains
    # Objective-C symbols, doesn't bundle XCFramework, and does bundle Swift standard libraries.
    archive_contents_test(
        name = "{}_swift_ios_application_with_imported_static_xcframework_includes_symbols".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        not_contains = ["$BUNDLE_ROOT/Frameworks/generated_static_xcframework_with_headers"],
        tags = [name],
    )

    # Verifies that Swift can import an Objective-C static XCFramework even
    # when the bundle does not ship a module.modulemap and rules_swift must
    # synthesize the module from the imported headers.
    ios_build_test(
        name = "{}_swift_imported_static_xcframework_without_modulemap_build_test".format(name),
        minimum_os_version = common.min_os_ios.baseline,
        targets = ["//test/starlark_tests/targets_under_test/ios:static_xcframework_without_modulemap_depending_swift_lib"],
        tags = [name],
    )

    # Verify ios_application with an imported XCFramework that has a Swift static library
    # contains symbols visible to Objective-C, and bundles Swift standard libraries.
    archive_contents_test(
        name = "{}_swift_with_imported_static_fmwk_contains_symbols_and_bundles_swift_std_libraries".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC34generated_swift_static_xcframework11SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_with_imported_swift_static_fmwk_contains_symbols_and_bundles_swift_std_libraries".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_swift_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC34generated_swift_static_xcframework11SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        tags = [name],
    )

    # Verify Swift standard libraries are bundled for an imported XCFramework that has a Swift
    # static library containing no module interface files (.swiftmodule directory) and where the
    # import rule sets `has_swift` = True.
    archive_contents_test(
        name = "{}_swift_with_no_module_interface_files_and_has_swift_attr_enabled_bundles_swift_std_libraries".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_swift_xcframework_with_static_library_without_swiftmodule",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC34generated_swift_static_xcframework11SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        tags = [name],
    )

    # Verify ios_application links correct XCFramework library between simulator and device builds.
    archive_contents_test(
        name = "{}_links_ios_arm64_macho_load_cmd_for_simulator_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        cpus = {"ios_multi_cpus": ["sim_arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_ios_arm64_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_architecture = "arm64",
        binary_test_file = "$BINARY",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_ios_arm64e_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        cpus = {"ios_multi_cpus": ["arm64e"]},
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_architecture = "arm64e",
        binary_test_file = "$BINARY",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOS"],
        tags = [name],
    )

    # Verify watchos_application links correct XCFramework library for arm64* architectures.
    archive_contents_test(
        name = "{}_links_watchos_arm64_macho_load_cmd_for_simulator_test".format(name),
        build_type = "simulator",
        cpus = {"watchos_cpus": ["arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_static_xcframework",
        not_contains = ["$BUNDLE_ROOT/Frameworks"],
        binary_test_file = "$BUNDLE_ROOT/app_with_imported_static_xcframework",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOSSIMULATOR"],
    )
    archive_contents_test(
        name = "{}_links_watchos_arm64_32_macho_load_cmd_for_device_test".format(name),
        build_type = "device",
        cpus = {"watchos_cpus": ["arm64_32"]},
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_with_imported_static_xcframework",
        not_contains = ["$BUNDLE_ROOT/Frameworks"],
        binary_test_file = "$BUNDLE_ROOT/app_with_imported_static_xcframework",
        binary_test_architecture = "arm64_32",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform WATCHOS"],
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
    )

    # Verify tvos_application links XCFramework library for device and simulator architectures.
    archive_contents_test(
        name = "{}_links_imported_tvos_xcframework_to_application_device_build".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_static_xcframework",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOS"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_imported_tvos_xcframework_to_application_simulator_arm64_build".format(name),
        build_type = "simulator",
        cpus = {"tvos_cpus": ["sim_arm64"]},
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_static_xcframework",
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOSSIMULATOR"],
        tags = [name],
    )
    archive_contents_test(
        name = "{}_links_imported_tvos_xcframework_to_application_simulator_x86_64_build".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_imported_static_xcframework",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform TVOSSIMULATOR"],
        tags = [name],
    )

    # Verify ios_application bundles Framework files when using xcframework_processor_tool.
    archive_contents_test(
        name = "{}_ios_application_with_imported_static_xcframework_includes_symbols_with_xcframework_import_tool".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_imported_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "-[SharedClass doSomethingShared]",
            "_OBJC_CLASS_$_SharedClass",
        ],
        not_contains = ["$BUNDLE_ROOT/Frameworks/"],
        build_settings = {
            build_settings_labels.parse_xcframework_info_plist: "True",
        },
        tags = [name],
    )
    archive_contents_test(
        name = "{}_swift_with_imported_swift_static_fmwk_contains_symbols_and_bundles_swift_std_libraries_with_xcframework_import_tool".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:swift_app_with_imported_swift_xcframework_with_static_library",
        binary_test_file = "$BINARY",
        binary_test_architecture = "x86_64",
        binary_contains_symbols = [
            "_OBJC_CLASS_$__TtC34generated_swift_static_xcframework11SharedClass",
        ],
        contains = ["$BUNDLE_ROOT/Frameworks/libswiftCore.dylib"],
        build_settings = {
            build_settings_labels.parse_xcframework_info_plist: "True",
        },
        tags = [name],
    )

    # Verify XCFramework processor tool action is registered via build setting.
    analysis_contains_xcframework_processor_action_test(
        name = "{}_ios_application_with_imported_static_xcframework_registers_action_with_xcframework_import_tool".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_imported_static_xcframework",
        target_mnemonic = "ProcessXCFrameworkFiles",
        tags = [name],
    )

    # Verify Static Framework XCFrameworks are embedded like Xcode: without headers, modules or the
    # static binary, with an empty dylib for the app's minimum OS version that the app doesn't link.
    ios_fw = "$BUNDLE_ROOT/Frameworks/generated_static_framework_xcframework_with_resources.framework"
    ios_fw_binary = ios_fw + "/generated_static_framework_xcframework_with_resources"
    ios_app = "//test/starlark_tests/targets_under_test/ios:app_with_imported_static_framework_xcframework"
    ios_fw_contents = [
        ios_fw + "/Info.plist",
        ios_fw + "/PrivacyInfo.xcprivacy",
        ios_fw + "/generated_static_framework_xcframework_with_resources.bundle/Info.plist",
        ios_fw_binary,
    ]
    for build_type, arch, platform, test_name in [
        ("simulator", "x86_64", "IOSSIMULATOR", "ios_x86_64_macho_load_cmd_for_simulator_test"),
        ("device", "arm64", "IOS", "ios_arm64_macho_load_cmd_for_device_test"),
    ]:
        archive_contents_test(
            name = "{}_framework_dependent_app_does_not_link_{}".format(name, test_name),
            build_type = build_type,
            target_under_test = ios_app,
            binary_test_file = "$BINARY",
            binary_test_architecture = arch,
            cpus = {"ios_multi_cpus": [arch]},
            macho_load_commands_not_contain = [
                "name @rpath/generated_static_framework_xcframework_with_resources.framework/generated_static_framework_xcframework_with_resources",
            ],
            tags = [name],
        )
        archive_contents_test(
            name = "{}_framework_links_{}".format(name, test_name),
            build_type = build_type,
            target_under_test = ios_app,
            binary_test_file = ios_fw_binary,
            binary_test_architecture = arch,
            cpus = {"ios_multi_cpus": [arch]},
            contains = ios_fw_contents,
            not_contains = [
                ios_fw + "/Headers/",
                ios_fw + "/Modules/",
                "$BUNDLE_ROOT/generated_static_framework_xcframework_with_resources.bundle/Info.plist",
            ],
            macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.nplus1, "platform " + platform],
            tags = [name],
        )

    # Verify the empty dylib contains every architecture of a multi-architecture simulator build.
    archive_contents_test(
        name = "{}_framework_empty_dylib_contains_all_simulator_architectures_test".format(name),
        build_type = "simulator",
        target_under_test = ios_app,
        binary_test_file = ios_fw_binary,
        binary_test_architecture = "arm64",
        cpus = {"ios_multi_cpus": ["x86_64", "sim_arm64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform IOSSIMULATOR"],
        tags = [name],
    )

    # Verify the empty dylib is built for the app's minimum OS version when only an extension with
    # a different minimum OS version links the Static Framework XCFramework.
    archive_contents_test(
        name = "{}_framework_empty_dylib_uses_app_minimum_os_version_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_ext_with_imported_static_framework_xcframework",
        binary_test_file = ios_fw_binary,
        binary_test_architecture = "x86_64",
        cpus = {"ios_multi_cpus": ["x86_64"]},
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_ios.nplus1, "platform IOSSIMULATOR"],
        tags = [name],
    )

    # Verify Static Framework XCFrameworks are embedded when using xcframework_processor_tool.
    archive_contents_test(
        name = "{}_framework_bundles_resources_with_xcframework_import_tool_test".format(name),
        build_type = "simulator",
        target_under_test = ios_app,
        cpus = {"ios_multi_cpus": ["x86_64"]},
        contains = ios_fw_contents,
        not_contains = [
            ios_fw + "/Headers/",
            ios_fw + "/Modules/",
        ],
        build_settings = {
            build_settings_labels.parse_xcframework_info_plist: "True",
        },
        tags = [name],
    )

    # Verify macos_application embeds versioned Static Framework XCFrameworks.
    macos_fw = "$CONTENT_ROOT/Frameworks/generated_static_versioned_framework_xcframework.framework"
    for arch in ["x86_64", "arm64"]:
        archive_contents_test(
            name = "{}_bundles_imported_macos_versioned_framework_xcframework_to_application_{}_build".format(name, arch),
            build_type = "device",
            cpus = {"macos_cpus": [arch]},
            target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_static_versioned_framework_xcframework",
            binary_test_file = macos_fw + "/Versions/A/generated_static_versioned_framework_xcframework",
            binary_test_architecture = arch,
            contains = [
                macos_fw + "/Resources/Info.plist",
                macos_fw + "/Resources/PrivacyInfo.xcprivacy",
                macos_fw + "/generated_static_versioned_framework_xcframework",
                macos_fw + "/Versions/A/Resources/Info.plist",
                macos_fw + "/Versions/A/Resources/PrivacyInfo.xcprivacy",
                macos_fw + "/Versions/A/generated_static_versioned_framework_xcframework",
                macos_fw + "/Versions/Current/Resources/Info.plist",
                macos_fw + "/Versions/Current/generated_static_versioned_framework_xcframework",
            ],
            not_contains = [
                macos_fw + "/Headers/",
                macos_fw + "/Modules/",
                macos_fw + "/Versions/B/",
            ],
            macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "minos " + common.min_os_macos.arm64_support, "platform MACOS"],
            tags = [name],
        )

    # Verify Static Framework XCFrameworks with a versioned iOS slice (malformed, like opencv2) are
    # not embedded: embedding them would break code signing because the symlink structure is absent.
    ios_versioned_app = "//test/starlark_tests/targets_under_test/ios:app_with_imported_static_versioned_ios_framework_xcframework"
    ios_versioned_fw_path = "$BUNDLE_ROOT/Frameworks/generated_static_versioned_ios_framework_xcframework.framework"
    archive_contents_test(
        name = "{}_versioned_ios_framework_xcframework_not_embedded_test".format(name),
        build_type = "simulator",
        target_under_test = ios_versioned_app,
        cpus = {"ios_multi_cpus": ["x86_64"]},
        not_contains = [ios_versioned_fw_path + "/"],
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
