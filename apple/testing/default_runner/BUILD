load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load("@rules_python//python:py_binary.bzl", "py_binary")
load("@rules_python//python:py_library.bzl", "py_library")
load("@rules_python//python:py_test.bzl", "py_test")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")
load(
    "//apple/testing/default_runner:ios_test_runner.bzl",
    "ios_test_runner",
)
load(
    "//apple/testing/default_runner:ios_xctestrun_runner.bzl",
    "ios_xctestrun_runner",
)
load(
    "//apple/testing/default_runner:macos_test_runner.bzl",
    "macos_test_runner",
)
load(
    "//apple/testing/default_runner:slim_simulator_creator.bzl",
    "slim_simulator_creator",
)
load(
    "//apple/testing/default_runner:tvos_test_runner.bzl",
    "tvos_test_runner",
)
load(
    "//apple/testing/default_runner:visionos_test_runner.bzl",
    "visionos_test_runner",
)
load(
    "//apple/testing/default_runner:watchos_test_runner.bzl",
    "watchos_test_runner",
)

licenses(["notice"])

bzl_library(
    name = "ios_test_runner",
    srcs = ["ios_test_runner.bzl"],
    visibility = ["//apple:__pkg__"],
    deps = [
        "//apple:providers",
        "//apple/internal:apple_toolchains",
        "@bazel_skylib//rules:common_settings",
    ],
)

bzl_library(
    name = "ios_xctestrun_runner",
    srcs = ["ios_xctestrun_runner.bzl"],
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
    deps = [
        "//apple:providers",
        "@apple_support//lib:xcode_support",
    ],
)

bzl_library(
    name = "slim_simulator_creator",
    srcs = ["slim_simulator_creator.bzl"],
    visibility = ["//apple:__pkg__"],
    deps = [
        "@bazel_skylib//lib:shell",
    ],
)

bzl_library(
    name = "tvos_test_runner",
    srcs = ["tvos_test_runner.bzl"],
    deps = [
        "//apple:providers",
    ],
)

bzl_library(
    name = "visionos_test_runner",
    srcs = ["visionos_test_runner.bzl"],
    deps = [
        "//apple:providers",
    ],
)

bzl_library(
    name = "watchos_test_runner",
    srcs = ["watchos_test_runner.bzl"],
    deps = [
        "//apple:providers",
    ],
)

exports_files([
    "ios_test_runner.template.sh",
    "ios_xctestrun_runner.template.sh",
    "ios_xctestrun_runner.template.xctestrun",
    "macos_test_runner.template.sh",
    "macos_test_runner.template.xctestrun",
    "tvos_test_runner.template.sh",
    "visionos_test_runner.template.sh",
    "watchos_test_runner.template.sh",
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

py_library(
    name = "simulator_creator_lib",
    srcs = ["simulator_creator.py"],
    srcs_version = "PY3",
)

py_test(
    name = "simulator_creator_test",
    size = "small",
    srcs = ["simulator_creator_test.py"],
    python_version = "PY3",
    deps = [":simulator_creator_lib"],
)

# Lists and deletes the simulators created by the test runners:
#   bazel run //apple/testing/default_runner:simulator_pruner -- --help
py_binary(
    name = "simulator_pruner",
    srcs = ["simulator_pruner.py"],
    python_version = "PY3",
    srcs_version = "PY3",
    visibility = ["//visibility:public"],
)

# Requires simslim to be installed in the machine running the tests, see
# slim_simulator_creator for how to provide it or configure what's disabled.
slim_simulator_creator(
    name = "ios_slim_simulator_creator",
    visibility = ["//visibility:public"],
)

sh_binary(
    name = "simulator_cleanup",
    srcs = ["simulator_cleanup.sh"],
    visibility = ["//visibility:public"],
)

ios_test_runner(
    name = "ios_legacy_runner",
    visibility = ["//visibility:public"],
)

ios_xctestrun_runner(
    name = "ios_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

ios_xctestrun_runner(
    name = "ios_xctestrun_random_runner",
    random = True,
    visibility = ["//visibility:public"],
)

ios_xctestrun_runner(
    name = "ios_xctestrun_ordered_runner",
    random = False,
    visibility = ["//visibility:public"],
)

ios_xctestrun_runner(
    name = "ios_xctestrun_slim_runner",
    create_simulator_action = ":ios_slim_simulator_creator",
    visibility = ["//visibility:public"],
)

macos_test_runner(
    name = "macos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

tvos_test_runner(
    name = "tvos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

visionos_test_runner(
    name = "visionos_default_runner",
    # Used by the rule implementations, so it needs to be public; but
    # should be considered an implementation detail of the rules and
    # not used by other things.
    visibility = ["//visibility:public"],
)

watchos_test_runner(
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
