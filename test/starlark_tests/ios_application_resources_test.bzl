# Copyright 2019 The Bazel Authors. All rights reserved.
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

"""apple_bundle_version Starlark tests."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "asserts",
    "unittest",
)
load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_apple_support//xcode:providers.bzl",
    "XcodeVersionInfo",
)
load(
    "//apple:providers.bzl",
    "AppleResourceInfo",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_warnings_as_errors_test",
    "make_analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:resource_deduplication_helpers.bzl",
    "analysis_resource_owners_identity_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

_disallow_asset_catalog_collisions_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.allow_asset_catalog_collisions: False,
        "//command_line_option:macos_cpus": "arm64",
    },
)

_locales_it_and_sw_warnings_as_errors_failure_test = make_analysis_failure_message_test(
    config_settings = {
        build_settings_labels.locales_to_include: "it,sw",
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
)

_locales_all_and_sw_warnings_as_errors_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.locales_to_include: "en,fr,it,sw",
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

_warnings_as_errors_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

def _datamodel_processed_parent_dir_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)

    if AppleResourceInfo not in target_under_test:
        analysistest.fail(env, "Expected AppleResourceInfo provider on target.")
        return analysistest.end(env)

    resource_info = target_under_test[AppleResourceInfo]
    if not hasattr(resource_info, "processed"):
        analysistest.fail(env, "Expected AppleResourceInfo.processed to be populated.")
        return analysistest.end(env)

    processed_entries = []
    for parent_dir, _, files in resource_info.processed:
        for f in files.to_list():
            processed_entries.append((parent_dir, f))

    for expected_suffix, expected_parent_dir in ctx.attr.expected_processed_entries.items():
        matched = [
            (parent_dir, f)
            for parent_dir, f in processed_entries
            if f.short_path.endswith(expected_suffix)
        ]
        if not matched:
            analysistest.fail(
                env,
                "Expected file ending with '{}' in AppleResourceInfo.processed, got: {}".format(
                    expected_suffix,
                    [(p, f.short_path) for p, f in processed_entries],
                ),
            )
            continue
        for parent_dir, f in matched:
            if (parent_dir or "") != expected_parent_dir:
                analysistest.fail(
                    env,
                    "Expected parent_dir {} for '{}' in AppleResourceInfo.processed, got: {}".format(
                        repr(expected_parent_dir),
                        expected_suffix,
                        repr(parent_dir),
                    ),
                )
            expect_dir = expected_suffix.endswith(".momd")
            if f.is_directory != expect_dir:
                analysistest.fail(
                    env,
                    "Expected is_directory={} for '{}', got: {}".format(
                        expect_dir,
                        f.short_path,
                        f.is_directory,
                    ),
                )

    mom_actions = [a for a in target_under_test.actions if a.mnemonic == "MomCompile"]
    if not mom_actions:
        analysistest.fail(env, "Expected at least one MomCompile action on target.")
        return analysistest.end(env)

    for action in mom_actions:
        outputs = action.outputs.to_list()
        if len(outputs) != 1:
            analysistest.fail(env, "Expected 1 MomCompile output, got: {}".format(outputs))
            continue
        output_file = outputs[0]
        argv = action.argv
        expected_nonempty_dir = (
            "{}/{}".format(output_file.path, output_file.basename) if output_file.is_directory else output_file.dirname
        )
        nonempty_idx = -1
        for i, arg in enumerate(argv):
            if arg == "--xctoolrunner_assert_nonempty_dir":
                nonempty_idx = i
                break
        if nonempty_idx < 0 or nonempty_idx + 1 >= len(argv):
            analysistest.fail(
                env,
                "Missing --xctoolrunner_assert_nonempty_dir in MomCompile argv: {}".format(argv),
            )
        elif argv[nonempty_idx + 1] != expected_nonempty_dir:
            analysistest.fail(
                env,
                "Expected --xctoolrunner_assert_nonempty_dir={}, got {} in {}".format(
                    expected_nonempty_dir,
                    argv[nonempty_idx + 1],
                    argv,
                ),
            )

        expected_output_suffix = (
            "{}/{}".format(output_file.path, output_file.basename) if output_file.is_directory else output_file.path
        )
        if not argv[-1].endswith(expected_output_suffix):
            analysistest.fail(
                env,
                "Expected MomCompile output arg to end with '{}', got '{}'".format(
                    expected_output_suffix,
                    argv[-1],
                ),
            )

    return analysistest.end(env)

_datamodel_processed_parent_dir_test = analysistest.make(
    _datamodel_processed_parent_dir_test_impl,
    attrs = {
        "expected_processed_entries": attr.string_dict(mandatory = True),
    },
    config_settings = {
        "//command_line_option:platforms": "//buildenv/platforms/apple/simulator:ios_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_opt_analysis_failure_message_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
)

def _make_fake_args():
    values = []

    def _add(*args):
        values.extend(args)

    def _add_all(items, before_each = None, expand_directories = True, format_each = None):
        for item in items:
            if expand_directories and getattr(item, "is_directory", False):
                fail("Directory File passed to add_all without expand_directories = False: {}".format(item))
            value = item.path if hasattr(item, "path") else item
            if format_each != None:
                value = format_each % value
            if before_each != None:
                values.append(before_each)
            values.append(value)

    return struct(add = _add, add_all = _add_all, values = values)

def _make_fake_actions(recorded_runs):
    return struct(
        args = _make_fake_args,
        run = lambda **kwargs: recorded_runs.append(kwargs),
    )

def _make_mock_xcode(version):
    return struct(
        execution_info = lambda: {"requires-darwin": ""},
        sdk_version_for_platform = lambda _platform: apple_common.dotted_version("27.0"),
        xcode_version = lambda: version,
    )

def _ibtool_actool_sandbox_execution_requirements_unit_test_impl(ctx):
    env = unittest.begin(ctx)

    cases = [
        (apple_common.dotted_version("26.6"), True),
        (apple_common.dotted_version("26.6.0.17F113"), True),
        (apple_common.dotted_version("26.9.9"), True),
        (apple_common.dotted_version("27.0a1"), True),
        (apple_common.dotted_version("27"), False),
        (apple_common.dotted_version("27.0"), False),
        (apple_common.dotted_version("27.0.0"), False),
        (apple_common.dotted_version("27.0.0.27A5228h"), False),
        (apple_common.dotted_version("27.0.0.27A266a"), False),
        (apple_common.dotted_version("27.1.0.27A9275"), False),
        (apple_common.dotted_version("27.2.0.27B52"), False),
        (apple_common.dotted_version("28.0"), False),
    ]
    fake_build_settings = struct(
        allow_asset_catalog_collisions = False,
        thin_for_device_model = None,
        thin_for_os_version = None,
    )

    for version, expect_no_sandbox in cases:
        recorded_runs = []
        fake_actions = _make_fake_actions(recorded_runs)
        platform_prerequisites = struct(
            apple_platform_info = struct(platform = apple_support.platform.ios_simulator),
            device_families = ["iphone"],
            minimum_os = "15.0",
            platform = apple_support.platform.ios_simulator,
            platform_type = "ios",
            xcode_version_config = _make_mock_xcode(version),
        )

        resource_actions.compile_asset_catalog(
            actions = fake_actions,
            asset_files = [
                struct(path = "pkg/Assets.xcassets/img.imageset/Contents.json"),
                struct(path = "pkg/AppIcon.icon/icon.json"),
            ],
            build_settings = fake_build_settings,
            bundle_id = "com.google.example",
            mac_exec_group = "apple_mac",
            output_dir = struct(path = "out/xcassets"),
            output_plist = struct(path = "out/xcassets-info.plist"),
            platform_prerequisites = platform_prerequisites,
            primary_icon_name = None,
            product_type = "com.apple.product-type.application",
            xctoolrunner = "xctoolrunner",
        )
        resource_actions.compile_storyboard(
            actions = fake_actions,
            input_file = struct(path = "pkg/main.storyboard", short_path = "pkg/main.storyboard"),
            mac_exec_group = "apple_mac",
            output_dir = struct(path = "out/main.storyboardc", dirname = "out"),
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = "xctoolrunner",
            swift_module = "MyModule",
        )
        resource_actions.link_storyboards(
            actions = fake_actions,
            mac_exec_group = "apple_mac",
            output_dir = struct(path = "out/linked", dirname = "out"),
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = "xctoolrunner",
            storyboardc_dirs = [
                struct(path = "out/main.storyboardc", is_directory = True),
                struct(path = "out/launch.storyboardc", is_directory = True),
            ],
        )
        resource_actions.compile_xib(
            actions = fake_actions,
            input_file = struct(path = "pkg/view.xib", short_path = "pkg/view.xib"),
            mac_exec_group = "apple_mac",
            output_dir = struct(path = "out/view", dirname = "out"),
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = "xctoolrunner",
            swift_module = "MyModule",
        )

        asserts.equals(
            env,
            ["AssetCatalogCompile", "StoryboardCompile", "StoryboardLink", "XibCompile"],
            [run["mnemonic"] for run in recorded_runs],
        )
        expected_exec_reqs = {"requires-darwin": ""}
        expected_env = {
            "APPLE_SDK_PLATFORM": "iPhoneSimulator",
            "APPLE_SDK_VERSION_OVERRIDE": "27.0",
            "SWIFT_DETERMINISTIC_HASHING": "1",
            "XCODE_VERSION_OVERRIDE": str(version),
        }
        if expect_no_sandbox:
            expected_exec_reqs["no-sandbox"] = "1"
        else:
            expected_env["IBToolNeverDeque"] = "1"
        expected_paths_by_mnemonic = {
            "AssetCatalogCompile": [
                "out/xcassets",
                "out/xcassets-info.plist",
                "pkg/Assets.xcassets",
            ],
            "StoryboardCompile": [
                "out",
                "pkg/main.storyboard",
            ],
            "StoryboardLink": [
                "out/linked",
                "out/main.storyboardc",
                "out/launch.storyboardc",
            ],
            "XibCompile": [
                "out/view/view.nib",
                "pkg/view.xib",
            ],
        }
        for run in recorded_runs:
            asserts.equals(
                env,
                expected_exec_reqs,
                run["execution_requirements"],
                "Unexpected execution_requirements for {} with Xcode {}".format(
                    run["mnemonic"],
                    version,
                ),
            )
            asserts.equals(
                env,
                expected_env,
                run["env"],
                "Unexpected env for {} with Xcode {}".format(
                    run["mnemonic"],
                    version,
                ),
            )
            argv = run["arguments"][0].values
            absolute_args = [arg for arg in argv if arg.startswith("[ABSOLUTE]")]
            expected_paths = expected_paths_by_mnemonic[run["mnemonic"]]
            if expect_no_sandbox:
                asserts.equals(
                    env,
                    ["[ABSOLUTE]" + path for path in expected_paths],
                    absolute_args,
                    "Unexpected '[ABSOLUTE]' args in {} argv for Xcode {} (got {})".format(
                        run["mnemonic"],
                        version,
                        argv,
                    ),
                )
            else:
                asserts.equals(
                    env,
                    [],
                    absolute_args,
                    "Did not expect '[ABSOLUTE]' args in {} argv for Xcode {} (got {})".format(
                        run["mnemonic"],
                        version,
                        absolute_args,
                    ),
                )
                for path in expected_paths:
                    asserts.true(
                        env,
                        path in argv,
                        "Expected relative '{}' in {} argv for Xcode {} (got {})".format(
                            path,
                            run["mnemonic"],
                            version,
                            argv,
                        ),
                    )
            if run["mnemonic"] == "AssetCatalogCompile":
                asserts.true(
                    env,
                    "--icon-bundle" in argv,
                    "Expected '--icon-bundle' in AssetCatalogCompile argv for Xcode {} (got {})".format(
                        version,
                        argv,
                    ),
                )
                icon_idx = argv.index("--icon-bundle")
                compile_idx = argv.index("--compile")
                asserts.true(
                    env,
                    icon_idx < compile_idx,
                    "Expected '--icon-bundle' before '--compile' for Xcode {} (got {})".format(
                        version,
                        argv,
                    ),
                )
                asserts.equals(
                    env,
                    "pkg/AppIcon.icon",
                    argv[icon_idx + 1],
                    "Expected relative '--icon-bundle' arg for Xcode {} (got {})".format(
                        version,
                        argv,
                    ),
                )
                asserts.equals(
                    env,
                    [],
                    [arg for arg in argv[compile_idx:] if ".icon" in arg],
                    "Did not expect positional '.icon' arg after '--compile' for Xcode {} (got {})".format(
                        version,
                        argv,
                    ),
                )

    return unittest.end(env)

_ibtool_actool_sandbox_execution_requirements_unit_test = unittest.make(
    _ibtool_actool_sandbox_execution_requirements_unit_test_impl,
)

def _actool_icon_bundle_args_unit_test_impl(ctx):
    env = unittest.begin(ctx)
    fake_build_settings = struct(
        allow_asset_catalog_collisions = False,
        thin_for_device_model = None,
        thin_for_os_version = None,
    )

    def _run_actool(*, asset_files, minimum_os, primary_icon_name, version):
        recorded_runs = []
        platform_prerequisites = struct(
            apple_platform_info = struct(platform = apple_support.platform.ios_simulator),
            device_families = ["iphone"],
            minimum_os = minimum_os,
            platform = apple_support.platform.ios_simulator,
            platform_type = "ios",
            xcode_version_config = _make_mock_xcode(version),
        )
        resource_actions.compile_asset_catalog(
            actions = _make_fake_actions(recorded_runs),
            asset_files = asset_files,
            build_settings = fake_build_settings,
            bundle_id = "com.google.example",
            mac_exec_group = "apple_mac",
            output_dir = struct(path = "out/xcassets"),
            output_plist = struct(path = "out/xcassets-info.plist"),
            platform_prerequisites = platform_prerequisites,
            primary_icon_name = primary_icon_name,
            product_type = "com.apple.product-type.application",
            xctoolrunner = "xctoolrunner",
        )
        asserts.equals(env, 1, len(recorded_runs))
        return recorded_runs[0]

    # Case 1: .xcassets only should not emit --icon-bundle.
    xcassets_only_run = _run_actool(
        asset_files = [
            struct(path = "pkg/Assets.xcassets/img.imageset/Contents.json"),
        ],
        minimum_os = "26.0",
        primary_icon_name = None,
        version = apple_common.dotted_version("27.0.0.27A266a"),
    )
    xcassets_only_argv = xcassets_only_run["arguments"][0].values
    asserts.false(env, "--icon-bundle" in xcassets_only_argv)
    asserts.equals(env, [], [arg for arg in xcassets_only_argv if arg.startswith("[ABSOLUTE]")])
    compile_idx = xcassets_only_argv.index("--compile")
    asserts.equals(
        env,
        ["--compile", "out/xcassets"],
        xcassets_only_argv[compile_idx:][:2],
    )
    asserts.equals(
        env,
        "pkg/Assets.xcassets",
        xcassets_only_argv[compile_idx:][-1],
    )

    # Case 2: .icon only with multiple leaf files should emit one --icon-bundle before --compile
    # and no positional .icon arg across Xcode 26.6 and 27.0+.
    for version, expect_no_sandbox in [
        (apple_common.dotted_version("26.6.0.17F113"), True),
        (apple_common.dotted_version("27.0.0.27A266a"), False),
    ]:
        icon_only_run = _run_actool(
            asset_files = [
                struct(path = "pkg/AppIcon.icon/icon.json"),
                struct(path = "pkg/AppIcon.icon/Assets/layer.png"),
            ],
            minimum_os = "26.0",
            primary_icon_name = None,
            version = version,
        )
        expected_prefix = "[ABSOLUTE]" if expect_no_sandbox else ""
        icon_only_argv = icon_only_run["arguments"][0].values
        expected_abs = (
            [
                "[ABSOLUTE]out/xcassets",
                "[ABSOLUTE]out/xcassets-info.plist",
            ] if expect_no_sandbox else []
        )
        asserts.equals(
            env,
            expected_abs,
            [arg for arg in icon_only_argv if arg.startswith("[ABSOLUTE]")],
        )
        compile_idx = icon_only_argv.index("--compile")
        pre_compile = icon_only_argv[:compile_idx]
        post_compile = icon_only_argv[compile_idx:]
        asserts.equals(
            env,
            1,
            len([arg for arg in pre_compile if arg == "--icon-bundle"]),
        )
        asserts.equals(env, ["--icon-bundle", "pkg/AppIcon.icon"], pre_compile[-2:])
        asserts.equals(env, [], [arg for arg in post_compile if ".icon" in arg])
        asserts.equals(
            env,
            ["--compile", expected_prefix + "out/xcassets"],
            post_compile[:2],
        )
        asserts.equals(
            env,
            ["--output-partial-info-plist", expected_prefix + "out/xcassets-info.plist"],
            post_compile[-2:],
        )
        asserts.equals(
            env,
            expect_no_sandbox,
            "no-sandbox" in icon_only_run["execution_requirements"],
        )
        asserts.equals(
            env,
            None if expect_no_sandbox else "1",
            icon_only_run["env"].get("IBToolNeverDeque"),
        )

    # Case 3: Interleaved .xcassets and multiple .icon bundles across Xcode 26.6 and 27.0+.
    for version, expect_no_sandbox in [
        (apple_common.dotted_version("26.6.0.17F113"), True),
        (apple_common.dotted_version("27.0.0.27A266a"), False),
    ]:
        mixed_run = _run_actool(
            asset_files = [
                struct(path = "pkg/Assets.xcassets/img.imageset/Contents.json"),
                struct(path = "pkg/AppIcon.icon/icon.json"),
                struct(path = "pkg/AppIcon.icon/Assets/layer.png"),
                struct(path = "pkg/Extra.xcassets/other.imageset/Contents.json"),
                struct(path = "pkg/AltIcon.icon/icon.json"),
                struct(path = "pkg/AltIcon.icon/Assets/alt.png"),
            ],
            minimum_os = "26.0",
            primary_icon_name = "AppIcon",
            version = version,
        )
        expected_prefix = "[ABSOLUTE]" if expect_no_sandbox else ""
        mixed_argv = mixed_run["arguments"][0].values
        compile_idx = mixed_argv.index("--compile")
        pre_compile = mixed_argv[:compile_idx]
        post_compile = mixed_argv[compile_idx:]
        asserts.equals(
            env,
            2,
            len([arg for arg in pre_compile if arg == "--icon-bundle"]),
        )
        asserts.equals(
            env,
            [
                "--icon-bundle",
                "pkg/AppIcon.icon",
                "--icon-bundle",
                "pkg/AltIcon.icon",
            ],
            pre_compile[-4:],
        )
        asserts.equals(env, [], [arg for arg in post_compile if ".icon" in arg])
        asserts.equals(
            env,
            ["--compile", expected_prefix + "out/xcassets"],
            post_compile[:2],
        )
        asserts.equals(
            env,
            "AppIcon",
            post_compile[post_compile.index("--app-icon") + 1],
        )
        asserts.equals(
            env,
            "AltIcon",
            post_compile[post_compile.index("--alternate-app-icon") + 1],
        )
        asserts.equals(
            env,
            expected_prefix + "out/xcassets-info.plist",
            post_compile[post_compile.index("--output-partial-info-plist") + 1],
        )
        asserts.equals(
            env,
            [
                expected_prefix + "pkg/Assets.xcassets",
                expected_prefix + "pkg/Extra.xcassets",
            ],
            post_compile[-2:],
        )
        asserts.equals(
            env,
            expect_no_sandbox,
            "no-sandbox" in mixed_run["execution_requirements"],
        )
        asserts.equals(
            env,
            None if expect_no_sandbox else "1",
            mixed_run["env"].get("IBToolNeverDeque"),
        )

    # Case 4: Leading-dash .icon bundle path is forwarded directly after --icon-bundle.
    dash_icon_run = _run_actool(
        asset_files = [
            struct(path = "-DashIcon.icon/icon.json"),
        ],
        minimum_os = "26.0",
        primary_icon_name = None,
        version = apple_common.dotted_version("27.0.0.27A266a"),
    )
    dash_icon_argv = dash_icon_run["arguments"][0].values
    asserts.equals(env, [], [arg for arg in dash_icon_argv if arg.startswith("[ABSOLUTE]")])
    compile_idx = dash_icon_argv.index("--compile")
    pre_compile = dash_icon_argv[:compile_idx]
    post_compile = dash_icon_argv[compile_idx:]
    asserts.equals(
        env,
        1,
        len([arg for arg in pre_compile if arg == "--icon-bundle"]),
    )
    asserts.equals(env, ["--icon-bundle", "-DashIcon.icon"], pre_compile[-2:])
    asserts.equals(env, [], [arg for arg in post_compile if ".icon" in arg])
    asserts.equals(
        env,
        "-DashIcon",
        post_compile[post_compile.index("--app-icon") + 1],
    )

    return unittest.end(env)

_actool_icon_bundle_args_unit_test = unittest.make(
    _actool_icon_bundle_args_unit_test_impl,
)

def _ibtool_actool_sandbox_actions_test_impl(ctx):
    env = analysistest.begin(ctx)
    xcode_version = ctx.attr._xcode_config[XcodeVersionInfo].xcode_version()
    expect_no_sandbox = xcode_version < apple_common.dotted_version("27.0")

    output_flag_by_mnemonic = {
        "AssetCatalogCompile": "--compile",
        "StoryboardCompile": "--compilation-directory",
        "StoryboardLink": "--link",
        "XibCompile": "--compile",
    }
    input_ext_by_mnemonic = {
        "AssetCatalogCompile": ".xcassets",
        "StoryboardCompile": ".storyboard",
        "StoryboardLink": ".storyboardc",
        "XibCompile": ".xib",
    }
    target_actions = analysistest.target_actions(env)
    for mnemonic in ctx.attr.target_mnemonics:
        matching_actions = [a for a in target_actions if a.mnemonic == mnemonic]
        asserts.true(
            env,
            bool(matching_actions),
            "Could not find any matching actions for mnemonic: {}".format(mnemonic),
        )
        output_flag = output_flag_by_mnemonic[mnemonic]
        input_ext = input_ext_by_mnemonic[mnemonic]
        for action in matching_actions:
            asserts.equals(
                env,
                "1",
                action.env.get("SWIFT_DETERMINISTIC_HASHING"),
                "Expected 'SWIFT_DETERMINISTIC_HASHING': '1' on {} (got {})".format(
                    mnemonic,
                    action.env,
                ),
            )
            absolute_args = [arg for arg in action.argv if arg.startswith("[ABSOLUTE]")]
            asserts.true(
                env,
                output_flag in action.argv,
                "Expected '{}' in {} argv (got {})".format(output_flag, mnemonic, action.argv),
            )
            output_flag_idx = action.argv.index(output_flag)
            asserts.true(
                env,
                output_flag_idx + 1 < len(action.argv),
                "Expected value after '{}' in {} argv (got {})".format(
                    output_flag,
                    mnemonic,
                    action.argv,
                ),
            )
            output_arg = action.argv[output_flag_idx + 1]
            expected_path_args = [output_arg]
            if mnemonic == "AssetCatalogCompile":
                icon_bundle_args = []
                for idx, arg in enumerate(action.argv):
                    if arg == "--icon-bundle":
                        asserts.true(
                            env,
                            idx < output_flag_idx and idx + 1 < len(action.argv),
                            "Expected '--icon-bundle <path>' before '--compile' on {} (got {})".format(
                                mnemonic,
                                action.argv,
                            ),
                        )
                        icon_arg = action.argv[idx + 1]
                        icon_bundle_args.append(icon_arg)
                        asserts.true(
                            env,
                            bool(icon_arg) and
                            not icon_arg.startswith("[ABSOLUTE]") and
                            not icon_arg.startswith("/"),
                            "Expected relative '--icon-bundle' arg on {} for Xcode {} (got {})".format(
                                mnemonic,
                                xcode_version,
                                icon_arg,
                            ),
                        )
                asserts.equals(
                    env,
                    ctx.attr.expected_icon_bundle_count,
                    len(icon_bundle_args),
                    "Unexpected '--icon-bundle' count on {} for Xcode {} (got {})".format(
                        mnemonic,
                        xcode_version,
                        action.argv,
                    ),
                )
                asserts.equals(
                    env,
                    [],
                    [arg for arg in action.argv[output_flag_idx:] if arg.endswith(".icon")],
                    "Did not expect positional '.icon' args after '--compile' on {} (got {})".format(
                        mnemonic,
                        action.argv,
                    ),
                )
                if "--output-partial-info-plist" in action.argv:
                    plist_flag_idx = action.argv.index("--output-partial-info-plist")
                    asserts.true(
                        env,
                        plist_flag_idx + 1 < len(action.argv),
                        "Expected value after '--output-partial-info-plist' on {} (got {})".format(
                            mnemonic,
                            action.argv,
                        ),
                    )
                    expected_path_args.append(action.argv[plist_flag_idx + 1])
            input_args = [arg for arg in action.argv if arg.endswith(input_ext)]
            asserts.true(
                env,
                bool(input_args) or (
                    mnemonic == "AssetCatalogCompile" and
                    ctx.attr.expected_icon_bundle_count > 0
                ),
                "Expected '{}' path args on {} for Xcode {} (got {})".format(
                    input_ext,
                    mnemonic,
                    xcode_version,
                    action.argv,
                ),
            )
            expected_path_args.extend(input_args)
            if expect_no_sandbox:
                asserts.equals(
                    env,
                    "1",
                    action.execution_info.get("no-sandbox"),
                    "Expected 'no-sandbox': '1' on {} (got {})".format(
                        mnemonic,
                        action.execution_info,
                    ),
                )
                asserts.false(
                    env,
                    "IBToolNeverDeque" in action.env,
                    "Did not expect 'IBToolNeverDeque' on {} (got {})".format(
                        mnemonic,
                        action.env,
                    ),
                )
                for path_arg in expected_path_args:
                    asserts.true(
                        env,
                        path_arg.startswith("[ABSOLUTE]"),
                        "Expected '[ABSOLUTE]' on {} path arg for Xcode {} (got {})".format(
                            mnemonic,
                            xcode_version,
                            path_arg,
                        ),
                    )
                asserts.equals(
                    env,
                    expected_path_args,
                    absolute_args,
                    "Unexpected '[ABSOLUTE]' path args on {} for Xcode {} (got {})".format(
                        mnemonic,
                        xcode_version,
                        action.argv,
                    ),
                )
            else:
                asserts.false(
                    env,
                    "no-sandbox" in action.execution_info,
                    "Did not expect 'no-sandbox' on {} (got {})".format(
                        mnemonic,
                        action.execution_info,
                    ),
                )
                asserts.equals(
                    env,
                    "1",
                    action.env.get("IBToolNeverDeque"),
                    "Expected 'IBToolNeverDeque': '1' on {} (got {})".format(
                        mnemonic,
                        action.env,
                    ),
                )
                asserts.equals(
                    env,
                    [],
                    absolute_args,
                    "Did not expect '[ABSOLUTE]' path args on {} for Xcode {} (got {})".format(
                        mnemonic,
                        xcode_version,
                        absolute_args,
                    ),
                )
                for path_arg in expected_path_args:
                    asserts.true(
                        env,
                        bool(path_arg) and not path_arg.startswith("/"),
                        "Expected relative path arg on {} for Xcode {} (got {})".format(
                            mnemonic,
                            xcode_version,
                            path_arg,
                        ),
                    )

    return analysistest.end(env)

_ibtool_actool_sandbox_actions_test = analysistest.make(
    _ibtool_actool_sandbox_actions_test_impl,
    attrs = apple_support.action_required_attrs() | {
        "expected_icon_bundle_count": attr.int(default = 0),
        "target_mnemonics": attr.string_list(mandatory = True),
    },
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
    },
)

def ios_application_resources_test_suite(name):
    """Test suite for apple_bundle_version.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Tests that various nonlocalized resource types are bundled correctly with the application (at
    # the top-level, rather than inside an .lproj directory)and that they're built when the app
    # specifies that it's to be built exclusively for iPhone.
    archive_contents_test(
        name = "{}_non_localized_processed_resources_iphone_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        contains = [
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/mapping_model.cdm",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/sample.png",
            "$BUNDLE_ROOT/view_ios.nib",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that various nonlocalized resource types are bundled correctly with the application
    # (at the top-level, rather than inside an .lproj directory) and that they're built when the app
    # specifies that it's to be built exclusively for iPad.
    archive_contents_test(
        name = "{}_non_localized_processed_resources_ipad_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        contains = [
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/mapping_model.cdm",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/sample.png",
            "$BUNDLE_ROOT/view_ios.nib",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ipad_only_app",
        tags = [name],
    )

    # Tests that various xib files can be used as launch_storyboards. As of Xcode 14.3.1, xibs
    # targeting the oldest supported iOS output a single binary nib supporting iPad and iPhones,
    # unlike past versions that could provide a "nib bundle" with separate binary nibs for iPad and
    # iPhone.
    archive_contents_test(
        name = "{}_xib_as_launchscreen_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/launch_screen_ios.nib",
        ],
        not_contains = [
            "$BUNDLE_ROOT/launch_screen_ios~iphone.nib/runtime.nib",
            "$BUNDLE_ROOT/launch_screen_ios~ipad.nib/runtime.nib",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_launch_storyboard_as_xib",
        tags = [name],
    )

    # Tests that empty strings files can be processed.
    archive_contents_test(
        name = "{}_empty_strings_files_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/empty.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests bundling a Resources folder as top level should fail with a nice message.
    analysis_failure_message_test(
        name = "{}_invalid_top_level_directory_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_structured_resources_in_resources_folder",
        expected_error = "For ios bundles, the following top level directories are invalid (case-insensitive): resources",
        tags = [name],
    )

    # Tests bundling generated resources within structured resources should fail with a nice
    # message.
    analysis_failure_message_test(
        name = "{}_invalid_resources_in_structured_resources".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_processed_resources_in_structured_resources",
        expected_error = "Error: Found ignored resource providers for target " +
                         "//test/starlark_tests/resources:processed_resources_in_structured_resources. " +
                         "Check that there are no processed resource targets being referenced by " +
                         "structured_resources.",
        tags = [name],
    )

    # Tests that various localized resource types are bundled correctly with the
    # application (preserving their parent .lproj directory).
    archive_contents_test(
        name = "{}_localized_processed_resources_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        contains = [
            "$BUNDLE_ROOT/it.lproj/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/it.lproj/view_ios.nib",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/localized.plist",
        ],
        plist_test_file = "$BUNDLE_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0": "app_icon60x60",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests the new icon composer bundles for Xcode 26.
    archive_contents_test(
        name = "{}_icon_composer_app_icons_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundle",
        contains = [
            "$BUNDLE_ROOT/Assets.car",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName": "app_icon",
        },
        tags = [
            name,
        ],
    )

    # Tests multiple Icon Composer .icon bundles (primary + alternate) compiled alongside
    # .xcassets resources.
    archive_contents_test(
        name = "{}_icon_bundles_and_xcassets_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundles_and_xcassets",
        contains = [
            "$BUNDLE_ROOT/Assets.car",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName": "app_icon",
            "CFBundleIcons:CFBundleAlternateIcons:app_icon-bazel:CFBundleIconName": "app_icon-bazel",
        },
        text_test_file = "$BUNDLE_ROOT/Assets.car",
        text_test_values = [
            "app_icon",
            "app_icon-bazel",
            "star_iphone",
        ],
        tags = [
            name,
        ],
    )

    # Test a failure when the new icon composer bundles for Xcode 26 are mixed with a set of asset \
    # catalog icons.
    analysis_failure_message_test(
        name = "{}_icon_composer_and_asset_catalog_app_icons_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundle_and_xcassets_app_icons",
        expected_error = """
Found .appiconset files among the assigned app_icons, which are ignored when Icon Composer .icon \
bundles are present.""",
        tags = [
            name,
        ],
    )

    # Tests that icon bundles alone will generate legacy assets when the minimum_os_version is lower
    # than 26.0.
    archive_contents_test(
        name = "{}_icon_bundles_for_minimum_os_version_below_26_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundle_only_for_low_minimum_os_version",
        contains = [
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/app_icon76x76@2x~ipad.png",
            "$BUNDLE_ROOT/app_icon60x60@2x.png",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0": "app_icon60x60",
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName": "app_icon",
        },
        tags = [
            name,
        ],
    )

    # Tests that icon composer icons must be provided when the minimum_os_version is 26.0 or higher.
    analysis_failure_message_test(
        name = "{}_legacy_app_icons_for_minimum_os_version_26_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_xcassets_for_ios_26",
        expected_error = """
Legacy .appiconset files should not be used on iOS/macOS/watchOS 26+.

These platforms prefer Icon Composer .icon bundles. .appiconset files are only needed for rendering icons in iOS/macOS/watchOS prior to 26.

Found the following legacy .appiconset files: """,
        tags = [
            name,
        ],
    )

    # Test a failure when new icon composer bundles for Xcode 26 are mixed with a set of asset
    # catalog icons in an iOS app that provides alternate app icons.
    analysis_failure_message_test(
        name = "{}_icon_composer_and_asset_catalog_app_icons_with_alternate_app_icons_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_alternate_app_icons_with_full_icon_bundle_coverage",
        expected_error = """
Found .appiconset files among the assigned app_icons, which are ignored when Icon Composer .icon \
bundles are present.""",
        tags = [
            name,
        ],
    )

    # Tests that the launch storyboard is bundled with the application and that
    # the bundler inserts the correct key/value into Info.plist.
    archive_contents_test(
        name = "{}_launch_storyboard_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/launch_screen_ios.storyboardc/",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "UILaunchStoryboardName": "launch_screen_ios",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that when a launch storyboard is not bundled with the application that the bundler
    # inserts the correct key/value into Info.plist.
    archive_contents_test(
        name = "{}_default_launch_screen_test".format(name),
        build_type = "device",
        not_contains = [
            "$BUNDLE_ROOT/launch_screen_ios.storyboardc/",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "UILaunchScreen": "*",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_default_launch_screen",
        tags = [name],
    )

    # Test that when alternate app icons are declared alongside the primary app icon, that they are
    # bundled in expected locations with the app, that they are embedded within the plist
    # referencing their file names, and that they are also bundled within the asset catalog for the
    # application.
    archive_contents_test(
        name = "{}_alt_app_icons_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_alternate_app_icons",
        contains = [
            "$BUNDLE_ROOT/app_icon60x60@2x.png",
            "$BUNDLE_ROOT/app_icon76x76@2x~ipad.png",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0": "app_icon",
            "CFBundleIcons:CFBundleAlternateIcons:CFBundleIconFiles:0": "app_icon-bazel",
        },
        text_test_file = "$BUNDLE_ROOT/Assets.car",
        text_test_values = ["app_icon", "app_icon-bazel"],
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_alt_app_icons_missing_primary_icon_name_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_alternate_app_icons_without_primary",
        expected_error = """
Found multiple app icons among the asset catalogs with no primary_app_icon assigned.

If you intend to assign multiple app icons to this target, please declare which of these is \
intended to be the primary app icon with the primary_app_icon attribute on the rule itself.""",
        tags = [name],
    )

    # Test that when the primary app icon has dark mode and tinted variants, that the legacy icons
    # are still bundled in expected locations with the app, that the legacy icons are embedded
    # within the plist referencing their file names, and that they are also bundled within the asset
    # catalog for the application.
    archive_contents_test(
        name = "{}_dark_and_tinted_app_icons_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_dark_and_tinted_app_icons",
        contains = [
            "$BUNDLE_ROOT/app_icon60x60@2x.png",
            "$BUNDLE_ROOT/app_icon76x76@2x~ipad.png",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0": "app_icon",
        },
        text_test_file = "$BUNDLE_ROOT/Assets.car",
        text_test_values = [
            "Bazel_logo.png",
            "Bazel_dark_logo.png",
            "Bazel_tinted_logo.png",
            "UIAppearanceDark",
            "ISAppearanceTintable",
        ],
        tags = [
            name,
        ],
    )

    # Tests that apple_bundle_import files are bundled correctly with the application.
    archive_contents_test(
        name = "{}_apple_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/basic.bundle/should_be_binary.strings",
            "$BUNDLE_ROOT/basic.bundle/should_be_binary.plist",
        ],
        contains = [
            "$BUNDLE_ROOT/basic.bundle/nested/should_be_nested.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that apple_bundle_import files are bundled correctly with the
    # application if the files have an owner-relative path that begins with
    # something other than the bundle name (for example, "foo/Bar.bundle/..."
    # instead of "Bar.bundle/..."). The path inside the bundle should start from the
    # .bundle segment, not earlier.
    archive_contents_test(
        name = "{}_nested_apple_bundle_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/nested.bundle/should_be_binary.strings",
        ],
        contains = [
            "$BUNDLE_ROOT/nested.bundle/nested/should_be_nested.strings",
        ],
        not_contains = [
            "$BUNDLE_ROOT/nested_bundle/nested.bundle/should_be_binary.strings",
            "$BUNDLE_ROOT/nested_bundle/nested.bundle/nested/should_be_nested.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that an apple_bundle_import target combining checked-in and generated files in the same
    # .bundle directory succeeds when building a multi-architecture ("fat") binary.
    archive_contents_test(
        name = "{}_apple_bundle_import_with_generated_file_fat_build_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": ["x86_64", "sim_arm64"],
        },
        contains = [
            "$BUNDLE_ROOT/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/basic.bundle/generated_bundle_file.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_bundle_import_with_generated_file",
        tags = [name],
    )

    # Tests that an apple_bundle_import target referencing files from multiple differently named
    # .bundle directories fails analysis with a clear error message.
    analysis_failure_message_test(
        name = "{}_apple_bundle_import_multiple_bundles_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_bundles_in_bundle_import",
        expected_error = """
Error: Expected only one .bundle directory in bundle_imports for \
//test/starlark_tests/resources:multiple_bundles_import, \
but found multiple .bundle paths instead:

- third_party/bazel_rules/rules_apple/test/starlark_tests/resources/basic.bundle
- third_party/bazel_rules/rules_apple/test/starlark_tests/resources/nested_bundle/nested.bundle

Each apple_bundle_import target must reference files from a single .bundle directory path.""",
        tags = [name],
    )

    # Tests that an apple_bundle_import target referencing files from two similarly named .bundle
    # directories at different workspace paths fails analysis with a clear error message.
    analysis_failure_message_test(
        name = "{}_apple_bundle_import_similarly_named_bundles_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_similarly_named_bundles_in_bundle_import",
        expected_error = """
Error: Expected only one .bundle directory in bundle_imports for \
//test/starlark_tests/resources:similarly_named_bundles_import, \
but found multiple .bundle paths instead:

- third_party/bazel_rules/rules_apple/test/starlark_tests/resources/basic.bundle
- third_party/bazel_rules/rules_apple/test/testdata/resources/basic.bundle

Each apple_bundle_import target must reference files from a single .bundle directory path.""",
        tags = [name],
    )

    # Tests that apple_resource_bundle resources are compiled and bundled correctly
    # with the application. This test uses a bundle library with many types of
    # resources, both localized and nonlocalized, and also a nested bundle.
    archive_contents_test(
        name = "{}_apple_resource_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        plist_test_file = "$CONTENT_ROOT/bundle_library_ios.bundle/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "org.bazel.bundle-library-ios",
            "CFBundleName": "bundle_library_ios.bundle",
            "CFBundlePackageType": "BNDL",
            "TargetName": "bundle_library_ios",
        },
        contains = [
            "$BUNDLE_ROOT/bundle_library_ios.bundle/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/localized.strings",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/localized.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/view_ios.nib",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/mapping_model.cdm",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/view_ios.nib",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/nested.txt",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/generated.strings",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/should_be_binary.plist",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/should_be_binary.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that apple_resource_bundle resources are compiled and bundled correctly
    # with the application. This test uses a bundle library with many types of
    # resources, both localized and nonlocalized, and also a nested bundle.
    archive_contents_test(
        name = "{}_apple_resource_bundle_depending_on_AppleResourceInfo_and_DefaultInfo_rule_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/resource_bundle.bundle/custom_apple_resource_info.out",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that structured processed generated strings have correct values.
    archive_contents_test(
        name = "{}_generated_stromgs_test".format(name),
        build_type = "simulator",
        plist_test_file = "$CONTENT_ROOT/bundle_library_ios.bundle/structured/generated.strings",
        plist_test_values = {
            "generated_structured_string": "I like turtles too!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that the Settings.bundle is bundled correctly with the application.
    archive_contents_test(
        name = "{}_settings_bundle_test".format(name),
        build_type = "simulator",
        compilation_mode = "opt",
        plist_test_file = "$BUNDLE_ROOT/Settings.bundle/it.lproj/Root.strings",
        plist_test_values = {
            "Foo": "Pippo",
        },
        is_not_binary_plist = [
            "$BUNDLE_ROOT/Settings.bundle/Root.plist",
            "$BUNDLE_ROOT/Settings.bundle/it.lproj/Root.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests that resources generated by a genrule, which produces a separate copy
    # for each split configuration, are properly deduped before being processed.
    archive_contents_test(
        name = "{}_deduplicate_generated_resources_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": [
                "x86_64",
                "sim_arm64",
            ],
        },
        plist_test_file = "$CONTENT_ROOT/bundle_library_ios.bundle/generated.strings",
        plist_test_values = {
            "generated_string": "I like turtles!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests strings and plists aren't compiled in fastbuild.
    archive_contents_test(
        name = "{}_fastbuild_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "fastbuild",
        is_not_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests strings and plists aren't compiled in dbg.
    archive_contents_test(
        name = "{}_dbg_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "dbg",
        is_not_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # Tests strings and plists are compiled in opt.
    archive_contents_test(
        name = "{}_opt_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        tags = [name],
    )

    # This tests that 2 files which have the same target path into nested bundles
    # do not get deduplicated from the top-level bundle, as long as they are
    # different files.
    archive_contents_test(
        name = "{}_different_resource_with_same_target_path_is_not_deduped_main_app_test".format(name),
        build_type = "simulator",
        plist_test_file = "$BUNDLE_ROOT/nonlocalized.plist",
        plist_test_values = {
            "SomeKey": "Somevalue",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_different_resource_with_same_target_path_is_not_deduped_framework_test".format(name),
        build_type = "simulator",
        plist_test_file = "$BUNDLE_ROOT/Frameworks/fmwk.framework/nonlocalized.plist",
        plist_test_values = {
            "SomeKey": "Special framework version!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_fmwk",
        tags = [name],
    )

    # Test that strings and plist library-defined resources have ths same outputs as if they were
    # app-defined.
    archive_contents_test(
        name = "{}_with_library_defined_strings_and_plists_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/en.lproj/greetings.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.plist",
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/localized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_library_scoped_localized_assets",
        tags = [name],
    )

    # Test that having the same strings and plist library-defined resources referenced from two
    # different library targets will be deduplicated, and therefore will not cause issues with the
    # build.
    archive_contents_test(
        name = "{}_with_two_libraries_referencing_same_strings_and_plists_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/en.lproj/greetings.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.plist",
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/localized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_duplicated_library_scoped_localized_assets",
        tags = [name],
    )

    # Test that having the same strings and plist library-defined resources referenced from a
    # library target and the top level target will be deduplicated, and therefore will not cause
    # issues with the build.
    archive_contents_test(
        name = "{}_with_top_level_and_library_scoped_localized_assets_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/en.lproj/greetings.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.strings",
            "$BUNDLE_ROOT/fr.lproj/localized.plist",
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/localized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_and_library_scoped_localized_assets",
        tags = [name],
    )

    # Tests that multiple references to a structured resource will be successfully deduplicated.
    archive_contents_test(
        name = "{}_with_multiple_refs_to_same_structured_resources_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_refs_to_same_structured_resources",
        is_binary_plist = [
            "$BUNDLE_ROOT/Another.plist",
        ],
        tags = [name],
    )

    # Tests that multiple resource bundles with shared resources have all resources accounted for.
    archive_contents_test(
        name = "{}_with_multiple_resource_bundles_with_shared_resources_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_resource_bundles_with_shared_resources",
        contains = [
            "$BUNDLE_ROOT/bundle_library_ios.bundle/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/localized.strings",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/localized.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/it.lproj/view_ios.nib",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/mapping_model.cdm",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/view_ios.nib",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/nested.txt",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/it.lproj/localized.strings",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/it.lproj/localized.txt",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/mapping_model.cdm",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/structured/nested.txt",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/generated.strings",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/should_be_binary.plist",
            "$BUNDLE_ROOT/bundle_library_ios.bundle/structured/should_be_binary.strings",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/structured/generated.strings",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/structured/should_be_binary.plist",
            "$BUNDLE_ROOT/bundle_library_apple.bundle/structured/should_be_binary.strings",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_with_resource_bundle_with_structured_resource_group_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_resource_bundle_with_structured_resource_group",
        contains = [
            "$BUNDLE_ROOT/resource_bundle_with_structured_resource_group.bundle/Another.plist",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_with_resource_group_with_resource_bundle".format(name),
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_resource_group_with_resource_bundle",
        contains = [
            "$BUNDLE_ROOT/resource_bundle.bundle/custom_apple_resource_info.out",
            "$BUNDLE_ROOT/resource_bundle.bundle/Info.plist",
        ],
        tags = [name],
    )

    # Tests xcasset tool is passed the correct arguments.
    analysis_target_actions_test(
        name = "{}_xcasset_actool_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        target_mnemonic = "AssetCatalogCompile",
        expected_argv = [
            "--downgrade-error=substring=is used by multiple",
            "--compile",
            "--minimum-deployment-target " + common.min_os_ios.min_deployment_target,
            "--platform iphonesimulator",
        ],
        not_expected_argv = [
            "--icon-bundle",
        ],
        tags = [name],
    )

    # Tests Icon Composer .icon bundles are passed via --icon-bundle before --compile.
    analysis_target_actions_test(
        name = "{}_icon_bundle_actool_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundle",
        target_mnemonic = "AssetCatalogCompile",
        expected_argv = [
            "--icon-bundle",
            "test/starlark_tests/resources/app_icon.icon --compile",
            "--app-icon app_icon",
        ],
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_icon_bundles_and_xcassets_actool_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundles_and_xcassets",
        target_mnemonic = "AssetCatalogCompile",
        expected_argv = [
            "--icon-bundle",
            "test/starlark_tests/resources/app_icon.icon --icon-bundle",
            "test/starlark_tests/resources/app_icon-bazel.icon --compile",
            "--app-icon app_icon",
            "--alternate-app-icon app_icon-bazel",
            "test/starlark_tests/resources/assets_ios.xcassets",
        ],
        tags = [name],
    )

    _disallow_asset_catalog_collisions_actions_test(
        name = "{}_xcasset_actool_disallow_collisions_flag_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        target_mnemonic = "AssetCatalogCompile",
        not_expected_argv = [
            "--downgrade-error=substring=is used by multiple",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_resources_from_swift_library_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_swift_library_scoped_resources",
        contains = [
            # Verify that nonlocalized processed resources are present.
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/view_ios.nib",
            # Verify nonlocalized unprocessed resources are present.
            "$BUNDLE_ROOT/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/structured/nested.txt",
            # Verify localized resources are present.
            "$BUNDLE_ROOT/it.lproj/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/view_ios.nib",
            # Verify localized unprocessed resources are present.
            "$BUNDLE_ROOT/it.lproj/localized.txt",
        ],
        # Verify that both image set names show up in the asset catalog. (The file
        # format is a black box to us, but we can at a minimum grep the name out
        # because it's visible in the raw bytes).
        text_test_file = "$BUNDLE_ROOT/Assets.car",
        text_test_values = ["star_iphone"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_contains_resources_from_transitive_swift_library_test".format(name),
        build_type = "simulator",
        contains = [
            # Verify that nonlocalized processed resources are present.
            "$BUNDLE_ROOT/Assets.car",
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/nonlocalized.strings",
            "$BUNDLE_ROOT/view_ios.nib",
            # Verify nonlocalized unprocessed resources are present.
            "$BUNDLE_ROOT/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/structured/nested.txt",
            # Verify localized resources are present.
            "$BUNDLE_ROOT/it.lproj/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/it.lproj/localized.strings",
            "$BUNDLE_ROOT/it.lproj/view_ios.nib",
            # Verify localized unprocessed resources are present.
            "$BUNDLE_ROOT/it.lproj/localized.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_swift_library_scoped_resources",
        tags = [name],
    )

    # Tests that swift_library targets have their intermediate compiled storyboards
    # distinguished by module so that multiple link actions don't try to generate
    # the same output.
    archive_contents_test(
        name = "{}_contains_compiled_storyboards_from_transitive_swift_library_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/storyboard_ios.storyboardc/",
            "$BUNDLE_ROOT/it.lproj/storyboard_ios.storyboardc/",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_swift_libraries_with_storyboards",
        tags = [name],
    )

    # Tests that multiple swift_library targets can propagate asset catalogs and
    # that they are all merged into a single Assets.car without conflicts.
    archive_contents_test(
        name = "{}_contains_merged_asset_catalog_from_transitive_swift_library_test".format(name),
        build_type = "simulator",
        contains = ["$BUNDLE_ROOT/Assets.car"],
        # Verify that both image set names show up in the asset catalog. (The file
        # format is a black box to us, but we can at a minimum grep the name out
        # because it's visible in the raw bytes).
        text_test_file = "$BUNDLE_ROOT/Assets.car",
        text_test_values = ["star_iphone", "star2_iphone"],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_swift_libraries_with_asset_catalogs",
        tags = [name],
    )

    # Test ios_application can compile multiple storyboards in bundle root from
    # multiple Swift libraries.
    archive_contents_test(
        name = "{}_can_compile_multiple_storyboards_in_bundle_root_from_multiple_swift_libraries_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/storyboard_ios.storyboardc",
            "$BUNDLE_ROOT/storyboard_ios_copy.storyboardc",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_multiple_storyboards_in_bundle_root_from_multiple_swift_libraries",
        tags = [name],
    )

    # Test that storyboard compilation actions with ibtool are registered for applications with
    # Swift library with resources, and transitive Swift library resources.
    analysis_target_actions_test(
        name = "{}_registers_action_for_storyboard_compilation_with_swift_library_scoped_resources".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_swift_library_scoped_resources",
        target_mnemonic = "StoryboardCompile",
        expected_argv = ["--module EasyToSearchForModuleName"],
        tags = [name],
    )
    analysis_target_actions_test(
        name = "{}_registers_action_for_storyboard_compilation_with_transitive_swift_library_scoped_resources".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_transitive_swift_library_scoped_resources",
        target_mnemonic = "StoryboardCompile",
        expected_argv = ["--module EasyToSearchForModuleName"],
        tags = [name],
    )

    # Verify that ibtool and actool actions omit "no-sandbox", set IBToolNeverDeque=1, and pass
    # relative paths (without "[ABSOLUTE]") on Xcode 27.0+, and preserve "no-sandbox", pooled
    # execution, and "[ABSOLUTE]" paths on older Xcodes.
    _ibtool_actool_sandbox_execution_requirements_unit_test(
        name = "{}_ibtool_actool_sandbox_execution_requirements_unit_test".format(name),
        tags = [name],
    )
    _actool_icon_bundle_args_unit_test(
        name = "{}_actool_icon_bundle_args_unit_test".format(name),
        tags = [name],
    )
    _ibtool_actool_sandbox_actions_test(
        name = "{}_ibtool_actool_sandbox_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        target_mnemonics = [
            "AssetCatalogCompile",
            "StoryboardCompile",
            "StoryboardLink",
            "XibCompile",
        ],
        tags = [name],
    )
    _ibtool_actool_sandbox_actions_test(
        name = "{}_icon_bundle_actool_sandbox_actions_test".format(name),
        expected_icon_bundle_count = 2,
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_icon_bundles_and_xcassets",
        target_mnemonics = [
            "AssetCatalogCompile",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compilation_mode_on_apple_resource_locales_filter_test".format(name),
        build_type = "device",
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_it",
        tags = [name],
    )

    # Migrated resource deduplication test:
    archive_contents_test(
        name = "{}_dedup_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_w_framework_dedup",
        contains = [
            "$BUNDLE_ROOT/app_only_res.strings",
            "$BUNDLE_ROOT/Frameworks/framework_dedup.framework/framework_only_res.strings",
            "$BUNDLE_ROOT/Frameworks/framework_dedup.framework/shared_res.strings",
            "$BUNDLE_ROOT/ownerless_res.strings",
            "$BUNDLE_ROOT/Frameworks/framework_dedup.framework/ownerless_res.strings",
            "$BUNDLE_ROOT/Frameworks/framework_dedup.framework/ownerless_chain_res.strings",
        ],
        not_contains = [
            "$BUNDLE_ROOT/Frameworks/framework_dedup.framework/app_only_res.strings",
            "$BUNDLE_ROOT/framework_only_res.strings",
            "$BUNDLE_ROOT/shared_res.strings",
            "$BUNDLE_ROOT/ownerless_chain_res.strings",
        ],
        tags = [name],
    )

    # Verify transitive apple_resource_bundle selects device-appropriate resources in a multi-arch
    # device build and simulator-appropriate resources in a multi-arch simulator build.
    archive_contents_test(
        name = "{}_multi_arch_device_dependent_resource_bundle_test".format(name),
        build_type = "device",
        cpus = {
            "ios_multi_cpus": [
                "arm64",
                "arm64e",
            ],
        },
        contains = [
            "$BUNDLE_ROOT/ios_device_dependent_text_file.bundle/ios_foo_device.txt",
        ],
        not_contains = [
            "$BUNDLE_ROOT/ios_device_dependent_text_file.bundle/ios_foo_sim.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_device_dependent_resource_bundle",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_multi_arch_simulator_dependent_resource_bundle_test".format(name),
        build_type = "simulator",
        cpus = {
            "ios_multi_cpus": [
                "x86_64",
                "sim_arm64",
            ],
        },
        contains = [
            "$BUNDLE_ROOT/ios_device_dependent_text_file.bundle/ios_foo_sim.txt",
        ],
        not_contains = [
            "$BUNDLE_ROOT/ios_device_dependent_text_file.bundle/ios_foo_device.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_device_dependent_resource_bundle",
        tags = [name],
    )

    # Verify locale filtering warnings when resources are dropped vs not dropped, both via the
    # locales_to_include build setting (proxy for --define=apple.locales_to_include) and via
    # apple_resource_locales.
    _locales_it_and_sw_warnings_as_errors_failure_test(
        name = "{}_locales_to_include_unmatched_locale_warns_when_dropped_test".format(name),
        expected_error = "did not have resources that matched",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_unfiltered",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_locales_to_include_unmatched_locale_does_not_fail_build_test".format(name),
        build_type = "simulator",
        build_settings = {
            build_settings_labels.locales_to_include: "it,sw",
        },
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/greetings.strings",
            "$RESOURCE_ROOT/fr.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_unfiltered",
        tags = [name],
    )
    _locales_all_and_sw_warnings_as_errors_actions_test(
        name = "{}_locales_to_include_unmatched_locale_no_warning_when_none_dropped_test".format(name),
        target_mnemonic = "CompileRootInfoPlist",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_unfiltered",
        tags = [name],
    )
    analysis_failure_message_with_warnings_as_errors_test(
        name = "{}_apple_resource_locales_unmatched_locale_warns_when_dropped_test".format(name),
        expected_error = "did not have resources that matched",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_it_and_sw",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_apple_resource_locales_unmatched_locale_does_not_fail_build_test".format(name),
        build_type = "simulator",
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/greetings.strings",
            "$RESOURCE_ROOT/fr.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_it_and_sw",
        tags = [name],
    )
    _warnings_as_errors_actions_test(
        name = "{}_apple_resource_locales_unmatched_locale_no_warning_when_none_dropped_test".format(name),
        target_mnemonic = "CompileRootInfoPlist",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:ios_locale_all_and_sw",
        tags = [name],
    )

    # Verify versioned `.xcdatamodeld` compilation stages `<Model>.momd` inside its TreeArtifact so
    # `AppleResourceInfo.processed` preserves `parent_dir` (empty at bundle root and the bundle name
    # inside `apple_resource_bundle`) and `momc` validates the inner `.momd` directory.
    _datamodel_processed_parent_dir_test(
        name = "{}_versioned_datamodel_root_preserves_parent_dir_test".format(name),
        expected_processed_entries = {
            "/datamodels/unversioned_datamodel.mom": "",
            "/datamodels/versioned_datamodel.momd": "",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:datamodel_staging_objc_lib",
        tags = [name],
    )
    _datamodel_processed_parent_dir_test(
        name = "{}_versioned_datamodel_bundle_preserves_parent_dir_test".format(name),
        expected_processed_entries = {
            "/datamodels/DatamodelStaging.bundle/unversioned_datamodel.mom": "DatamodelStaging.bundle",
            "/datamodels/DatamodelStaging.bundle/versioned_datamodel.momd": "DatamodelStaging.bundle",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:datamodel_staging_bundle",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_versioned_datamodel_staged_in_root_and_bundle_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/DatamodelStaging.bundle/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/DatamodelStaging.bundle/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/DatamodelStaging.bundle/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/DatamodelStaging.bundle/versioned_datamodel.momd/VersionInfo.plist",
        ],
        not_contains = [
            "$BUNDLE_ROOT/versioned_datamodel.momd/versioned_datamodel.momd/",
            "$BUNDLE_ROOT/DatamodelStaging.bundle/versioned_datamodel.momd/versioned_datamodel.momd/",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_staged_datamodel_in_root_and_bundle",
        tags = [name],
    )

    # Tests that distinct output filenames built from the same source plist in one bundle directory
    # (merged Info.plist vs. verbatim plist resource) are both preserved during deduplication.
    archive_contents_test(
        name = "{}_same_origin_distinct_basename_bundle_files_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/SameOrigin.bundle/Info.plist",
            "$BUNDLE_ROOT/SameOrigin.bundle/Another.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_same_origin_distinct_basename_bundle_files",
        tags = [name],
    )

    # Tests that listing the same `Info.plist` in `infoplists` and library `data` collides instead
    # of deduplicating across buckets.
    analysis_failure_message_test(
        name = "{}_same_infoplist_in_infoplists_and_data_fail_test".format(name),
        expected_error = 'Multiple files would be placed at "Payload/app_with_same_infoplist_in_infoplists_and_data_fail.app/Info.plist" in the bundle',
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_same_infoplist_in_infoplists_and_data_fail",
        tags = [name],
    )

    # Tests that distinct `Info.plist` files in `infoplists` and library `data` do not deduplicate.
    analysis_failure_message_test(
        name = "{}_distinct_infoplist_in_infoplists_and_data_fail_test".format(name),
        expected_error = 'Multiple files would be placed at "Payload/app_with_distinct_infoplist_in_infoplists_and_data_fail.app/Info.plist" in the bundle',
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_distinct_infoplist_in_infoplists_and_data_fail",
        tags = [name],
    )

    # Tests that a single-file .xcdatamodeld listed both at top level and in a module-less library
    # is bundled once, compiled with the top-level target's module name.
    archive_contents_test(
        name = "{}_single_file_datamodeld_top_level_and_library_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/single_file_datamodel.momd/single_file_datamodel.mom",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_single_file_datamodeld_in_resources_and_objc_library",
        tags = [name],
    )

    # Tests that a single-file .xcdatamodeld listed both at top level and in a module-less library
    # is compiled by the top-level target with the top-level target's module name.
    analysis_target_actions_test(
        name = "{}_single_file_datamodeld_top_level_module_name_test".format(name),
        expected_argv = [
            "--module app_with_single_file_datamodeld_in_resources_and_objc_library",
        ],
        target_mnemonic = "MomCompile",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_single_file_datamodeld_in_resources_and_objc_library",
        tags = [name],
    )

    # Tests that a single-file .xcdatamodeld listed both at top level and in a module-less library
    # bundles only the top-level target's compiled .momd and drops the library's compiled copy.
    analysis_target_actions_test(
        name = "{}_single_file_datamodeld_library_copy_dropped_test".format(name),
        expected_inputs = [
            "app_with_single_file_datamodeld_in_resources_and_objc_library-intermediates/datamodels/single_file_datamodel.momd",
        ],
        not_expected_inputs = [
            "single_file_datamodel_lib-intermediates/datamodels/single_file_datamodel.momd",
        ],
        target_mnemonic = "BundleApp",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_single_file_datamodeld_in_resources_and_objc_library",
        tags = [name],
    )

    # Tests that a generated `.xcdatamodel` directory TreeArtifact (no trailing slash) listed both
    # at top level and in an `objc_library` deduplicates cleanly to the top-level `.mom`.
    archive_contents_test(
        name = "{}_generated_datamodel_directory_top_level_and_library_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/generated_datamodel.mom",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_generated_datamodel_directory_in_resources_and_objc_library",
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_generated_datamodel_directory_library_copy_dropped_test".format(name),
        expected_inputs = [
            "app_with_generated_datamodel_directory_in_resources_and_objc_library-intermediates/datamodels/generated_datamodel.mom",
        ],
        not_expected_inputs = [
            "generated_datamodel_directory_lib-intermediates/datamodels/generated_datamodel.mom",
        ],
        target_mnemonic = "BundleApp",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_generated_datamodel_directory_in_resources_and_objc_library",
        tags = [name],
    )

    # Tests that distinct same-package producers sharing a `short_path` across configurations are
    # not silently conflated by `processed_origins` (fastbuild and `-c opt`) or
    # `multi_architecture_deduplication_set`, failing loudly as duplicate bundle destinations.
    analysis_failure_message_test(
        name = "{}_aliased_short_path_plist_not_conflated_test".format(name),
        expected_error = 'Multiple files would be placed at "Payload/app_with_aliased_short_path_plist_fail.app/aliased_generated.plist" in the bundle',
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_aliased_short_path_plist_fail",
        tags = [name],
    )

    _opt_analysis_failure_message_test(
        name = "{}_aliased_short_path_plist_not_conflated_opt_test".format(name),
        expected_error = 'Multiple files would be placed at "Payload/app_with_aliased_short_path_plist_fail.app/aliased_generated.plist" in the bundle',
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_aliased_short_path_plist_fail",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_aliased_short_path_text_not_conflated_test".format(name),
        expected_error = 'Multiple files would be placed at "Payload/app_with_aliased_short_path_text_fail.app/aliased_generated.txt" in the bundle',
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_aliased_short_path_text_fail",
        tags = [name],
    )

    # Tests that `avoid_provider`, `owners`, and `unowned_resources` do not drop an app resource
    # when an embedded framework owns a distinct producer sharing the same `short_path` and owner
    # target label under an alternate configuration.
    archive_contents_test(
        name = "{}_aliased_short_path_avoid_provider_keeps_app_copy_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/aliased_avoid.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_aliased_avoid_framework",
        text_test_file = "$BUNDLE_ROOT/aliased_avoid.txt",
        text_test_values = ["from_app"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_aliased_short_path_avoid_provider_keeps_framework_copy_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/aliased_avoid.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:aliased_avoid_framework_alternate",
        text_test_file = "$BUNDLE_ROOT/aliased_avoid.txt",
        text_test_values = ["from_framework"],
        tags = [name],
    )

    analysis_resource_owners_identity_test(
        name = "{}_resource_owners_uses_file_identity_test".format(name),
        expected_owner_entries = {
            "/aliased_avoid.txt": ":aliased_avoid_producer_a|:aliased_avoid_owner_lib",
        },
        expected_unowned_count = 0,
        target_under_test = "//test/starlark_tests/targets_under_test/ios:aliased_avoid_framework_alternate",
        tags = [name],
    )

    # Tests that `avoid_dict` keys `(parent_dir, swift_module)` as a tuple rather than a formatted
    # string so a framework's structured resource under `root/` does not collide with and drop the
    # host app's bundle-root copy of the same file.
    archive_contents_test(
        name = "{}_avoid_provider_root_dir_does_not_collide_with_bundle_root_app_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/avoid_root_collision.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_avoid_root_dir_framework",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_avoid_provider_root_dir_does_not_collide_with_bundle_root_framework_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/root/avoid_root_collision.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:avoid_root_dir_framework_alternate",
        tags = [name],
    )

    # Tests that a single-file `.xcdatamodeld` nested inside an `apple_resource_bundle`
    # (`resources.nest_in_bundle`) deduplicates cleanly within the same outer bundle while keeping
    # a copy of the same inner bundle nested inside a distinct outer bundle.
    archive_contents_test(
        name = "{}_nested_bundle_single_file_datamodeld_deduplicated_test".format(name),
        build_type = "simulator",
        contains = [
            "$BUNDLE_ROOT/OtherOuterModel.bundle/InnerModel.bundle/single_file_datamodel.momd/single_file_datamodel.mom",
            "$BUNDLE_ROOT/OuterModel.bundle/InnerModel.bundle/single_file_datamodel.momd/single_file_datamodel.mom",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_nested_bundle_single_file_datamodeld",
        tags = [name],
    )

    analysis_target_actions_test(
        name = "{}_nested_bundle_single_file_datamodeld_duplicate_dropped_test".format(name),
        expected_inputs = [
            "nested_datamodel_inner_duplicate_bundle-intermediates/datamodels/InnerModel.bundle/single_file_datamodel.momd",
        ],
        not_expected_inputs = [
            "nested_datamodel_inner_bundle-intermediates/datamodels/InnerModel.bundle/single_file_datamodel.momd",
        ],
        target_mnemonic = "BundleApp",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_nested_bundle_single_file_datamodeld",
        tags = [name],
    )
    native.test_suite(
        name = name,
        tags = [name],
    )
