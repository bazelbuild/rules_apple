load("@bazel_skylib//:bzl_library.bzl", "bzl_library")

# Resource actions.

# This file exists to create a package under which to load the resource actions
# bzl files.

licenses(["notice"])

bzl_library(
    name = "actool",
    srcs = ["actool.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        ":ibtoold",
        "//apple:utils",
        "//apple/internal:apple_product_type",
        "//apple/internal:bundling_support",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "app_intents",
    srcs = ["app_intents.bzl"],
    visibility = [
        "//apple/internal/bundling_tasks:__pkg__",
    ],
    deps = [
        "//apple/internal:intermediates",
        "//apple/internal:shared_environment",
        "//apple/internal/utils:platform_defaults",
        "//apple/internal/utils:xcode_support",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "datamodel",
    srcs = ["datamodel.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "//apple/internal:shared_environment",
        "//apple/internal/utils:xctoolrunner",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "ibtool",
    srcs = ["ibtool.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        ":ibtoold",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "ibtoold",
    srcs = ["ibtoold.bzl"],
    deps = [
        "//apple/internal:shared_environment",
        "//apple/internal/utils:xctoolrunner",
    ],
)

bzl_library(
    name = "plist",
    srcs = ["plist.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "//apple/internal:platform_support",
        "//apple/internal:providers",
        "//apple/internal:shared_environment",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "png",
    srcs = ["png.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "//apple/internal:shared_environment",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "skills_bundle",
    srcs = ["skills_bundle.bzl"],
    visibility = [
        "//apple/internal/bundling_tasks:__pkg__",
    ],
    deps = [
        "//apple/internal:intermediates",
        "//apple/internal:shared_environment",
        "@bazel_skylib//lib:paths",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "texture_atlas",
    srcs = ["texture_atlas.bzl"],
    visibility = [
        "//apple/internal:__pkg__",
    ],
    deps = [
        "//apple/internal:shared_environment",
        "@build_bazel_apple_support//lib:apple_support",
    ],
)

bzl_library(
    name = "exutil",
    srcs = ["exutil.bzl"],
    parse_tests = False,
    visibility = [
        "//apple/internal:__pkg__",
        "//apple/internal/bundling_tasks:__pkg__",
    ],
    deps = [
        "//apple/internal:intermediates",
        "//apple/internal:resource_actions",
        "//apple/internal:shared_environment",
        "//apple/internal/utils:platform_defaults",
        "//apple/internal/utils:xcode_support",
        "@build_bazel_apple_support//lib:apple_support",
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
