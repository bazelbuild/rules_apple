# Copyright 2018 The Bazel Authors. All rights reserved.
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

"""Deprecated iOS test runner rule."""

load("@apple_support//xcode:providers.bzl", "XcodeVersionPropertiesInfo")
load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")
load(
    "//apple:providers.bzl",
    "AppleDeviceTestRunnerInfo",
    "apple_provider",
)
load(
    "//apple/internal:apple_toolchains.bzl",
    "APPLE_MAC_EXEC_GROUP",
    "apple_toolchain_utils",
)

_DEPRECATION_MESSAGE = "ios_test_runner is deprecated. Use apple_xctestrun_runner instead."

def _get_template_substitutions(
        *,
        create_simulator_action_binary,
        device_type,
        os_version,
        post_action_binary,
        post_action_determines_exit_code,
        pre_action_binary,
        sdk_version,
        testrunner):
    """Returns the template substitutions for this runner."""
    subs = {
        "create_simulator_action_binary": create_simulator_action_binary,
        "device_type": device_type,
        "os_version": os_version,
        "post_action_binary": post_action_binary,
        "post_action_determines_exit_code": post_action_determines_exit_code,
        "pre_action_binary": pre_action_binary,
        "sdk_version": sdk_version,
        "testrunner_binary": testrunner,
    }
    return {"%(" + k + ")s": subs[k] for k in subs}

def _get_execution_environment(*, xcode_config):
    """Returns environment variables the test runner requires"""
    execution_environment = {}
    xcode_version = str(xcode_config.xcode_version())
    if xcode_version:
        execution_environment["XCODE_VERSION_OVERRIDE"] = xcode_version

    return execution_environment

def _ios_simulator_device(ctx):
    return (ctx.attr._ios_simulator_device[BuildSettingInfo].value or
            # TODO: Remove when we drop Bazel 9.x support.
            getattr(ctx.fragments.objc, "ios_simulator_device", None))

def _ios_simulator_version(ctx):
    return (ctx.attr._ios_simulator_version[BuildSettingInfo].value or
            # TODO: Remove when we drop Bazel 9.x support.
            getattr(ctx.fragments.objc, "ios_simulator_version", None))

def _ios_test_runner_impl(ctx):
    """Implementation for the ios_test_runner rule."""

    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    create_simulator_action = ctx.attr.create_simulator_action or apple_mac_toolchain_info.simulator_creator

    xcode_properties_attr = getattr(apple_common, "XcodeProperties", None) or XcodeVersionPropertiesInfo
    sdk_version = ctx.attr._xcode_config[xcode_properties_attr].default_ios_sdk_version
    os_version = str(ctx.attr.os_version or _ios_simulator_version(ctx) or "")
    device_type = ctx.attr.device_type or _ios_simulator_device(ctx) or ""

    runfiles = create_simulator_action[DefaultInfo].default_runfiles
    runfiles = runfiles.merge(ctx.attr._testrunner[DefaultInfo].default_runfiles)

    default_action_binary = "/usr/bin/true"

    pre_action_binary = default_action_binary
    post_action_binary = default_action_binary

    if ctx.executable.pre_action:
        pre_action_binary = ctx.executable.pre_action.short_path
        runfiles = runfiles.merge(ctx.attr.pre_action[DefaultInfo].default_runfiles)

    post_action_determines_exit_code = False
    if ctx.executable.post_action:
        post_action_binary = ctx.executable.post_action.short_path
        post_action_determines_exit_code = ctx.attr.post_action_determines_exit_code
        runfiles = runfiles.merge(ctx.attr.post_action[DefaultInfo].default_runfiles)

    ctx.actions.expand_template(
        template = ctx.file._test_template,
        output = ctx.outputs.test_runner_template,
        substitutions = _get_template_substitutions(
            create_simulator_action_binary = create_simulator_action[DefaultInfo].files_to_run.executable.short_path,
            device_type = device_type,
            os_version = os_version,
            post_action_binary = post_action_binary,
            post_action_determines_exit_code = "true" if post_action_determines_exit_code else "false",
            pre_action_binary = pre_action_binary,
            sdk_version = sdk_version,
            testrunner = ctx.executable._testrunner.short_path,
        ),
    )
    return [
        apple_provider.make_apple_test_runner_info(
            execution_requirements = ctx.attr.execution_requirements,
            execution_environment = _get_execution_environment(
                xcode_config = ctx.attr._xcode_config[apple_common.XcodeVersionConfig],
            ),
            test_environment = ctx.attr.test_environment,
            test_runner_template = ctx.outputs.test_runner_template,
        ),
        AppleDeviceTestRunnerInfo(
            device_type = device_type,
            os_version = os_version,
        ),
        DefaultInfo(runfiles = runfiles),
    ]

_ios_test_runner = rule(
    _ios_test_runner_impl,
    attrs = {
        "create_simulator_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary that produces a UDID for a simulator that matches the given device type and OS version. The UDID will be used to run the tests on the correct simulator. The binary must print only the UDID to stdout. This is only invoked when the `$REUSE_GLOBAL_SIMULATOR` environment variable is set.

When executed, the binary will have the following environment variables available to it:

<ul>
<li>`SIMULATOR_DEVICE_TYPE`: The device type of the simulator to create. The supported types correspond to the output of `xcrun simctl list devicetypes`. E.g., iPhone 6, iPad Air. The value will either be the value of the `device_type` attribute, the `ios_simulator_device` build setting, or an empty string that should imply a default device.</li>
<li>`SIMULATOR_OS_VERSION`: The os version of the simulator to create. The supported os versions correspond to the output of `xcrun simctl list runtimes`. ' 'E.g., 11.2, 9.3. The value will either be the value of the `os_version` attribute, the `ios_simulator_version` build setting, or an empty string that should imply a default OS version for the selected simulator runtime.</li>
<li>`SIMULATOR_SDK_VERSION`: The SDK version of the simulator to create. The supported SDK builds correspond to the output of `xcrun simctl runtime match list`. E.g., 11.2, 9.3. The value will be derived from the `default_ios_sdk_version` for the current Xcode version.</li>
</ul>
""",
        ),
        "device_type": attr.string(
            default = "",
            doc = """
The device type of the iOS simulator to run test. The supported types correspond
to the output of `xcrun simctl list devicetypes`. E.g., iPhone 6, iPad Air.
By default, it is the latest supported iPhone type.'
""",
        ),
        "execution_requirements": attr.string_dict(
            allow_empty = False,
            default = {"requires-darwin": ""},
            doc = """
Dictionary of strings to strings which specifies the execution requirements for
the runner. In most common cases, this should not be used.
""",
        ),
        "os_version": attr.string(
            default = "",
            doc = """
The os version of the iOS simulator to run test. The supported os versions
correspond to the output of `xcrun simctl list runtimes`. ' 'E.g., 11.2, 9.3.
By default, it is the latest supported version of the device type.'
""",
        ),
        "post_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary to run following test execution. Runs after testing but before test result handling and coverage processing. Sets the `$TEST_EXIT_CODE` environment variable, in addition to any other variables available to the test runner.
""",
        ),
        "post_action_determines_exit_code": attr.bool(
            default = False,
            doc = """
When true, the exit code of the test run will be set to the exit code of the `post_action`. This is useful for tests that need to fail the test run based on their own criteria.
""",
        ),
        "pre_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary to run prior to test execution. Runs after simulator creation. Sets any environment variables available to the test runner.
""",
        ),
        "test_environment": attr.string_dict(
            doc = """
Optional dictionary with the environment variables that are to be propagated
into the XCTest invocation.
""",
        ),
        "_test_template": attr.label(
            default = Label("//apple/testing/default_runner:ios_test_runner.template.sh"),
            allow_single_file = True,
        ),
        "_ios_simulator_device": attr.label(
            default = Label("//apple/build_settings:ios_simulator_device"),
            providers = [BuildSettingInfo],
        ),
        "_ios_simulator_version": attr.label(
            default = Label("//apple/build_settings:ios_simulator_version"),
            providers = [BuildSettingInfo],
        ),
        "_testrunner": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            default = Label("@xctestrunner//:ios_test_runner"),
            doc = """
It is the rule that needs to provide the AppleTestRunnerInfo provider. This
dependency is the test runner binary.
""",
        ),
        "_xcode_config": attr.label(
            default = configuration_field(
                fragment = "apple",
                name = "xcode_config_label",
            ),
        ),
    },
    outputs = {
        "test_runner_template": "%{name}.sh",
    },
    exec_groups = apple_toolchain_utils.use_apple_exec_group_toolchain(),
    fragments = ["apple", "objc"],
    doc = """
Rule to identify an iOS runner that runs tests for iOS.

The runner will create a new simulator according to the given arguments to run
tests.

Outputs:
  AppleTestRunnerInfo:
    test_runner_template: Template file that contains the specific mechanism
        with which the tests will be performed.
    execution_requirements: Dictionary that represents the specific hardware
        requirements for this test.
  Runfiles:
    files: The files needed during runtime for the test to be performed.
""",
)

def ios_test_runner(
        name,
        create_simulator_action = None,
        device_type = "",
        execution_requirements = None,
        os_version = "",
        post_action = None,
        post_action_determines_exit_code = False,
        pre_action = None,
        test_environment = None,
        **kwargs):
    """Deprecated. Use apple_xctestrun_runner instead.

    Args:
      name: Name for the runner target.
      create_simulator_action: Optional simulator creation action override.
      device_type: Simulator device type to pass through to the legacy runner.
      execution_requirements: Optional execution requirements override.
      os_version: Simulator OS version to pass through to the legacy runner.
      post_action: Optional action to run after test execution.
      post_action_determines_exit_code: Whether the post action result should determine test result.
      pre_action: Optional action to run before test execution.
      test_environment: Optional test environment values to propagate into XCTest.
      **kwargs: Additional keyword arguments forwarded to the underlying runner rule.
    """
    runner_kwargs = dict(kwargs)
    runner_kwargs.update({
        "device_type": device_type,
        "name": name,
        "os_version": os_version,
        "post_action_determines_exit_code": post_action_determines_exit_code,
    })
    if create_simulator_action != None:
        runner_kwargs["create_simulator_action"] = create_simulator_action
    if execution_requirements != None:
        runner_kwargs["execution_requirements"] = execution_requirements
    if post_action != None:
        runner_kwargs["post_action"] = post_action
    if pre_action != None:
        runner_kwargs["pre_action"] = pre_action
    if test_environment != None:
        runner_kwargs["test_environment"] = test_environment
    if "deprecation" not in runner_kwargs:
        runner_kwargs["deprecation"] = _DEPRECATION_MESSAGE

    _ios_test_runner(**runner_kwargs)
