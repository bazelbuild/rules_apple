"""Apple test runner rule that uses xctestrun files."""

load(
    "@apple_support//xcode:providers.bzl",
    "XcodeVersionInfo",
    "XcodeVersionPropertiesInfo",
)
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

def _get_template_substitutions(
        *,
        attachment_lifetime,
        clean_up_simulator_action_binary,
        command_line_args,
        create_simulator_action_binary,
        create_xcresult_bundle,
        destination_timeout,
        device_type,
        disable_aggressive_symbolication,
        ios_sdk_version,
        macos_sdk_version,
        macos_xctestrun_insert_libraries,
        os_version,
        post_action_binary,
        post_action_determines_exit_code,
        pre_action_binary,
        random,
        reuse_simulator,
        screen_capture_format,
        test_platform_type,
        tvos_sdk_version,
        visionos_sdk_version,
        watchos_sdk_version,
        xcodebuild_args,
        xctestrun_template,
        xctrunner_entitlements_template):
    substitutions = {
        "attachment_lifetime": attachment_lifetime,
        "clean_up_simulator_action_binary": clean_up_simulator_action_binary,
        "command_line_args": command_line_args,
        "create_simulator_action_binary": create_simulator_action_binary,
        "create_xcresult_bundle": create_xcresult_bundle,
        "destination_timeout": destination_timeout,
        "device_type": device_type,
        "disable_aggressive_symbolication": disable_aggressive_symbolication,
        "ios_sdk_version": ios_sdk_version,
        "macos_sdk_version": macos_sdk_version,
        "macos_xctestrun_insert_libraries": macos_xctestrun_insert_libraries,
        "os_version": os_version,
        "post_action_binary": post_action_binary,
        "post_action_determines_exit_code": post_action_determines_exit_code,
        "pre_action_binary": pre_action_binary,
        "reuse_simulator": reuse_simulator,
        "screen_capture_format": screen_capture_format,
        "test_platform_type": test_platform_type,
        "tvos_sdk_version": tvos_sdk_version,
        "visionos_sdk_version": visionos_sdk_version,
        "watchos_sdk_version": watchos_sdk_version,
        # "ordered" isn't a special string, but anything besides "random" for this field runs in order
        "test_order": "random" if random else "ordered",
        "xcodebuild_args": xcodebuild_args,
        "xctestrun_template": xctestrun_template,
        "xctrunner_entitlements_template": xctrunner_entitlements_template,
    }

    return {"%({})s".format(key): value for key, value in substitutions.items()}

def _macos_xctestrun_insert_libraries():
    return ":".join([
        "__PLATFORMS__/MacOSX.platform/Developer/usr/lib/libXCTestBundleInject.dylib",
        "__DEVELOPERUSRLIB__/libMainThreadChecker.dylib",
    ])

def _get_execution_environment(ctx):
    xcode_version = ctx.attr._xcode_config[XcodeVersionInfo].xcode_version()
    execution_environment = {}
    if xcode_version:
        execution_environment["XCODE_VERSION_OVERRIDE"] = str(xcode_version)
    if ctx.attr.export_covered_binaries:
        execution_environment["APPLE_TEST_EXPORT_COVERED_BINARIES"] = "1"

    return execution_environment

def _ios_simulator_device(ctx):
    return (ctx.attr._ios_simulator_device[BuildSettingInfo].value or
            # TODO: Remove when we drop Bazel 9.x support.
            getattr(ctx.fragments.objc, "ios_simulator_device", None))

def _ios_simulator_version(ctx):
    return (ctx.attr._ios_simulator_version[BuildSettingInfo].value or
            # TODO: Remove when we drop Bazel 9.x support.
            getattr(ctx.fragments.objc, "ios_simulator_version", None))

def _test_platform_type(ctx):
    single_arch_platform = getattr(ctx.fragments.apple, "single_arch_platform", None)
    if single_arch_platform:
        return str(single_arch_platform.platform_type)

    platform_type = getattr(ctx.fragments.apple, "platform_type", None)
    if platform_type:
        return str(platform_type)

    fail("Unable to derive the Apple test platform for {}".format(ctx.label))

def _apple_xctestrun_runner_impl(ctx):
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    clean_up_simulator_action = ctx.attr.clean_up_simulator_action or apple_mac_toolchain_info.simulator_cleanup
    create_simulator_action = ctx.attr.create_simulator_action or apple_mac_toolchain_info.simulator_creator

    # TODO: Remove this getattr when we drop Bazel 8
    xcode_properties_attr = getattr(apple_common, "XcodeProperties", None) or XcodeVersionPropertiesInfo
    xcode_properties = ctx.attr._xcode_config[xcode_properties_attr]
    os_version = str(ctx.attr.os_version or _ios_simulator_version(ctx) or "")
    device_type = ctx.attr.device_type or _ios_simulator_device(ctx) or ""
    if not device_type and _test_platform_type(ctx) == "ios":
        # TODO: Ideally we would be smarter about picking a device, but we don't know what the current version of Xcode supports
        device_type = "iPhone 15"

    runfiles = ctx.runfiles(files = [
        ctx.file._xctestrun_template,
        ctx.file._xctrunner_entitlements_template,
    ])
    runfiles = runfiles.merge(create_simulator_action[DefaultInfo].default_runfiles)
    runfiles = runfiles.merge(clean_up_simulator_action[DefaultInfo].default_runfiles)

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
            attachment_lifetime = ctx.attr.attachment_lifetime,
            clean_up_simulator_action_binary = clean_up_simulator_action[DefaultInfo].files_to_run.executable.short_path,
            command_line_args = " ".join(ctx.attr.command_line_args) if ctx.attr.command_line_args else "",
            create_simulator_action_binary = create_simulator_action[DefaultInfo].files_to_run.executable.short_path,
            create_xcresult_bundle = "true" if ctx.attr.create_xcresult_bundle else "false",
            destination_timeout = "" if ctx.attr.destination_timeout == 0 else str(ctx.attr.destination_timeout),
            device_type = device_type,
            disable_aggressive_symbolication = "true" if ctx.attr.disable_aggressive_symbolication else "false",
            ios_sdk_version = str(xcode_properties.default_ios_sdk_version),
            macos_sdk_version = str(xcode_properties.default_macos_sdk_version),
            macos_xctestrun_insert_libraries = _macos_xctestrun_insert_libraries(),
            os_version = os_version,
            post_action_binary = post_action_binary,
            post_action_determines_exit_code = "true" if post_action_determines_exit_code else "false",
            pre_action_binary = pre_action_binary,
            random = ctx.attr.random,
            reuse_simulator = "true" if ctx.attr.reuse_simulator else "false",
            screen_capture_format = ctx.attr.screen_capture_format,
            test_platform_type = _test_platform_type(ctx),
            tvos_sdk_version = str(xcode_properties.default_tvos_sdk_version),
            visionos_sdk_version = str(getattr(xcode_properties, "default_visionos_sdk_version", "")),
            watchos_sdk_version = str(xcode_properties.default_watchos_sdk_version),
            xcodebuild_args = " ".join(ctx.attr.xcodebuild_args) if ctx.attr.xcodebuild_args else "",
            xctestrun_template = ctx.file._xctestrun_template.short_path,
            xctrunner_entitlements_template = ctx.file._xctrunner_entitlements_template.short_path,
        ),
    )

    return [
        apple_provider.make_apple_test_runner_info(
            execution_environment = _get_execution_environment(ctx),
            execution_requirements = ctx.attr.execution_requirements,
            test_environment = ctx.attr.test_environment,
            test_runner_template = ctx.outputs.test_runner_template,
        ),
        AppleDeviceTestRunnerInfo(
            device_type = device_type,
            os_version = os_version,
        ),
        DefaultInfo(runfiles = runfiles),
    ]

apple_xctestrun_runner = rule(
    _apple_xctestrun_runner_impl,
    attrs = {
        "attachment_lifetime": attr.string(
            default = "keepNever",
            doc = """
Attachment lifetime to set in the xctestrun file when running the test bundle - `"keepNever"` (default), `"keepAlways"`
or `"deleteOnSuccess"`. This affects presence of attachments in the XCResult output. This does not force using
`xcodebuild` or an XCTestRun file but the value will be used in that case.
""",
        ),
        "clean_up_simulator_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary that cleans up any simulators created by the `create_simulator_action`. Runs after the `post_action`, regardless of test success or failure.

When executed, the binary will have the following environment variables available to it:

<ul>
<li>`SIMULATOR_UDID`: The UDID of the simulator to clean up. This will be the same UDID produced by the `create_simulator_action` and used to run the tests.</li>
<li>`SIMULATOR_REUSE_SIMULATOR`: Whether to an existing simulator was reused or if a new one was created. The value will be set to "1" if the `reuse_simulator` attribute is true, and unset otherwise. Whether or not this variable is respected should be treated as an implementation detail of the simulator cleanup tool.</li>
</ul>
""",
        ),
        "command_line_args": attr.string_list(
            doc = """
CommandLineArguments to pass to xctestrun file when running the test bundle. This means it
will always use `xcodebuild test-without-building` to run the test bundle.
""",
        ),
        "create_simulator_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary that produces a UDID for a simulator that matches the given device type and OS version. Runs before the `pre_action`. The UDID will be used to run the tests on the correct simulator. The binary must print only the UDID to stdout.

When executed, the binary will have the following environment variables available to it:

<ul>
<li>`SIMULATOR_DEVICE_TYPE`: The device type of the simulator to create. The supported types correspond to the output of `xcrun simctl list devicetypes`. E.g., iPhone 6, iPad Air. The value will either be the value of the `device_type` attribute, or the `ios_simulator_device` build setting. If empty, the default simulator creator selects a platform-appropriate device type.</li>
<li>`SIMULATOR_OS_VERSION`: The OS version of the simulator to create. The supported OS versions correspond to the output of `xcrun simctl list runtimes`. E.g., 11.2, 9.3. The value will either be the value of the `os_version` attribute, or the `ios_simulator_version` build setting.</li>
<li>`SIMULATOR_REUSE_SIMULATOR`: Whether to reuse an existing simulator or create a new one. The value will be set to "1" if the `reuse_simulator` attribute is true, and unset otherwise. Whether or not this variable is respected should be treated as an implementation detail of the simulator creator tool.</li>
<li>`SIMULATOR_PLATFORM_TYPE`: The Apple platform type of the simulator to create, derived from the consuming test rule.</li>
<li>`SIMULATOR_SDK_VERSION`: The SDK version of the simulator to create. The supported SDK builds correspond to the output of `xcrun simctl runtime match list`. E.g., 11.2, 9.3. The value will be derived from the corresponding default SDK version for the current Xcode version.</li>
</ul>
""",
        ),
        "create_xcresult_bundle": attr.bool(
            default = False,
            doc = """
Force the test runner to always create an XCResult bundle. This means it will
always use `xcodebuild test-without-building` to run the test bundle.
""",
        ),
        "destination_timeout": attr.int(
            doc = "Use the specified timeout when searching for a destination device. The default is 30 seconds.",
        ),
        "device_type": attr.string(
            default = "",
            doc = """
The device type of the Apple simulator to run test. The supported types correspond
to the output of `xcrun simctl list devicetypes`. E.g., iPhone X, iPad Air.
The default reads from the `ios_simulator_device` build setting. If empty, iOS
uses iPhone 15 and other platforms let the simulator creator select a device type.
""",
        ),
        "disable_aggressive_symbolication": attr.bool(
            default = False,
            doc = """
When true, passes `-XCTDisableAggressiveSymbolication YES` to the test process
as launch arguments. XCTest then skips in-process symbolication when it records
the first issue in a test process, which can take several seconds per process.
Failure messages keep their file and line. Unlike `command_line_args`, this
does not force the use of `xcodebuild test-without-building`.
""",
        ),
        "export_covered_binaries": attr.bool(
            default = False,
            doc = """
When true, makes the complete set of binaries under coverage available to test
actions through `$TEST_BINARIES_FOR_LLVM_COV` and runfiles when coverage
instrumentation is enabled. This does not enable LCOV export; use
`collect_code_coverage = False` on the test target to disable LCOV export.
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
The OS version of the Apple simulator to run test. The supported OS versions
correspond to the output of `xcrun simctl list runtimes`. E.g., 15.5.
The default reads the `ios_simulator_version` build setting and then falls back to the
latest supported version.
""",
        ),
        "post_action": attr.label(
            cfg = config.exec(exec_group = APPLE_MAC_EXEC_GROUP),
            executable = True,
            doc = """
A binary to run following test execution. Runs after testing but before test result handling and coverage processing. Sets the `$TEST_EXIT_CODE`, `$TEST_LOG_FILE`, and `$SIMULATOR_UDID` environment variables, the `$TEST_XCRESULT_BUNDLE_PATH` environment variable if the test run produces an XCResult bundle, and any other variables available to the test runner.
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
A binary to run prior to test execution. Runs after simulator creation. Sets the `$SIMULATOR_UDID` environment variable, in addition to any other variables available to the test runner.
""",
        ),
        "random": attr.bool(
            default = False,
            doc = """
Whether to run the tests in random order to identify unintended state
dependencies.
""",
        ),
        "reuse_simulator": attr.bool(
            default = True,
            doc = """
Toggle simulator reuse. The default behavior is to reuse an existing device of the same type and OS version. When disabled, a new simulator is created before testing starts and shutdown when the runner completes.
""",
        ),
        "screen_capture_format": attr.string(
            default = "",
            values = ["", "screenshots", "screenRecording"],
            doc = """
Controls the `PreferredScreenCaptureFormat` written into the generated xctestrun file (added in Xcode 15). One of:

* `""` (default): do not set the key, use Xcode's platform default.
* `"screenshots"`: capture screenshots only.
* `"screenRecording"`: capture a full screen recording of each UI test run, attached to the resulting `.xcresult` bundle.

Setting a non-empty value forces the runner onto the `xcodebuild test-without-building` path (the direct `xctest` path does not read the xctestrun file and cannot capture the screen) and forces an `.xcresult` bundle to be produced (the capture is only observable there). This attribute is only meaningful for UI tests.

Screen captures are system attachments, so setting this attribute requires `attachment_lifetime` to be `"keepAlways"` or `"deleteOnSuccess"` — with the default `"keepNever"` the capture would be discarded before it reaches the `.xcresult`, so the runner fails with an error.
""",
        ),
        "test_environment": attr.string_dict(
            doc = """
Optional dictionary with the environment variables that are to be propagated
into the XCTest invocation.
""",
        ),
        "xcodebuild_args": attr.string_list(
            doc = """
Arguments to pass to `xcodebuild` when running the test bundle. This means it
will always use `xcodebuild test-without-building` to run the test bundle.
""",
        ),
        "_test_template": attr.label(
            default = Label(
                "//apple/testing/default_runner:apple_xctestrun_runner.template.sh",
            ),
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
        "_xcode_config": attr.label(
            default = configuration_field(
                name = "xcode_config_label",
                fragment = "apple",
            ),
        ),
        "_xctestrun_template": attr.label(
            default = Label(
                "//apple/testing/default_runner:apple_xctestrun_runner.template.xctestrun",
            ),
            allow_single_file = True,
        ),
        "_xctrunner_entitlements_template": attr.label(
            default = Label(
                "//apple/testing/default_runner:xctrunner_entitlements.template.plist",
            ),
            allow_single_file = True,
        ),
    },
    outputs = {
        "test_runner_template": "%{name}.sh",
    },
    exec_groups = apple_toolchain_utils.use_apple_exec_group_toolchain(),
    fragments = ["apple", "objc"],
    doc = """
This rule creates an Apple test runner that uses xctestrun files to run hosted
simulator, device, and macOS tests, and uses xctest directly to run unhosted
simulator logic tests.

You can use this rule directly if you need to override 'device_type' or
'os_version', otherwise you can use the predefined runners:

```
"@rules_apple//apple/testing/default_runner:ios_xctestrun_ordered_runner"
```

or:

```
"@rules_apple//apple/testing/default_runner:ios_xctestrun_random_runner"
```

Depending on if you want random test ordering or not. Set these as the `runner`
attribute on your `ios_unit_test` target:

```bzl
ios_unit_test(
    name = "Tests",
    minimum_os_version = "15.5",
    runner = "@rules_apple//apple/testing/default_runner:ios_xctestrun_random_runner",
    deps = [":TestsLib"],
)
```

If you would like this test runner to generate xcresult bundles for your tests,
pass `--test_env=CREATE_XCRESULT_BUNDLE=1`. It is preferable to use the
`create_xcresult_bundle` on the test runner itself instead of this parameter.

This rule automatically handles running x86_64 tests on arm64 hosts. The only
exception is that if you want to generate xcresult bundles or run tests in
random order, the test must have a test host. This is because of a limitation
in Xcode.
""",
)
