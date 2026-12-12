load(
    "//apple:visionos.bzl",
    "visionos_application",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)

licenses(["notice"])

package(
    default_testonly = 1,
    default_visibility = ["//test/starlark_tests:__subpackages__"],
)

visionos_application(
    name = "app_minimal",
    bundle_id = "com.google.example",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

visionos_application(
    name = "app",
    app_icons = ["//test/starlark_tests/resources:VisionAppIcon.xcassets"],
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:localization",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:empty_strings_file_lib",
        "//test/starlark_tests/resources:nested_bundle_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

visionos_application(
    name = "swift_app",
    app_icons = ["//test/starlark_tests/resources:VisionAppIcon.xcassets"],
    bundle_id = "com.google.example",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

visionos_application(
    name = "app_with_app_intents",
    bundle_id = "com.google.example",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_app_intent",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

visionos_application(
    name = "app_checked_allocations",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_soft_mode",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

visionos_application(
    name = "app_checked_allocations_cpa",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_visionos.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
        "apple.checked_allocations_soft_mode",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)
