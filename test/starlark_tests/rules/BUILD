load("@bazel_skylib//:bzl_library.bzl", "bzl_library")

bzl_library(
    name = "test_rules",
    srcs = glob(
        include = ["*.bzl"],
    ),
    visibility = [
        "//test:__subpackages__",
    ],
    deps = [
        "//apple:providers",
        "//apple/build_settings",
        "//apple/internal:apple_product_type",
        "//apple/internal:intermediates",
        "//apple/internal:providers",
        "//apple/internal/providers:app_intents_info",
        "//apple/internal/providers:embedded_framework_bundle_info",
        "@bazel_skylib//lib:paths",
        "@bazel_skylib//lib:shell",
        "@bazel_skylib//lib:unittest",
        "@build_bazel_apple_support//lib:apple_support",
        "@build_bazel_apple_support//xcode:providers",
        "@rules_cc//cc/common",
    ],
)
