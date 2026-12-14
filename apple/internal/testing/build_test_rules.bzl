# Copyright 2020 The Bazel Authors. All rights reserved.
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

"""Rules for writing build tests for libraries that target Apple platforms."""

load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load("@build_bazel_apple_support//xcode:providers.bzl", "XcodeVersionInfo")
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_tasks.bzl",
    "bundling_tasks",
)
load(
    "@build_bazel_rules_apple//apple/internal:features_support.bzl",
    "features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:platform_support.bzl",
    "platform_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleBinaryInfo",
    "AppleBundleInfo",
    "AppleResourceInfo",
    "AppleRunfilesInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:required_minimum_os.bzl",
    "required_minimum_os",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_attrs.bzl",
    "rule_attrs",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_support.bzl",
    "rule_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:secure_features_support.bzl",
    "secure_features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:swift_support.bzl",
    "swift_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:transition_support.bzl",
    "transition_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:targets.bzl",
    "targets",
)

visibility("@build_bazel_rules_apple//apple/...")

_PASSING_TEST_SCRIPT = """\
#!/bin/bash
exit 0
"""

# These providers mark major Apple targets that already contain transitions so
# there is no reason for a `PLATFORM_build_test` to wrap one of these, instead
# a plan `build_test` should be used.
_BLOCKED_PROVIDERS = [
    AppleBinaryInfo,
    AppleBundleInfo,
]

def _apple_build_test_rule_impl(ctx):
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    if ctx.attr.platform_type != ctx.attr._platform_type:
        fail((
            "The 'platform_type' attribute of '{}' is an implementation " +
            "detail and will be removed in the future; do not change it."
        ).format(ctx.attr._platform_type + "_build_test"))

    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        rule_label = ctx.label,
        secure_features = ctx.attr.secure_features,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )

    for target in ctx.attr.targets:
        for p in _BLOCKED_PROVIDERS:
            if p in target:
                fail((
                    "'{target_label}' builds a bundle and should just be " +
                    " wrapped with a 'build_test' and not '{rule_kind}'."
                ).format(
                    target_label = target.label,
                    rule_kind = ctx.attr._platform_type + "_build_test",
                ))

    # Simulate an application bundle for building resources.
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.application,
    )

    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.targets),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )

    resource_artifacts = bundling_tasks.resources(
        actions = ctx.actions,
        apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx),
        apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx),
        avoid_root_infoplist = True,
        bundle_extension = ".app",
        bundle_name = ctx.label.name + "_build_test",
        environment_plist = ctx.file._environment_plist,
        mac_exec_group = apple_toolchain_utils.get_mac_exec_group(),
        platform_prerequisites = platform_prerequisites,
        resource_locales = None,
        resource_providers = targets.providers(ctx.attr.targets, AppleResourceInfo),
        rule_descriptor = rule_descriptor,
        rule_label = ctx.label,
        runfiles_providers = targets.providers(ctx.attr.targets, AppleRunfilesInfo),
        version = None,
        version_keys_required = False,
        xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group(),
    )()

    transitive_files = [target[DefaultInfo].files for target in ctx.attr.targets]
    if hasattr(resource_artifacts, "bundle_files"):
        for _, _, files in resource_artifacts.bundle_files:
            transitive_files.append(files)

    # The test's executable is a vacuously passing script. We pass all of the
    # default outputs from the list of targets as the test's runfiles, so as
    # long as they all build successfully, the entire test will pass.
    ctx.actions.write(
        content = _PASSING_TEST_SCRIPT,
        output = ctx.outputs.executable,
        is_executable = True,
    )

    providers = [DefaultInfo(
        executable = ctx.outputs.executable,
        runfiles = ctx.runfiles(
            transitive_files = depset(transitive = transitive_files),
        ),
    )]
    strings_validation_outputs = getattr(resource_artifacts, "strings_validation_outputs", [])
    if strings_validation_outputs:
        providers.append(OutputGroupInfo(_validation = depset(strings_validation_outputs)))
    return providers

def apple_build_test_rule(doc, platform_type):
    """Creates and returns an Apple build test rule for the given platform.

    Args:
        doc: The documentation string for the rule.
        platform_type: The Apple platform for which the test should build its
            targets (`"ios"`, `"macos"`, `"tvos"`, `"watchos"`, or `"visionos"`).

    Returns:
        The created `rule`.
    """
    return rule(
        attrs = apple_support.platform_constraint_attrs() |
                rule_attrs.common_attrs() |
                rule_attrs.static_library_archive_attrs(
                    # Matching "targets" below.
                    deps_cfg = transition_support.apple_platform_split_transition,
                ) |
                rule_attrs.platform_attrs(
                    platform_type = platform_type,
                    add_environment_plist = True,
                ) | {
            "_platform_type": attr.string(
                default = platform_type,
                doc = "The platform type for which the test should build its targets.",
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target. Including `"apple.enable_enhanced_security"` is required when building for `arm64e` or
`arm64e.x1`.
""",
            ),
            "targets": attr.label_list(
                allow_empty = False,
                aspects = [apple_resource_aspect],
                cfg = transition_support.apple_platform_split_transition,
                doc = "The targets to check for successful build.",
            ),
        },
        doc = doc,
        fragments = ["cpp"],
        exec_groups = apple_toolchain_utils.use_apple_exec_group_toolchain(),
        implementation = _apple_build_test_rule_impl,
        test = True,
        cfg = transition_support.apple_rule_transition,
    )
