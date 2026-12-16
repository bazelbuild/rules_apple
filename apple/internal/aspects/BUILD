load("@bazel_skylib//:bzl_library.bzl", "bzl_library")

package(
    default_visibility = [
        "//apple:__subpackages__",
    ],
)

# Aspects.

# This file exists to create a package under which to load the aspect bzl files.

licenses(["notice"])

bzl_library(
    name = "swift_const_values_aspect",
    srcs = ["swift_const_values_aspect.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//apple/hints:app_extension_point_hint_bzl",
        "//apple/hints:extension_foundation_hint_bzl",
        "//apple/internal:cc_info_support",
        "//apple/internal/providers:app_extension_point_info",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:extension_foundation_info",
        "//apple/internal/toolchains:apple_toolchains",
        "@build_bazel_rules_swift//swift:providers",
    ],
)

bzl_library(
    name = "framework_provider_aspect",
    srcs = ["framework_provider_aspect.bzl"],
    deps = [
        "//apple:providers",
        "//apple/internal:providers",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:apple_resource_validation_info",
        "//apple/internal/providers:embeddable_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
    ],
)

bzl_library(
    name = "resource_aspect",
    srcs = ["resource_aspect.bzl"],
    visibility = [
        "//apple:__subpackages__",
        "//test:__subpackages__",
    ],
    deps = [
        "//apple/internal:platform_support",
        "//apple/internal:providers",
        "//apple/internal:resources",
        "//apple/internal:swift_support",
        "//apple/internal/toolchains:apple_toolchains",
        "//apple/internal/utils:bundle_paths",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//xcode:providers",
        "@build_bazel_rules_swift//swift:providers",
    ],
)

bzl_library(
    name = "swift_generated_header_aspect",
    srcs = ["swift_generated_header_aspect.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "//apple/internal/providers:swift_generated_header_info",
    ],
)

bzl_library(
    name = "swift_usage_aspect",
    srcs = ["swift_usage_aspect.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "@build_bazel_rules_swift//swift:providers",
    ],
)

# Consumed by bazel tests.
filegroup(
    name = "for_bazel_tests",
    testonly = 1,
    srcs = glob(["**"]),
    visibility = [
        "//apple:__subpackages__",
    ],
)
