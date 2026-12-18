load(
    "@build_bazel_rules_swift//swift:swift_library.bzl",
    "swift_library",
)
load("@rules_cc//cc:objc_library.bzl", "objc_library")
load(
    "//apple:ios.bzl",
    "ios_app_clip",
    "ios_application",
    "ios_extension",
    "ios_framework",
    "ios_imessage_extension",
    "ios_static_framework",
    "ios_ui_test",
    "ios_unit_test",
)
load(
    "//apple:resources.bzl",
    "apple_resource_bundle",
    "apple_resource_group",
    "apple_runfiles_data",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)
load(
    "//test/starlark_tests/rules:minimal_unloaded_framework_wrapper.bzl",
    "minimal_unloaded_framework_wrapper",
)

licenses(["notice"])

package(
    default_testonly = 1,
    default_visibility = ["//test/starlark_tests:__subpackages__"],
)

ios_framework(
    name = "framework_requires_manual_loading",
    bundle_id = "com.google.example.ufw.uonly",
    bundle_name = "FwUnloadedOnly",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    resources = [
        "shared_resource.txt",
        "//test/starlark_tests/resources:assets_ios",
        "//test/starlark_tests/resources:localization",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "framework_helper",
    bundle_id = "com.google.example.ufw.helper",
    bundle_name = "FwHelper",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_with_frameworks_fail",
    bundle_id = "com.google.example.ufw.uonly.fw",
    families = ["iphone"],
    frameworks = [":framework_helper"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "app_requires_manual_loading_in_frameworks_fail",
    bundle_id = "com.google.example.ufw.uonly.appfail",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_in_frameworks_fail",
    bundle_id = "com.google.example.ufw.uonly.fwfail",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_extension(
    name = "extension_requires_manual_loading_in_frameworks_fail",
    bundle_id = "com.google.example.ufw.testhost.ext",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_test_host",
    bundle_id = "com.google.example.ufw.testhost",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_unit_test(
    name = "unit_test_requires_manual_loading_in_frameworks_fail",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_test_host",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_requires_manual_loading_in_frameworks_fail",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_test_host",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_app_clip(
    name = "app_clip_requires_manual_loading_in_frameworks_fail",
    bundle_id = "com.google.example.ufw.testhost.clip",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_imessage_extension(
    name = "imessage_extension_requires_manual_loading_in_frameworks_fail",
    app_icons = ["//test/testdata/resources:message_ext_app_icon_ios"],
    bundle_id = "com.google.example.ufw.testhost.MessagesExtension",
    families = ["iphone"],
    frameworks = [":framework_requires_manual_loading"],
    infoplists = [
        "//test/starlark_tests/resources:MessagesExtensionInfo.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_application(
    name = "app_requires_manual_loading_in_resources_fail",
    bundle_id = "com.google.example.ufw.uonly.resfail",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [":framework_requires_manual_loading"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "objc_lib_with_requires_manual_loading_data",
    data = [":framework_requires_manual_loading"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_requires_manual_loading_in_objc_data_fail",
    bundle_id = "com.google.example.ufw.uonly.datafail",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_requires_manual_loading_data",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

minimal_unloaded_framework_wrapper(
    name = "requires_manual_loading_framework_wrapper_without_framework_bundle_info",
    tags = common.fixture_tags,
    target = ":framework_requires_manual_loading",
)

ios_static_framework(
    name = "static_framework_requires_manual_loading_wrapper_in_resources_fail",
    bundle_name = "StaticFrameworkWrapperResourcesFail",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [":requires_manual_loading_framework_wrapper_without_framework_bundle_info"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_with_provisioning_profile_fail",
    bundle_id = "com.google.example.ufw.uonly.profile",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    requires_manual_loading = True,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_with_nested_runtime_framework_fail",
    bundle_id = "com.google.example.ufw.uonly.nestedrt",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
        "//test/starlark_tests/targets_under_test/ios:objc_lib_with_ios_framework",
    ],
)

apple_runfiles_data(
    name = "unloaded_framework_requires_manual_loading_runfiles",
    srcs = ["shared_resource.txt"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_requires_manual_loading_runfiles",
    data = [":unloaded_framework_requires_manual_loading_runfiles"],
    tags = common.fixture_tags,
)

ios_framework(
    name = "framework_requires_manual_loading_with_runfiles_fail",
    bundle_id = "com.google.example.ufw.uonly.runfiles",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_requires_manual_loading_runfiles",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_with_app_intents_fail",
    bundle_id = "com.google.example.ufw.uonly.appintents",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_app_intent",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

swift_library(
    name = "swift_lib_with_requires_manual_loading_data",
    srcs = ["UnloadedOnlyDataLib.swift"],
    data = [":framework_requires_manual_loading"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_requires_manual_loading_in_swift_data_fail",
    bundle_id = "com.google.example.ufw.uonly.swiftdatafail",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":swift_lib_with_requires_manual_loading_data",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_group(
    name = "resource_group_with_requires_manual_loading",
    resources = [":framework_requires_manual_loading"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_requires_manual_loading_in_resource_group_fail",
    bundle_id = "com.google.example.ufw.uonly.rgfail",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [":resource_group_with_requires_manual_loading"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_bundle(
    name = "resource_bundle_with_requires_manual_loading",
    resources = [":framework_requires_manual_loading"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_requires_manual_loading_in_resource_bundle_fail",
    bundle_id = "com.google.example.ufw.uonly.rbfail",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [":resource_bundle_with_requires_manual_loading"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "framework_requires_manual_loading_with_app_icon_fail",
    bundle_id = "com.google.example.ufw.uonly.appicon",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    requires_manual_loading = True,
    resources = [
        "//test/starlark_tests/resources:app_icons_ios",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)
