load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load("@rules_python//python:py_binary.bzl", "py_binary")
load("@rules_python//python:py_test.bzl", "py_test")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")
load(
    "//apple/testing/default_runner:apple_xctestrun_runner.bzl",
    "apple_xctestrun_runner",
)
load(
    "//apple/testing/default_runner:ios_test_runner.bzl",
    "ios_test_runner",
)

licenses(["notice"])

bzl_library(
    name = "apple_xctestrun_runner",
    srcs = ["apple_xctestrun_runner.bzl"],
    visibility = ["//apple:__pkg__"],
    deps = [
        "//apple:providers",
        "//apple/internal:apple_toolchains",
        "@apple_support//xcode:providers",
        "@bazel_skylib//rules:common_settings",
    ],
)

bzl_library(
    name = "ios_xctestrun_runner",
    srcs = ["ios_xctestrun_runner.bzl"],
    visibility = ["//apple:__pkg__"],
    deps = [":apple_xctestrun_runner"],
)

bzl_library(
    name = "ios_test_runner",
    srcs = ["ios_test_runner.bzl"],
    visibility = ["//apple:__pkg__"],
    deps = [
        "//apple:providers",
        "//apple/internal:apple_toolchains",
        "@apple_support//xcode:providers",
        "@bazel_skylib//rules:common_settings",
    ],
)

bzl_library(
    name = "macos_test_runner",
    srcs = ["macos_test_runner.bzl"],
    deps = [":apple_xctestrun_runner"],
)

bzl_library(
    name = "tvos_test_runner",
    srcs = ["tvos_test_runner.bzl"],
    deps = [":apple_xctestrun_runner"],
)

bzl_library(
    name = "visionos_test_runner",
    srcs = ["visionos_test_runner.bzl"],
    deps = [":apple_xctestrun_runner"],
)

bzl_library(
    name = "watchos_test_runner",
    srcs = ["watchos_test_runner.bzl"],
    deps = [":apple_xctestrun_runner"],
)

exports_files([
    "apple_xctestrun_runner.template.sh",
    "apple_xctestrun_runner.template.xctestrun",
    "ios_test_runner.template.sh",
    "xctrunner_entitlements.template.plist",
])

py_binary(
    name = "simulator_creator",
    srcs = ["simulator_creator.py"],
    python_version = "PY3",
    srcs_version = "PY3",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

py_test(
    name = "simulator_creator_test",
    srcs = [
        "simulator_creator.py",
        "simulator_creator_test.py",
    ],
)

sh_binary(
    name = "simulator_cleanup",
    srcs = ["simulator_cleanup.sh"],
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "ios_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

ios_test_runner(
    name = "ios_legacy_runner",
    deprecation = "ios_legacy_runner is deprecated. Use ios_default_runner or a custom apple_xctestrun_runner instead.",
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "ios_xctestrun_random_runner",
    random = True,
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "ios_xctestrun_ordered_runner",
    random = False,
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "macos_default_runner",
    attachment_lifetime = "",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "tvos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "visionos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

apple_xctestrun_runner(
    name = "watchos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

# Consumed by bazel tests.
filegroup(
    name = "for_bazel_tests",
    testonly = True,
    srcs = glob(["**"]),
    visibility = [
        "//:__subpackages__",
    ],
)
