# Copyright 2026 The Bazel Authors. All rights reserved.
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

"""ios_build_test Starlark tests."""

load(
    "//apple:ios.bzl",
    "ios_build_test",
)
load("//test/starlark_tests/rules:analysis_target_outputs_test.bzl", "make_analysis_target_outputs_test")
load(
    ":common.bzl",
    "common",
)

_CUSTOM_DEVICE_PLATFORM = Label("//test/starlark_tests:ios_build_test_custom_device_platform")

_custom_device_platform_test = make_analysis_target_outputs_test(
    config_settings = {
        "//command_line_option:cpu": "k8",
        "//command_line_option:ios_multi_cpus": "",
        "//command_line_option:platforms": [str(Label("@apple_support//platforms:ios_arm64"))],
        str(Label("@apple_support//platforms:ios_arm64_platform")): _CUSTOM_DEVICE_PLATFORM,
    },
)

def ios_build_test_test_suite(name):
    """Test suite for ios_build_test.

    Args:
      name: the base name to be used in things created by this macro
    """

    ios_build_test(
        name = "{}_builds_simple_library".format(name),
        minimum_os_version = common.min_os_ios.baseline,
        targets = [
            "//test/starlark_tests/resources:objc_lib_with_sdk_dylibs",
        ],
        tags = [name],
    )

    native.constraint_setting(name = name + "_custom_device_setting")
    native.constraint_value(
        name = name + "_custom_device",
        constraint_setting = ":" + name + "_custom_device_setting",
    )
    native.platform(
        name = name + "_custom_device_platform",
        constraint_values = [":" + name + "_custom_device"],
        parents = ["@apple_support//platforms:ios_arm64"],
    )

    native.filegroup(
        name = name + "_custom_device_target",
        srcs = select({
            ":" + name + "_custom_device": [],
        }),
    )

    ios_build_test(
        name = name + "_builds_custom_device",
        minimum_os_version = common.min_os_ios.baseline,
        targets = [":" + name + "_custom_device_target"],
    )

    _custom_device_platform_test(
        name = name + "_preserves_custom_device_platform",
        expected_outputs = [name + "_builds_custom_device"],
        tags = [name],
        target_under_test = ":" + name + "_builds_custom_device",
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
