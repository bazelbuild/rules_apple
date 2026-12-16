# Internal implementation details of the Apple rules.

load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load(
    ":environment_plist.bzl",
    "environment_plist",
)

bzl_library(
    name = "apple_framework_import",
    srcs = ["apple_framework_import.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":cc_toolchain_info_support",
        ":features_support",
        ":framework_import_support",
        ":providers",
        ":resources",
        ":rule_attrs",
        ":secure_features_support",
        "//apple:utils",
        "//apple/build_settings",
        "//apple/internal/aspects:swift_usage_aspect",
        "@bazel_skylib//lib:paths",
        "@bazel_skylib//rules:common_settings",
        "@bazel_tools//tools/cpp:toolchain_utils_bzl",
        "@build_bazel_rules_swift//swift:swift_clang_module_aspect",
        "@build_bazel_rules_swift//swift:swift_common",
        "@rules_cc//cc:build_settings",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "apple_universal_binary",
    srcs = ["apple_universal_binary.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_universal_binary_transition",
        ":providers",
        ":secure_features_support",
        ":transition_support",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:lipo",
        "@build_bazel_apple_support//xcode:providers",
    ],
)

bzl_library(
    name = "apple_universal_binary_transition",
    srcs = ["apple_universal_binary_transition.bzl"],
    visibility = ["//visibility:private"],
    deps = [":base_transition_support"],
)

bzl_library(
    name = "apple_product_type",
    srcs = ["apple_product_type.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test/starlark_tests:__subpackages__",
    ],
)

bzl_library(
    name = "apple_xcframework_import",
    srcs = ["apple_xcframework_import.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":cc_toolchain_info_support",
        ":features_support",
        ":framework_import_support",
        ":intermediates",
        ":providers",
        ":rule_attrs",
        ":secure_features_support",
        ":shared_environment",
        "//apple/internal/aspects:swift_usage_aspect",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:bundle_paths",
        "@bazel_skylib//lib:paths",
        "@bazel_tools//tools/cpp:toolchain_utils",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//xcode:providers",
        "@build_bazel_rules_swift//swift:swift_clang_module_aspect",
        "@build_bazel_rules_swift//swift:swift_common",
        "@rules_cc//cc:build_settings",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "base_transition_support",
    srcs = ["base_transition_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":secure_features_support",
        "//apple/build_settings",
    ],
)

bzl_library(
    name = "bundle_package_type",
    srcs = ["bundle_package_type.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
)

bzl_library(
    name = "bundling_support",
    srcs = ["bundling_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":intermediates",
        ":providers",
        ":shared_environment",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "capabilities_rules",
    srcs = ["capabilities_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":bundling_support",
        ":providers",
    ],
)

bzl_library(
    name = "cc_info_support",
    srcs = ["cc_info_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = ["@rules_cc//cc/common"],
)

bzl_library(
    name = "cc_toolchain_info_support",
    srcs = ["cc_toolchain_info_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
)

bzl_library(
    name = "clang_modulemap_support",
    srcs = ["clang_modulemap_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":intermediates",
    ],
)

bzl_library(
    name = "codesigning_support",
    srcs = ["codesigning_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_product_type",
        ":features_support",
        ":intermediates",
        ":rule_support",
        ":shared_environment",
        "//apple/internal/utils:defines",
        "@bazel_skylib//lib:paths",
        "@bazel_skylib//lib:shell",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "compilation_support",
    srcs = ["compilation_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":outputs",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "coverage_support",
    srcs = ["coverage_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":providers",
    ],
)

bzl_library(
    name = "entitlements_support",
    srcs = ["entitlements_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        ":apple_product_type",
        ":bundling_support",
        ":features_support",
        ":resource_actions",
        ":secure_features_support",
        ":shared_environment",
        "//apple:common",
        "//apple/internal/utils:defines",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "environment_plist",
    srcs = ["environment_plist.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":platform_support",
        ":rule_attrs",
        ":shared_environment",
        "//apple/internal/toolchains:apple_toolchains",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//xcode:providers",
    ],
)

bzl_library(
    name = "features_support",
    srcs = ["features_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        "//apple/internal/utils:package_specs",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "framework_import_support",
    srcs = ["framework_import_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":providers",
        "//apple:utils",
        "//apple/internal/utils:files",
        "@bazel_skylib//lib:paths",
        "@build_bazel_rules_swift//swift:providers",
        "@build_bazel_rules_swift//swift:swift_common",
        "@build_bazel_rules_swift//swift:swift_interop_info",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "infoplist_support",
    srcs = ["infoplist_support.bzl"],
    visibility = ["//apple:__subpackages__"],
    deps = [
        ":resources",
        "//apple/internal/providers:app_extension_point_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/resource_actions:exutil",
        "//apple/internal/utils:targets",
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "intermediates",
    srcs = ["intermediates.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "ios_rules",
    srcs = ["ios_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":cc_info_support",
        ":codesigning_support",
        ":entitlements_support",
        ":features_support",
        ":infoplist_support",
        ":linking_support",
        ":location_enum",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":run_support",
        ":secure_features_support",
        ":swift_support",
        ":transition_support",
        "//apple/internal/aspects:framework_provider_aspect",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_const_values_aspect",
        "//apple/internal/aspects:swift_generated_header_aspect",
        "//apple/internal/providers:app_extension_point_info",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:apple_resource_validation_info",
        "//apple/internal/providers:embeddable_info",
        "//apple/internal/providers:embedded_codesigning_dossier_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/providers:swift_dylibs_info",
        "//apple/internal/providers:swift_generated_header_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:targets",
        "@bazel_skylib//lib:collections",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@build_bazel_rules_swift//swift:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "linking_support",
    srcs = [
        "linking_support.bzl",
    ],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_product_type",
        ":compilation_support",
        ":entitlements_support",
        ":intermediates",
        ":outputs",
        ":providers",
        ":secure_features_support",
        "//apple/internal/providers:apple_dynamic_framework_info",
        "//apple/internal/providers:apple_linked_images_info",
        "//apple/internal/toolchains:apple_toolchains",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:lipo",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@rules_cc//cc/common",
        "@rules_cc//cc/private/rules_impl:objc_compilation_support_bzl",
    ],
)

bzl_library(
    name = "location_enum",
    srcs = ["location_enum.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
)

bzl_library(
    name = "macos_rules",
    srcs = ["macos_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":codesigning_support",
        ":entitlements_support",
        ":features_support",
        ":infoplist_support",
        ":intermediates",
        ":linking_support",
        ":location_enum",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resource_actions",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":run_support",
        ":secure_features_support",
        ":shared_environment",
        ":swift_support",
        ":transition_support",
        "//apple/internal/aspects:framework_provider_aspect",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_const_values_aspect",
        "//apple/internal/providers:app_extension_point_info",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:apple_resource_validation_info",
        "//apple/internal/providers:embeddable_info",
        "//apple/internal/providers:embedded_codesigning_dossier_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/providers:swift_dylibs_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:clang_rt_dylibs",
        "//apple/internal/utils:targets",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "order_file",
    srcs = ["order_file.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":shared_environment",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "outputs",
    srcs = ["outputs.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":intermediates",
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "bundling_tasks",
    srcs = ["bundling_tasks.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        "//apple/internal/bundling_tasks:app_assets_validation",
        "//apple/internal/bundling_tasks:app_extension_point",
        "//apple/internal/bundling_tasks:app_intents_metadata_bundle",
        "//apple/internal/bundling_tasks:apple_bundle_info",
        "//apple/internal/bundling_tasks:binary",
        "//apple/internal/bundling_tasks:child_bundle_info_validation",
        "//apple/internal/bundling_tasks:clang_rt_dylibs",
        "//apple/internal/bundling_tasks:codesigning_dossier",
        "//apple/internal/bundling_tasks:debug_symbols",
        "//apple/internal/bundling_tasks:embedded_bundles",
        "//apple/internal/bundling_tasks:extension_point_name_validation",
        "//apple/internal/bundling_tasks:framework_header_modulemap",
        "//apple/internal/bundling_tasks:framework_headers",
        "//apple/internal/bundling_tasks:framework_import",
        "//apple/internal/bundling_tasks:framework_provider",
        "//apple/internal/bundling_tasks:macos_additional_contents",
        "//apple/internal/bundling_tasks:provisioning_profile",
        "//apple/internal/bundling_tasks:resources",
        "//apple/internal/bundling_tasks:settings_bundle",
        "//apple/internal/bundling_tasks:swift_dylibs",
        "//apple/internal/bundling_tasks:swift_framework",
        "//apple/internal/bundling_tasks:watchos_stub",
    ],
)

bzl_library(
    name = "platform_support",
    srcs = ["platform_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        "//apple/internal/utils:platform_defaults",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "apple_bundler",
    srcs = ["apple_bundler.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_product_type",
        ":bundling_support",
        ":codesigning_support",
        ":intermediates",
        ":location_enum",
        ":outputs",
        ":providers",
        ":symlink_support",
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "providers",
    srcs = ["providers.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
)

bzl_library(
    name = "resource_actions",
    srcs = ["resource_actions.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        "//apple/internal/resource_actions:actool",
        "//apple/internal/resource_actions:datamodel",
        "//apple/internal/resource_actions:ibtool",
        "//apple/internal/resource_actions:plist",
        "//apple/internal/resource_actions:png",
        "//apple/internal/resource_actions:texture_atlas",
    ],
)

bzl_library(
    name = "resources",
    srcs = ["resources.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":providers",
        "//apple/internal/bundling_tasks/support:resources_support",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/utils:bundle_paths",
        "@bazel_skylib//lib:paths",
        "@bazel_skylib//lib:types",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "rule_attrs",
    srcs = ["rule_attrs.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":bundling_support",
        ":providers",
        "//apple:common",
        "//apple/internal/aspects:framework_provider_aspect",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_usage_aspect",
        "//apple/internal/testing:apple_test_bundle_support",
        "//apple/internal/toolchains:apple_toolchains",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "rule_factory",
    srcs = ["rule_factory.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":providers",
        ":rule_attrs",
        "//apple/internal/toolchains:apple_toolchains",
    ],
)

bzl_library(
    name = "rule_support",
    srcs = ["rule_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_product_type",
        ":bundle_package_type",
    ],
)

bzl_library(
    name = "run_support",
    srcs = ["run_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":outputs",
    ],
)

bzl_library(
    name = "secure_features_support",
    srcs = ["secure_features_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        "@build_bazel_apple_support//lib:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "stub_support",
    srcs = ["stub_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":intermediates",
        ":shared_environment",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:lipo",
    ],
)

bzl_library(
    name = "swift_info_support",
    srcs = ["swift_info_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":intermediates",
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "swift_support",
    srcs = ["swift_support.bzl"],
    visibility = ["//apple:__subpackages__"],
    deps = [
        "//apple/internal/aspects:swift_usage_aspect",
        "@build_bazel_rules_swift//swift:providers",
    ],
)

bzl_library(
    name = "required_minimum_os",
    srcs = ["required_minimum_os.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        "@build_bazel_apple_support//lib:providers",
    ],
)

bzl_library(
    name = "shared_environment",
    srcs = ["shared_environment.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
)

bzl_library(
    name = "skills_bundle_support",
    srcs = ["skills_bundle_support.bzl"],
    visibility = [
        "//apple/internal:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        "@bazel_skylib//lib:paths",
    ],
)

bzl_library(
    name = "transition_support",
    srcs = ["transition_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":base_transition_support",
        ":secure_features_support",
    ],
)

bzl_library(
    name = "tvos_rules",
    srcs = ["tvos_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":cc_info_support",
        ":codesigning_support",
        ":entitlements_support",
        ":features_support",
        ":infoplist_support",
        ":linking_support",
        ":location_enum",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":run_support",
        ":secure_features_support",
        ":swift_support",
        ":transition_support",
        "//apple/internal/aspects:framework_provider_aspect",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_const_values_aspect",
        "//apple/internal/aspects:swift_generated_header_aspect",
        "//apple/internal/providers:app_extension_point_info",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:apple_resource_validation_info",
        "//apple/internal/providers:embeddable_info",
        "//apple/internal/providers:embedded_codesigning_dossier_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/providers:swift_dylibs_info",
        "//apple/internal/providers:swift_generated_header_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:targets",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@build_bazel_rules_swift//swift:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "visionos_rules",
    srcs = ["visionos_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":entitlements_support",
        ":features_support",
        ":linking_support",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":run_support",
        ":swift_support",
        ":transition_support",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_const_values_aspect",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:targets",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "warning_support",
    srcs = ["warning_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
)

bzl_library(
    name = "watchos_rules",
    srcs = ["watchos_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":codesigning_support",
        ":entitlements_support",
        ":features_support",
        ":infoplist_support",
        ":linking_support",
        ":location_enum",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":run_support",
        ":swift_support",
        ":transition_support",
        "//apple/internal/aspects:framework_provider_aspect",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_const_values_aspect",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:apple_resource_validation_info",
        "//apple/internal/providers:embeddable_info",
        "//apple/internal/providers:embedded_codesigning_dossier_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/providers:swift_dylibs_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:targets",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "xcframework_rules",
    srcs = ["xcframework_rules.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":apple_bundler",
        ":apple_product_type",
        ":bundling_support",
        ":bundling_tasks",
        ":cc_info_support",
        ":codesigning_support",
        ":features_support",
        ":intermediates",
        ":linking_support",
        ":outputs",
        ":platform_support",
        ":providers",
        ":required_minimum_os",
        ":resource_actions",
        ":resources",
        ":rule_attrs",
        ":rule_factory",
        ":rule_support",
        ":secure_features_support",
        ":swift_support",
        ":xcframework_transition_support",
        "//apple/internal/aspects:resource_aspect",
        "//apple/internal/aspects:swift_generated_header_aspect",
        "//apple/internal/aspects:swift_usage_aspect",
        "//apple/internal/providers:swift_generated_header_info",
        "//apple/internal/providers:xcframework_deps_info",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:files",
        "//apple/internal/utils:targets",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//lib:providers",
        "@build_bazel_apple_support//xcode:providers",
        "@build_bazel_rules_swift//swift:providers",
        "@rules_cc//cc/common",
    ],
)

bzl_library(
    name = "xcframework_transition_support",
    srcs = ["xcframework_transition_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        ":base_transition_support",
        ":secure_features_support",
    ],
)

# Consumed by bazel tests.
filegroup(
    name = "for_bazel_tests",
    testonly = 1,
    srcs = glob(["**"]) + [
        "//apple/internal/aspects:for_bazel_tests",
        "//apple/internal/bundling_tasks:for_bazel_tests",
        "//apple/internal/providers:for_bazel_tests",
        "//apple/internal/resource_actions:for_bazel_tests",
        "//apple/internal/resource_rules:for_bazel_tests",
        "//apple/internal/templates:for_bazel_tests",
        "//apple/internal/testing:for_bazel_tests",
        "//apple/internal/toolchains:for_bazel_tests",
        "//apple/internal/utils:for_bazel_tests",
    ],
    visibility = [
        "//apple:__subpackages__",
    ],
)

environment_plist(
    name = "environment_plist_ios",
    platform_type = "ios",
    visibility = ["//apple:__subpackages__"],
)

environment_plist(
    name = "environment_plist_macos",
    platform_type = "macos",
    visibility = ["//apple:__subpackages__"],
)

environment_plist(
    name = "environment_plist_visionos",
    platform_type = "visionos",
    visibility = ["//apple:__subpackages__"],
)

environment_plist(
    name = "environment_plist_watchos",
    platform_type = "watchos",
    visibility = ["//apple:__subpackages__"],
)

environment_plist(
    name = "environment_plist_tvos",
    platform_type = "tvos",
    visibility = ["//apple:__subpackages__"],
)

bzl_library(
    name = "symlink_support",
    srcs = ["symlink_support.bzl"],
    visibility = [
        "//apple:__subpackages__",
    ],
    deps = [
        "@bazel_skylib//lib:paths",
    ],
)
