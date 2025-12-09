load("@rules_cc//cc:objc_library.bzl", "objc_library")
load(
    "//apple:watchos.bzl",
    "watchos_application",
    "watchos_extension",
    "watchos_framework",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)

licenses(["notice"])

package(
    default_testonly = True,
    default_visibility = ["//test/starlark_tests:__subpackages__"],
)

watchos_framework(
    name = "fmwk",
    bundle_id = "com.google.example.framework",
    extension_safe = True,
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
        "//test/starlark_tests/resources:Another.plist",
    ],
    minimum_os_version = common.min_os_watchos.requires_single_target_app,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib_with_transitive_resources",
    ],
)

watchos_framework(
    name = "fmwk_with_no_version",
    bundle_id = "com.google.example.framework",
    infoplists = [
        "//test/starlark_tests/resources:Info-noversion.plist",
    ],
    minimum_os_version = common.min_os_watchos.requires_single_target_app,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

watchos_application(
    name = "app_with_framework_app_intents",
    bundle_id = "com.google.example",
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

watchos_application(
    name = "app_with_no_exclusive_framework_app_intents",
    bundle_id = "com.google.example",
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

watchos_application(
    name = "app_with_load_deferred_framework_app_intents",
    bundle_id = "com.google.example",
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":load_deferred_framework_app_intents",
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

objc_library(
    name = "load_deferred_framework_app_intents",
    data = [":framework_with_app_intents"],
)

watchos_extension(
    name = "ext_with_framework_app_intents",
    application_extension = True,
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

watchos_application(
    name = "app_with_ext_and_framework_app_intents",
    bundle_id = "com.google.example",
    extensions = [":ext_with_framework_app_intents"],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

watchos_framework(
    name = "framework_with_app_intents",
    bundle_id = "com.google.example.framework",
    extension_safe = True,
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

watchos_application(
    name = "app_with_multi_module_framework_app_intents",
    bundle_id = "com.google.example",
    frameworks = [":framework_with_multi_module_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main_with_dependency",
        "//test/starlark_tests/resources:framework_defined_app_intent_with_dependency",
    ],
)

watchos_framework(
    name = "framework_with_multi_module_app_intents",
    bundle_id = "com.google.example.framework",
    extension_safe = True,
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent_with_dependency",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

watchos_application(
    name = "app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
    bundle_id = "com.google.example",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_watchos.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)
