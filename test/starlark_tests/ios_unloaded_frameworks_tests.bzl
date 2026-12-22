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

"""Starlark tests for `ios_framework(requires_manual_loading = True)` and misuse guards."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "asserts",
)
load(
    "//apple:providers.bzl",
    "AppleBundleInfo",
    "AppleResourceInfo",
    "AppleSwiftDylibsInfo",
    "AppleUnloadedFrameworkInfo",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "make_analysis_failure_message_test",
    _analysis_failure_message_without_wip_test = "analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_outputs_test.bzl",
    "make_analysis_target_outputs_test",
)

visibility("private")

_PKG = "//test/starlark_tests/targets_under_test/ios/unloaded_frameworks"

analysis_failure_message_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
        build_settings_labels.enable_wip_features: True,
    },
)

analysis_target_actions_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
        build_settings_labels.enable_wip_features: True,
    },
)

analysis_target_actions_tree_artifacts_outputs_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
        build_settings_labels.enable_wip_features: True,
        build_settings_labels.use_tree_artifacts_outputs: True,
    },
)

analysis_target_tree_artifacts_outputs_test = make_analysis_target_outputs_test(
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
        build_settings_labels.enable_wip_features: True,
        build_settings_labels.use_tree_artifacts_outputs: True,
    },
)

def _unloaded_framework_providers_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)

    asserts.true(env, AppleBundleInfo in target, "Expected AppleBundleInfo on ios_framework.")

    bundle_info = target[AppleBundleInfo]

    if ctx.attr.expected_requires_manual_loading:
        asserts.true(
            env,
            AppleUnloadedFrameworkInfo in target,
            "Expected AppleUnloadedFrameworkInfo on requires_manual_loading ios_framework.",
        )
        asserts.true(
            env,
            AppleResourceInfo in target,
            "Expected AppleResourceInfo on requires_manual_loading ios_framework.",
        )
        asserts.true(
            env,
            AppleSwiftDylibsInfo in target,
            "Expected AppleSwiftDylibsInfo on requires_manual_loading ios_framework.",
        )
        asserts.true(
            env,
            bundle_info.infoplist != None,
            "requires_manual_loading = True framework must declare AppleBundleInfo.infoplist.",
        )
    else:
        asserts.false(
            env,
            AppleUnloadedFrameworkInfo in target,
            "Standard ios_framework must not propagate AppleUnloadedFrameworkInfo.",
        )
        asserts.true(
            env,
            bundle_info.infoplist != None,
            "Standard ios_framework must declare AppleBundleInfo.infoplist.",
        )

    asserts.equals(env, ctx.attr.expected_bundle_name, bundle_info.bundle_name)
    asserts.equals(env, ".framework", bundle_info.bundle_extension)

    return analysistest.end(env)

_unloaded_framework_providers_test = analysistest.make(
    _unloaded_framework_providers_test_impl,
    attrs = {
        "expected_bundle_name": attr.string(mandatory = True),
        "expected_requires_manual_loading": attr.bool(mandatory = True),
    },
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
        build_settings_labels.enable_wip_features: True,
    },
)

_requires_manual_loading_debug_outputs_test = make_analysis_target_outputs_test(
    config_settings = {
        "//command_line_option:apple_generate_dsym": "true",
        "//command_line_option:ios_multi_cpus": "sim_arm64",
        "//command_line_option:macos_cpus": "arm64",
        "//command_line_option:objc_generate_linkmap": "true",
        "//command_line_option:platforms": "//buildenv/platforms/apple/simulator:ios_arm64",
        build_settings_labels.enable_wip_features: True,
    },
)

def _unloaded_framework_infoplist_resource_info_test_impl(ctx):
    """Asserts `requires_manual_loading` propagates root `infoplists` and file-identity owners."""
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)

    asserts.true(env, AppleResourceInfo in target, "Expected AppleResourceInfo on ios_framework.")
    if AppleResourceInfo not in target:
        return analysistest.end(env)

    resource_info = target[AppleResourceInfo]
    root_infoplists = [
        f
        for parent_dir, swift_module, files_depset in getattr(resource_info, "infoplists", [])
        if parent_dir == None and swift_module == None
        for f in files_depset.to_list()
    ]
    asserts.equals(
        env,
        sorted(ctx.attr.expected_infoplist_basenames),
        sorted([f.basename for f in root_infoplists]),
        "Unexpected root infoplists in AppleResourceInfo.infoplists.",
    )

    owners_by_identity = {}
    for resource_identity, owner in resource_info.owners.to_list():
        owners_by_identity.setdefault(resource_identity, []).append(owner)

    expected_owner = str(target.label)
    for f in root_infoplists:
        identity = (f.is_source, f.is_directory, f.owner, f.short_path)
        asserts.true(
            env,
            identity in owners_by_identity,
            "Expected file_identity owner entry in AppleResourceInfo.owners for %r." % (identity,),
        )
        if identity in owners_by_identity:
            asserts.true(
                env,
                expected_owner in owners_by_identity[identity],
                "Expected %r to own %r, got %r." % (
                    expected_owner,
                    identity,
                    owners_by_identity[identity],
                ),
            )
    asserts.equals(
        env,
        [],
        resource_info.unowned_resources.to_list(),
        "Unloaded framework AppleResourceInfo must not leave top-level infoplists unowned.",
    )

    return analysistest.end(env)

_unloaded_framework_infoplist_resource_info_test = analysistest.make(
    _unloaded_framework_infoplist_resource_info_test_impl,
    attrs = {
        "expected_infoplist_basenames": attr.string_list(mandatory = True),
    },
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
        build_settings_labels.enable_wip_features: True,
    },
)

def ios_unloaded_frameworks_test_suite(name):
    """Test suite for `ios_framework(requires_manual_loading = True)` and unloaded frameworks.

    Args:
      name: The base name to be used in things created by this macro.
    """

    analysis_target_actions_test(
        name = "{}_requires_manual_loading_skips_bundling_actions_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        target_mnemonic = "ObjcLink",
        not_expected_mnemonic = [
            "AssetCatalogCompile",
            "BundleApp",
            "BundleTreeApp",
            "CompilePlist",
            "CompileStrings",
            "GenerateCodesigningDossier",
            "ProcessAndSign",
            "ValidateStrings",
        ],
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_outputs_test(
        name = "{}_requires_manual_loading_tree_artifacts_placeholder_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        target_mnemonic = "UnloadedFrameworkPlaceholderDir",
        not_expected_mnemonic = [
            "AssetCatalogCompile",
            "BundleApp",
            "BundleTreeApp",
            "CompilePlist",
            "CompileStrings",
            "GenerateCodesigningDossier",
            "ProcessAndSign",
            "ValidateStrings",
        ],
        tags = [name],
    )

    analysis_target_tree_artifacts_outputs_test(
        name = "{}_requires_manual_loading_tree_artifacts_outputs_test".format(name),
        expected_outputs = [
            "FwUnloadedOnly.framework",
        ],
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        tags = [name],
    )

    _unloaded_framework_providers_test(
        name = "{}_requires_manual_loading_providers_test".format(name),
        expected_bundle_name = "FwUnloadedOnly",
        expected_requires_manual_loading = True,
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        tags = [name],
    )

    _unloaded_framework_infoplist_resource_info_test(
        name = "{}_requires_manual_loading_infoplist_resource_info_test".format(name),
        expected_infoplist_basenames = ["Info.plist"],
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        tags = [name],
    )

    _unloaded_framework_providers_test(
        name = "{}_standard_framework_providers_test".format(name),
        expected_bundle_name = "FwHelper",
        expected_requires_manual_loading = False,
        target_under_test = "{}:framework_helper".format(_PKG),
        tags = [name],
    )

    _requires_manual_loading_debug_outputs_test(
        name = "{}_requires_manual_loading_dsym_and_linkmap_outputs_test".format(name),
        expected_outputs = [
            "framework_requires_manual_loading.zip",
            "FwUnloadedOnly.framework.dSYM",
            "FwUnloadedOnly_arm64.linkmap",
        ],
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_with_frameworks_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_frameworks_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with `frameworks`",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_with_provisioning_profile_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_provisioning_profile_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with `provisioning_profile`",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_with_nested_runtime_framework_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_nested_runtime_framework_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with nested frameworks",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_with_runfiles_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_runfiles_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with `AppleRunfilesInfo`",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_with_app_intents_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_app_intents_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with App Intents metadata",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_app_frameworks_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = "sets `requires_manual_loading = True` and skips standalone bundling",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_framework_frameworks_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = ":framework_requires_manual_loading_in_frameworks_fail embeds framework",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_extension_frameworks_fail_test".format(name),
        target_under_test = "{}:extension_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = ":extension_requires_manual_loading_in_frameworks_fail embeds framework",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_app_clip_frameworks_fail_test".format(name),
        target_under_test = "{}:app_clip_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = "sets `requires_manual_loading = True` and skips standalone bundling",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_imessage_extension_frameworks_fail_test".format(name),
        target_under_test = "{}:imessage_extension_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = ":imessage_extension_requires_manual_loading_in_frameworks_fail embeds framework",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_unit_test_frameworks_fail_test".format(name),
        target_under_test = "{}:unit_test_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = ":unit_test_requires_manual_loading_in_frameworks_fail embeds framework",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_ui_test_frameworks_fail_test".format(name),
        target_under_test = "{}:ui_test_requires_manual_loading_in_frameworks_fail".format(_PKG),
        expected_error = ":ui_test_requires_manual_loading_in_frameworks_fail embeds framework",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_app_resources_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_resources_fail".format(_PKG),
        expected_error = "sets `requires_manual_loading = True` and skips standalone bundling",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_objc_data_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_objc_data_fail".format(_PKG),
        expected_error = "sets `requires_manual_loading = True` and skips standalone bundling",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_wrapper_in_static_framework_resources_fail_test".format(name),
        target_under_test = "{}:static_framework_requires_manual_loading_wrapper_in_resources_fail".format(_PKG),
        expected_error = "sets `requires_manual_loading = True` and skips standalone bundling",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_swift_data_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_swift_data_fail".format(_PKG),
        expected_error = "referenced in `data` of",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_resource_group_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_resource_group_fail".format(_PKG),
        expected_error = "referenced in `resources` of",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_in_resource_bundle_fail_test".format(name),
        target_under_test = "{}:app_requires_manual_loading_in_resource_bundle_fail".format(_PKG),
        expected_error = "referenced in `resources` of",
        tags = [name],
    )

    _analysis_failure_message_without_wip_test(
        name = "{}_requires_manual_loading_requires_wip_features_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading".format(_PKG),
        expected_error = "which is a work-in-progress feature that is not yet available",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_requires_manual_loading_app_icon_fail_test".format(name),
        target_under_test = "{}:framework_requires_manual_loading_with_app_icon_fail".format(_PKG),
        expected_error = "cannot combine `requires_manual_loading = True` with app icon sets",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
