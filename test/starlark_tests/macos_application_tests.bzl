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

"""macos_application Starlark tests."""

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
    "@build_bazel_apple_support//lib:providers.bzl",
    "ApplePlatformInfo",
)
load(
    "@build_bazel_apple_support//xcode:providers.bzl",
    "XcodeVersionInfo",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//apple/internal:entitlements_support.bzl",
    "entitlements_support",
)
load(
    "//apple/internal:secure_features_support.bzl",
    "secure_features_support",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_tree_artifact_outputs_test",
    "make_analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_output_group_info_files_test.bzl",
    "analysis_output_group_info_files_test",
)
load(
    "//test/starlark_tests/rules:analysis_runfiles_test.bzl",
    "analysis_runfiles_dsym_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:apple_dsym_bundle_info_test.bzl",
    "apple_dsym_bundle_info_test",
)
load(
    "//test/starlark_tests/rules:apple_verification_test.bzl",
    "apple_verification_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:directory_test.bzl",
    "directory_test",
)
load(
    "//test/starlark_tests/rules:infoplist_contents_test.bzl",
    "infoplist_contents_test",
)
load(
    "//test/starlark_tests/rules:plisttool_action_test.bzl",
    "plisttool_action_test",
)
load(
    "//test/starlark_tests/rules:validation_action_artifact_test.bzl",
    "validation_output_contents_test",
)
load(
    ":common.bzl",
    "common",
)

visibility("private")

def _xcode_version_none():
    return None

def _xcode_26_0_version():
    return apple_common.dotted_version("26.0")

def _xcode_26_3_9_version():
    return apple_common.dotted_version("26.3.9")

def _xcode_26_4_version():
    return apple_common.dotted_version("26.4")

def _xcode_26_4_beta_version():
    return apple_common.dotted_version("26.4.0.26D1")

def _xcode_26_6_version():
    return apple_common.dotted_version("26.6")

def _xcode_27_0_version():
    return apple_common.dotted_version("27.0")

def _xcode_27_0_beta_version():
    return apple_common.dotted_version("27.0.0.27A5228h")

def _fake_cc_toolchain_forwarder(slices):
    return {
        "{}_{}".format(target_os, target_arch): {
            ApplePlatformInfo: struct(
                target_arch = target_arch,
                target_os = target_os,
            ),
        }
        for target_os, target_arch in slices
    }

def _secure_features_entitlements_unit_test_impl(ctx):
    env = unittest.begin(ctx)
    xcode_none = struct(xcode_version = _xcode_version_none)
    xcode_26_0 = struct(xcode_version = _xcode_26_0_version)
    xcode_26_3_9 = struct(xcode_version = _xcode_26_3_9_version)
    xcode_26_4 = struct(xcode_version = _xcode_26_4_version)
    xcode_26_4_beta = struct(xcode_version = _xcode_26_4_beta_version)
    xcode_26 = struct(xcode_version = _xcode_26_6_version)
    xcode_27 = struct(xcode_version = _xcode_27_0_version)
    xcode_27_beta = struct(xcode_version = _xcode_27_0_beta_version)

    ios_2slice = _fake_cc_toolchain_forwarder([("ios", "arm64"), ("ios", "arm64e")])
    ios_3slice = _fake_cc_toolchain_forwarder([
        ("ios", "arm64"),
        ("ios", "arm64e"),
        ("ios", "arm64e.x1"),
    ])
    ios_x1_only = _fake_cc_toolchain_forwarder([("ios", "arm64e.x1")])
    watchos_3slice = _fake_cc_toolchain_forwarder([
        ("watchos", "arm64"),
        ("watchos", "arm64e"),
        ("watchos", "arm64e.x1"),
    ])
    macos_2slice = _fake_cc_toolchain_forwarder([("macos", "arm64"), ("macos", "arm64e")])
    macos_3slice = _fake_cc_toolchain_forwarder([
        ("macos", "arm64"),
        ("macos", "arm64e"),
        ("macos", "arm64e.x1"),
    ])
    visionos_x1 = _fake_cc_toolchain_forwarder([("visionos", "arm64e.x1")])

    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "1",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = ["apple.enable_enhanced_security"],
            xcode_version_config = xcode_26,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "1",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_26,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
            "com.apple.security.hardened-process.no-guard-objects": True,
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = ["apple.enable_enhanced_security"],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "1",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.checked_allocations",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_26_4,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "1",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.checked_allocations",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_26,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data": True,
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive": True,
            "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
            "com.apple.security.hardened-process.no-guard-objects": True,
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.checked_allocations",
                "apple.checked_allocations_enable_pure_data",
                "apple.checked_allocations_no_tagged_receive",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data": True,
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive": True,
            "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.checked_allocations",
                "apple.checked_allocations_enable_pure_data",
                "apple.checked_allocations_no_tagged_receive",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {},
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = ["trivial_auto_var_init"],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {},
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_2slice,
            rule_label = ctx.label,
            secure_features = [],
            xcode_version_config = xcode_27,
        ),
    )

    # Entitlement-only "apple.*" secure features must be omitted from
    # //command_line_option:features so they do not split configurations.
    asserts.equals(
        env,
        [],
        secure_features_support.crosstool_features_from_secure_features(
            features = [],
            name = ctx.label.name,
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.enable_enhanced_security",
            ],
        ),
    )
    asserts.equals(
        env,
        [],
        secure_features_support.crosstool_features_from_secure_features(
            features = [],
            name = ctx.label.name,
            secure_features = [
                "apple.checked_allocations",
                "apple.checked_allocations_enable_pure_data",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.checked_allocations_no_tagged_receive",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
            ],
        ),
    )
    asserts.equals(
        env,
        [],
        secure_features_support.crosstool_features_from_secure_features(
            features = [
                "apple.checked_allocations",
                "apple.checked_allocations_soft_mode",
            ],
            name = ctx.label.name,
            secure_features = ["apple.enable_enhanced_security"],
        ),
    )

    # Mixed "apple.*" + Crosstool secure features emit only the requested Crosstool
    # features, strip unrequested inherited secure features, and preserve unrelated
    # features (including non-secure "apple.*" features).
    asserts.equals(
        env,
        [
            "apple.validate_duplicate_linked_objects",
            "asan",
            "cpp_bounds_safe_buffers",
            "typed_allocator_support",
        ],
        secure_features_support.crosstool_features_from_secure_features(
            features = [
                "apple.validate_duplicate_linked_objects",
                "asan",
                "trivial_auto_var_init",
            ],
            name = ctx.label.name,
            secure_features = [
                "apple.enable_enhanced_security",
                "apple.read_only_platform_memory",
                "cpp_bounds_safe_buffers",
                "typed_allocator_support",
            ],
        ),
    )

    # All 9 Crosstool secure features are emitted when combined with all 9 entitlement-only
    # "apple.*" secure features, while every "apple.*" secure feature is omitted.
    asserts.equals(
        env,
        [
            "c_bounds_safety",
            "c_typed_allocator_support",
            "cpp_bounds_safe_buffers",
            "cpp_typed_allocator_support",
            "libcxx_hardened_mode",
            "security_compiler_warnings",
            "trivial_auto_var_init",
            "typed_allocator_support",
            "warn_unsafe_buffer_usage",
        ],
        secure_features_support.crosstool_features_from_secure_features(
            features = [],
            name = ctx.label.name,
            secure_features = [
                "apple.additional_runtime_platform_restrictions",
                "apple.adopt_guard_objects",
                "apple.checked_allocations",
                "apple.checked_allocations_enable_pure_data",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.checked_allocations_no_tagged_receive",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
                "apple.read_only_platform_memory",
                "c_bounds_safety",
                "c_typed_allocator_support",
                "cpp_bounds_safe_buffers",
                "cpp_typed_allocator_support",
                "libcxx_hardened_mode",
                "security_compiler_warnings",
                "trivial_auto_var_init",
                "typed_allocator_support",
                "warn_unsafe_buffer_usage",
            ],
        ),
    )

    # Stray CLI --features=apple.* secure features are stripped while preserving
    # unrelated features (including unsorted input ordering when no mutation occurs).
    asserts.equals(
        env,
        ["asan"],
        secure_features_support.crosstool_features_from_secure_features(
            features = [
                "apple.enable_enhanced_security",
                "apple.read_only_platform_memory",
                "asan",
            ],
            name = ctx.label.name,
            secure_features = ["apple.enable_enhanced_security"],
        ),
    )
    asserts.equals(
        env,
        ["asan"],
        secure_features_support.crosstool_features_from_secure_features(
            features = [
                "apple.enable_enhanced_security",
                "asan",
            ],
            name = ctx.label.name,
            secure_features = [],
        ),
    )
    asserts.equals(
        env,
        ["z_feature", "a_feature"],
        secure_features_support.crosstool_features_from_secure_features(
            features = ["z_feature", "a_feature"],
            name = "unsorted_entitled_app",
            secure_features = ["apple.enable_enhanced_security"],
        ),
    )
    asserts.equals(
        env,
        ["a_feature", "z_feature"],
        secure_features_support.crosstool_features_from_secure_features(
            features = ["z_feature", "apple.enable_enhanced_security", "a_feature"],
            name = "unsorted_stray_cli_app",
            secure_features = ["apple.enable_enhanced_security"],
        ),
    )

    # Combined positive + negative CLI flags (`--features=apple.*` + `--features=-apple.*`):
    # strips the positive flag while preserving `-apple.*` when unrequested, and still fails
    # when requested on the target.
    asserts.equals(
        env,
        ["-apple.enable_enhanced_security", "asan"],
        secure_features_support.crosstool_features_from_secure_features(
            features = [
                "apple.enable_enhanced_security",
                "-apple.enable_enhanced_security",
                "asan",
            ],
            name = "unrequested_both_cli_app",
            secure_features = [],
        ),
    )
    both_features, both_err = secure_features_support.resolve_crosstool_features_from_secure_features(
        features = [
            "apple.enable_enhanced_security",
            "-apple.enable_enhanced_security",
        ],
        name = "requested_both_cli_app",
        secure_features = ["apple.enable_enhanced_security"],
    )
    asserts.equals(env, None, both_features)
    asserts.true(
        env,
        both_err != None and
        "Attempted to disable the secure feature `apple.enable_enhanced_security`" in both_err and
        "`requested_both_cli_app`" in both_err,
    )

    # Targets differing only in entitlement-only "apple.*" features produce identical
    # output features (both with no Crosstool features and with shared Crosstool features).
    asserts.equals(
        env,
        secure_features_support.crosstool_features_from_secure_features(
            features = ["asan"],
            name = "baseline_app",
            secure_features = [],
        ),
        secure_features_support.crosstool_features_from_secure_features(
            features = ["asan"],
            name = "entitled_app",
            secure_features = [
                "apple.additional_runtime_platform_restrictions",
                "apple.adopt_guard_objects",
                "apple.checked_allocations",
                "apple.checked_allocations_enable_pure_data",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.checked_allocations_no_tagged_receive",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
                "apple.read_only_platform_memory",
            ],
        ),
    )
    asserts.equals(
        env,
        secure_features_support.crosstool_features_from_secure_features(
            features = ["asan"],
            name = "crosstool_only_app",
            secure_features = ["cpp_bounds_safe_buffers"],
        ),
        secure_features_support.crosstool_features_from_secure_features(
            features = ["asan"],
            name = "crosstool_and_entitled_app",
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.enable_enhanced_security",
                "cpp_bounds_safe_buffers",
            ],
        ),
    )

    # Non-conflicting disabled "-apple.*" CLI features are preserved so they propagate to
    # embedded targets (e.g. extensions) that may request them, and conflicting
    # `--features=-apple.*` / `--features=-<crosstool_feature>` fail before filtering.
    propagated_features = secure_features_support.crosstool_features_from_secure_features(
        features = ["-apple.enable_enhanced_security", "asan"],
        name = "host_app",
        secure_features = [],
    )
    asserts.equals(
        env,
        ["-apple.enable_enhanced_security", "asan"],
        propagated_features,
    )
    ext_features, ext_err = secure_features_support.resolve_crosstool_features_from_secure_features(
        features = propagated_features,
        name = "embedded_ext",
        secure_features = ["apple.enable_enhanced_security"],
    )
    asserts.equals(env, None, ext_features)
    asserts.true(
        env,
        ext_err != None and
        "Attempted to disable the secure feature `apple.enable_enhanced_security`" in ext_err and
        "`embedded_ext`" in ext_err,
    )
    mte_features, mte_err = secure_features_support.resolve_crosstool_features_from_secure_features(
        features = ["-apple.checked_allocations"],
        name = "mte_app",
        secure_features = ["apple.checked_allocations", "apple.enable_enhanced_security"],
    )
    asserts.equals(env, None, mte_features)
    asserts.true(
        env,
        mte_err != None and
        "Attempted to disable the secure feature `apple.checked_allocations`" in mte_err and
        "`mte_app`" in mte_err,
    )
    crosstool_features, crosstool_err = secure_features_support.resolve_crosstool_features_from_secure_features(
        features = ["-cpp_bounds_safe_buffers"],
        name = "crosstool_app",
        secure_features = ["apple.enable_enhanced_security", "cpp_bounds_safe_buffers"],
    )
    asserts.equals(env, None, crosstool_features)
    asserts.true(
        env,
        crosstool_err != None and
        "Attempted to disable the secure feature `cpp_bounds_safe_buffers`" in crosstool_err and
        "`crosstool_app`" in crosstool_err,
    )
    unsupported_features, unsupported_err = secure_features_support.resolve_crosstool_features_from_secure_features(
        features = [],
        name = "bad_app",
        secure_features = ["apple.not_a_real_secure_feature"],
    )
    asserts.equals(env, None, unsupported_features)
    asserts.true(
        env,
        unsupported_err != None and
        "Unsupported secure_features requested" in unsupported_err,
    )

    # Rules without a secure_features attribute (None) pass features through unchanged.
    asserts.equals(
        env,
        ["asan", "cpp_bounds_safe_buffers"],
        secure_features_support.crosstool_features_from_secure_features(
            features = ["asan", "cpp_bounds_safe_buffers"],
            name = ctx.label.name,
            secure_features = None,
        ),
    )

    for old_xcode in [xcode_none, xcode_26_0, xcode_26_3_9]:
        err = secure_features_support.validate_checked_allocations_xcode_version(
            rule_label = ctx.label,
            secure_features = ["apple.checked_allocations", "apple.enable_enhanced_security"],
            xcode_version_config = old_xcode,
        )
        asserts.true(env, err != None and "require Xcode 26.4 or later" in err)
        subfeature_err = secure_features_support.validate_checked_allocations_xcode_version(
            rule_label = ctx.label,
            secure_features = ["apple.checked_allocations_soft_mode"],
            xcode_version_config = old_xcode,
        )
        asserts.true(env, subfeature_err != None and "require Xcode 26.4 or later" in subfeature_err)
        asserts.equals(
            env,
            None,
            secure_features_support.validate_checked_allocations_xcode_version(
                rule_label = ctx.label,
                secure_features = [],
                xcode_version_config = old_xcode,
            ),
        )
        asserts.equals(
            env,
            None,
            secure_features_support.validate_checked_allocations_xcode_version(
                rule_label = ctx.label,
                secure_features = ["apple.enable_enhanced_security"],
                xcode_version_config = old_xcode,
            ),
        )

    for supported_xcode in [xcode_26_4, xcode_26_4_beta, xcode_26, xcode_27]:
        asserts.equals(
            env,
            None,
            secure_features_support.validate_checked_allocations_xcode_version(
                rule_label = ctx.label,
                secure_features = [
                    "apple.checked_allocations",
                    "apple.checked_allocations_enable_pure_data",
                    "apple.checked_allocations_no_tagged_receive",
                    "apple.checked_allocations_soft_mode",
                    "apple.enable_enhanced_security",
                ],
                xcode_version_config = supported_xcode,
            ),
        )

    for old_cpa_xcode in [xcode_none, xcode_26_0, xcode_26_4, xcode_26]:
        cpa_xcode_err = secure_features_support.validate_checked_allocations_xcode_version(
            rule_label = ctx.label,
            secure_features = [
                "apple.checked_allocations",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = old_cpa_xcode,
        )
        asserts.true(env, cpa_xcode_err != None and "requires Xcode 27.0 or later" in cpa_xcode_err)
    for supported_cpa_xcode in [xcode_27, xcode_27_beta]:
        asserts.equals(
            env,
            None,
            secure_features_support.validate_checked_allocations_xcode_version(
                rule_label = ctx.label,
                secure_features = [
                    "apple.checked_allocations",
                    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                    "apple.enable_enhanced_security",
                ],
                xcode_version_config = supported_cpa_xcode,
            ),
        )

    # Checked Pointer Arithmetic entitlement emission on iOS (3-slice and single-slice Cider
    # builds), watchOS, and macOS x1 slices when explicitly opted in via the CPA sub-feature.
    for ios_x1_toolchains in [ios_3slice, ios_x1_only]:
        asserts.equals(
            env,
            {
                "com.apple.security.hardened-process": True,
                "com.apple.security.hardened-process.checked-allocations": True,
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow": True,
                "com.apple.security.hardened-process.enhanced-security-version-string": "2",
                "com.apple.security.hardened-process.no-guard-objects": True,
            },
            secure_features_support.entitlements_from_secure_features(
                cc_toolchain_forwarder = ios_x1_toolchains,
                rule_label = ctx.label,
                secure_features = [
                    "apple.checked_allocations",
                    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                    "apple.enable_enhanced_security",
                ],
                xcode_version_config = xcode_27,
            ),
        )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow": True,
            "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
            "com.apple.security.hardened-process.no-guard-objects": True,
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = watchos_3slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.checked_allocations",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.checked_allocations_soft_mode",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.checked-allocations": True,
            "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = macos_3slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.adopt_guard_objects",
                "apple.checked_allocations",
                "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )

    # Without the explicit CPA sub-feature, the CPA key is not emitted even on arm64e.x1 slices.
    for x1_toolchains in [ios_3slice, watchos_3slice, macos_3slice]:
        asserts.equals(
            env,
            {
                "com.apple.security.hardened-process": True,
                "com.apple.security.hardened-process.checked-allocations": True,
                "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
                "com.apple.security.hardened-process.enhanced-security-version-string": "2",
                "com.apple.security.hardened-process.no-guard-objects": True,
            },
            secure_features_support.entitlements_from_secure_features(
                cc_toolchain_forwarder = x1_toolchains,
                rule_label = ctx.label,
                secure_features = [
                    "apple.checked_allocations",
                    "apple.checked_allocations_soft_mode",
                    "apple.enable_enhanced_security",
                ],
                xcode_version_config = xcode_27,
            ),
        )

    # Without an arm64e.x1 slice (or on an OS without CPA support), the CPA key is not emitted
    # even when the CPA sub-feature is requested (e.g. Simulator or 2-slice builds).
    for non_cpa_toolchains in [ios_2slice, macos_2slice, visionos_x1]:
        asserts.equals(
            env,
            {
                "com.apple.security.hardened-process": True,
                "com.apple.security.hardened-process.checked-allocations": True,
                "com.apple.security.hardened-process.enhanced-security-version-string": "2",
                "com.apple.security.hardened-process.no-guard-objects": True,
            },
            secure_features_support.entitlements_from_secure_features(
                cc_toolchain_forwarder = non_cpa_toolchains,
                rule_label = ctx.label,
                secure_features = [
                    "apple.checked_allocations",
                    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                    "apple.enable_enhanced_security",
                ],
                xcode_version_config = xcode_27,
            ),
        )

    # Without apple.checked_allocations, the CPA key is not emitted even if an x1 slice is passed.
    asserts.equals(
        env,
        {
            "com.apple.security.hardened-process": True,
            "com.apple.security.hardened-process.enhanced-security-version-string": "2",
            "com.apple.security.hardened-process.no-guard-objects": True,
        },
        secure_features_support.entitlements_from_secure_features(
            cc_toolchain_forwarder = ios_3slice,
            rule_label = ctx.label,
            secure_features = [
                "apple.enable_enhanced_security",
            ],
            xcode_version_config = xcode_27,
        ),
    )

    # Xcode >= 27.0 guard for arm64e.x1 slices.
    for old_xcode in [xcode_none, xcode_26_0, xcode_26_4, xcode_26]:
        for x1_toolchains in [ios_3slice, ios_x1_only, watchos_3slice, macos_3slice]:
            x1_err = secure_features_support.validate_arm64e_x1_xcode_version(
                cc_toolchain_forwarder = x1_toolchains,
                rule_label = ctx.label,
                xcode_version_config = old_xcode,
            )
            asserts.true(env, x1_err != None and "requires Xcode 27.0 or later" in x1_err)
        for non_x1_toolchains in [ios_2slice, macos_2slice]:
            asserts.equals(
                env,
                None,
                secure_features_support.validate_arm64e_x1_xcode_version(
                    cc_toolchain_forwarder = non_x1_toolchains,
                    rule_label = ctx.label,
                    xcode_version_config = old_xcode,
                ),
            )
        target_archs_err = secure_features_support.validate_arm64e_x1_xcode_version(
            rule_label = ctx.label,
            target_archs = ["arm64", "arm64e", "arm64e.x1"],
            xcode_version_config = old_xcode,
        )
        asserts.true(env, target_archs_err != None and "requires Xcode 27.0 or later" in target_archs_err)
        asserts.equals(
            env,
            None,
            secure_features_support.validate_arm64e_x1_xcode_version(
                rule_label = ctx.label,
                target_archs = ["arm64", "arm64e"],
                xcode_version_config = old_xcode,
            ),
        )
    for supported_x1_xcode in [xcode_27, xcode_27_beta]:
        for x1_toolchains in [ios_3slice, ios_x1_only, watchos_3slice, macos_3slice]:
            asserts.equals(
                env,
                None,
                secure_features_support.validate_arm64e_x1_xcode_version(
                    cc_toolchain_forwarder = x1_toolchains,
                    rule_label = ctx.label,
                    xcode_version_config = supported_x1_xcode,
                ),
            )
        asserts.equals(
            env,
            None,
            secure_features_support.validate_arm64e_x1_xcode_version(
                rule_label = ctx.label,
                target_archs = ["arm64", "arm64e", "arm64e.x1"],
                xcode_version_config = supported_x1_xcode,
            ),
        )

    # Precompiled frameworks do not need to declare apple.checked_allocations* in
    # expected_secure_features because MTE is runtime-entitlement-only, while
    # apple.enable_enhanced_security remains allowed in expected_secure_features.
    for expected in [[], ["apple.enable_enhanced_security"]]:
        secure_features_support.validate_expected_secure_features(
            cc_configured_features = struct(
                enabled_features = set([
                    "apple.checked_allocations",
                    "apple.checked_allocations_enable_pure_data",
                    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
                    "apple.checked_allocations_no_tagged_receive",
                    "apple.checked_allocations_soft_mode",
                    "apple.enable_enhanced_security",
                ]),
            ),
            expected_secure_features = expected,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:ios_imported_dynamic_xcframework"),
        )

    asserts.equals(
        env,
        [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
            "com.apple.security.hardened-process.checked-allocations.soft-mode",
        ],
        list(secure_features_support.CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS),
    )
    for key in secure_features_support.CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS:
        asserts.true(env, key in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS)
    asserts.equals(
        env,
        "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
        secure_features_support.CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY,
    )
    asserts.true(
        env,
        secure_features_support.CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS,
    )

    asserts.true(
        env,
        "com.apple.security.hardened-process.no-guard-objects" in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS,
    )
    asserts.true(
        env,
        "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow" in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS,
    )
    asserts.false(
        env,
        "com.apple.security.hardened-process.containment.vm.cow-defeatured" in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS,
    )
    return unittest.end(env)

_secure_features_entitlements_unit_test = unittest.make(
    _secure_features_entitlements_unit_test_impl,
)

analysis_failure_message_with_intel_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:macos_cpus": "x86_64",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_x86_64",
    },
)

analysis_failure_message_with_macos_arm64e_x1_test = make_analysis_failure_message_test(
    config_settings = {
        "//command_line_option:macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
    },
)

def _output_root_for_target(target):
    files = target[DefaultInfo].files.to_list()
    if not files:
        return None
    return files[0].root.path

def _find_objc_link_inputs_containing(target, substring):
    matched_paths = []
    for action in target.actions:
        if action.mnemonic != "ObjcLink":
            continue
        for f in action.inputs.to_list():
            if substring in f.path:
                matched_paths.append(f.path)
    return sorted(set(matched_paths))

def _find_input_roots_with_suffix(target, suffix):
    matched_roots = []
    for action in target.actions:
        for f in action.inputs.to_list():
            if f.path.endswith(suffix):
                matched_roots.append(f.root.path)
    return sorted(set(matched_roots))

def _secure_features_config_sharing_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    expected_root = _output_root_for_target(target_under_test)
    asserts.true(env, expected_root != None, "Expected output files on target_under_test.")

    for shared_target in ctx.attr.same_config_targets:
        asserts.equals(
            env,
            expected_root,
            _output_root_for_target(shared_target),
            "Targets differing only in entitlement-only apple.* secure_features must share the " +
            "same configuration output root.",
        )

    for diff_target in ctx.attr.different_config_targets:
        diff_root = _output_root_for_target(diff_target)
        asserts.true(
            env,
            diff_root != None,
            "Expected output files on different_config_targets entry.",
        )
        asserts.true(
            env,
            expected_root != diff_root,
            "Targets differing in Crosstool secure_features must produce distinct configuration " +
            "output roots.",
        )

    shared_link_substring = ctx.attr.expected_shared_objc_link_input_substring
    if shared_link_substring:
        expected_input_paths = _find_objc_link_inputs_containing(
            target_under_test,
            shared_link_substring,
        )
        asserts.true(
            env,
            bool(expected_input_paths),
            "Expected ObjcLink input containing '{}' on target_under_test.".format(
                shared_link_substring,
            ),
        )
        for shared_target in ctx.attr.same_config_targets:
            asserts.equals(
                env,
                expected_input_paths,
                _find_objc_link_inputs_containing(shared_target, shared_link_substring),
                "Shared dependency '{}' should not be reconfigured across targets differing only " +
                "in apple.* secure_features.".format(shared_link_substring),
            )

    for embedded_suffix in ctx.attr.expected_same_root_input_suffixes:
        embedded_roots = _find_input_roots_with_suffix(target_under_test, embedded_suffix)
        asserts.equals(
            env,
            [expected_root],
            embedded_roots,
            "Embedded input ending with '{}' should share the host configuration output root.".format(
                embedded_suffix,
            ),
        )

    return analysistest.end(env)

def _make_secure_features_config_sharing_test(
        config_settings = {},
        target_under_test_config_settings = None):
    peer_attr_kwargs = {}
    if config_settings:
        peer_attr_kwargs["cfg"] = analysis_test_transition(settings = config_settings)
    return analysistest.make(
        _secure_features_config_sharing_test_impl,
        attrs = {
            "different_config_targets": attr.label_list(default = [], **peer_attr_kwargs),
            "expected_same_root_input_suffixes": attr.string_list(default = []),
            "expected_shared_objc_link_input_substring": attr.string(default = ""),
            "same_config_targets": attr.label_list(default = [], **peer_attr_kwargs),
        },
        config_settings = (
            target_under_test_config_settings if target_under_test_config_settings != None else config_settings
        ),
    )

macos_secure_features_config_sharing_test = _make_secure_features_config_sharing_test(
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
    },
)

macos_stray_cli_apple_feature_config_sharing_test = _make_secure_features_config_sharing_test(
    config_settings = {
        "//command_line_option:features": [],
        "//command_line_option:macos_cpus": "arm64",
    },
    target_under_test_config_settings = {
        "//command_line_option:features": ["apple.enable_enhanced_security"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

ios_device_secure_features_config_sharing_test = _make_secure_features_config_sharing_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["arm64"],
    },
)

ios_simulator_secure_features_config_sharing_test = _make_secure_features_config_sharing_test(
    config_settings = {
        "//command_line_option:ios_multi_cpus": ["sim_arm64"],
    },
)

analysis_target_actions_disable_legacy_signing_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_disable_legacy_signing_compressed_test = make_analysis_target_actions_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

def _entitlements_options_action_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    actions = [a for a in target_under_test.actions if a.mnemonic == "ProcessEntitlementsFiles"]
    if not actions:
        analysistest.fail(env, "No ProcessEntitlementsFiles action found on target.")
        return analysistest.end(env)

    json_str = actions[0].argv[-1]
    if json_str.startswith("'") and json_str.endswith("'"):
        json_str = json_str[1:-1].replace("'\\''", "'")

    entitlements_options = json.decode(json_str).get("entitlements_options", {})
    expected = ctx.attr.expected_validate_macos_application_identifier
    if expected == "omitted":
        asserts.false(
            env,
            "validate_macos_application_identifier" in entitlements_options,
        )
    else:
        asserts.true(
            env,
            "validate_macos_application_identifier" in entitlements_options,
        )
        asserts.equals(
            env,
            False,
            entitlements_options.get("validate_macos_application_identifier"),
        )
    return analysistest.end(env)

entitlements_options_action_test = analysistest.make(
    _entitlements_options_action_test_impl,
    attrs = {
        "expected_validate_macos_application_identifier": attr.string(
            mandatory = True,
            values = ["false", "omitted"],
        ),
    },
)

def _validate_macos_application_identifier_unit_test_impl(ctx):
    env = unittest.begin(ctx)
    macos_prereqs = struct(platform_type = "macos")
    ios_prereqs = struct(platform_type = "ios")

    asserts.true(
        env,
        entitlements_support.should_validate_macos_application_identifier(
            platform_prerequisites = macos_prereqs,
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:app"),
        ),
    )
    asserts.false(
        env,
        entitlements_support.should_validate_macos_application_identifier(
            platform_prerequisites = ios_prereqs,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:app"),
        ),
    )

    return unittest.end(env)

_validate_macos_application_identifier_unit_test = unittest.make(
    _validate_macos_application_identifier_unit_test_impl,
)

def _enhanced_security_entitlements_options_action_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    actions = [a for a in target_under_test.actions if a.mnemonic == "ProcessEntitlementsFiles"]
    if not actions:
        analysistest.fail(env, "No ProcessEntitlementsFiles action found on target.")
        return analysistest.end(env)

    json_str = actions[0].argv[-1]
    if json_str.startswith("'") and json_str.endswith("'"):
        json_str = json_str[1:-1].replace("'\\''", "'")

    entitlements_options = json.decode(json_str).get("entitlements_options", {})
    asserts.true(env, "all_secure_features_keys" in entitlements_options)
    asserts.true(env, "allowed_secure_features_keys" in entitlements_options)
    all_secure_keys = entitlements_options.get("all_secure_features_keys", [])
    allowed_secure_keys = entitlements_options.get("allowed_secure_features_keys", [])
    extra_keys = entitlements_options.get("extra_keys_to_match_profile", [])

    asserts.equals(
        env,
        list(secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS),
        all_secure_keys,
    )
    asserts.false(
        env,
        "com.apple.security.hardened-process.no-guard-objects" in extra_keys,
    )
    asserts.equals(env, len(extra_keys), len(set(extra_keys)))

    expected_profile_keys = [
        key
        for key in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS
        if key != "com.apple.security.hardened-process.no-guard-objects"
    ]
    always_matched = set(ctx.attr.expected_always_matched_keys)
    for key in ctx.attr.expected_always_matched_keys:
        asserts.true(env, key in extra_keys)
    if always_matched:
        always_matched_universe = (
            list(secure_features_support.CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS) + [
                secure_features_support.CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY,
            ]
        )
        for key in always_matched_universe:
            if key in always_matched:
                asserts.true(env, key in allowed_secure_keys)
            else:
                asserts.false(env, key in allowed_secure_keys)
    if ctx.attr.expect_enhanced_security_keys_in_extra_keys:
        for key in expected_profile_keys:
            asserts.true(env, key in extra_keys)
    else:
        for key in expected_profile_keys:
            if key in always_matched:
                asserts.true(env, key in extra_keys)
            else:
                asserts.false(env, key in extra_keys)
    if (
        ctx.attr.expect_empty_allowed_secure_features_keys and
        (ctx.attr.expected_allowed_secure_features_keys or ctx.attr.expected_xcode_27_allowed_secure_features_keys)
    ):
        analysistest.fail(
            env,
            "expect_empty_allowed_secure_features_keys cannot be combined with " +
            "expected_allowed_secure_features_keys or expected_xcode_27_allowed_secure_features_keys.",
        )
    if (
        ctx.attr.expected_allowed_secure_features_keys or
        ctx.attr.expected_xcode_27_allowed_secure_features_keys or
        ctx.attr.expect_empty_allowed_secure_features_keys
    ):
        expected_allowed_keys = list(ctx.attr.expected_allowed_secure_features_keys)
        xcode_version = ctx.attr._xcode_config[XcodeVersionInfo].xcode_version()
        if xcode_version != None and xcode_version >= apple_common.dotted_version("27.0"):
            expected_allowed_keys.extend(ctx.attr.expected_xcode_27_allowed_secure_features_keys)
        asserts.equals(
            env,
            sorted(expected_allowed_keys),
            sorted(allowed_secure_keys),
        )
    if ctx.attr.expected_strip_disallowed_secure_features_keys == "true":
        asserts.true(
            env,
            "strip_disallowed_secure_features_keys" in entitlements_options,
        )
        asserts.equals(
            env,
            True,
            entitlements_options.get("strip_disallowed_secure_features_keys"),
        )
    elif ctx.attr.expected_strip_disallowed_secure_features_keys == "omitted":
        asserts.false(
            env,
            "strip_disallowed_secure_features_keys" in entitlements_options,
        )
    if ctx.attr.expected_validation_mode:
        asserts.equals(
            env,
            ctx.attr.expected_validation_mode,
            entitlements_options.get("validation_mode"),
        )
    return analysistest.end(env)

def _make_enhanced_security_entitlements_options_action_test(config_settings = {}):
    return analysistest.make(
        _enhanced_security_entitlements_options_action_test_impl,
        attrs = apple_support.action_required_attrs() | {
            "expect_empty_allowed_secure_features_keys": attr.bool(default = False),
            "expect_enhanced_security_keys_in_extra_keys": attr.bool(mandatory = True),
            "expected_allowed_secure_features_keys": attr.string_list(default = []),
            "expected_always_matched_keys": attr.string_list(default = []),
            "expected_strip_disallowed_secure_features_keys": attr.string(
                default = "",
                values = ["", "true", "omitted"],
            ),
            "expected_validation_mode": attr.string(default = ""),
            "expected_xcode_27_allowed_secure_features_keys": attr.string_list(default = []),
        },
        config_settings = config_settings,
    )

enhanced_security_entitlements_options_action_test = _make_enhanced_security_entitlements_options_action_test()

enhanced_security_entitlements_options_disabled_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: False,
    },
)

enhanced_security_entitlements_options_enabled_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: True,
    },
)

enhanced_security_entitlements_options_ios_arm64e_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: False,
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e"],
    },
)

enhanced_security_entitlements_options_ios_arm64e_x1_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: False,
        "//command_line_option:ios_multi_cpus": ["arm64", "arm64e", "arm64e.x1"],
    },
)

enhanced_security_entitlements_options_macos_arm64e_x1_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: False,
        "//command_line_option:macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
    },
)

enhanced_security_entitlements_options_watchos_arm64e_x1_action_test = _make_enhanced_security_entitlements_options_action_test(
    config_settings = {
        build_settings_labels.validate_enhanced_security_entitlements: False,
        "//command_line_option:watchos_cpus": ["arm64", "arm64e", "arm64e.x1"],
    },
)

def _validate_enhanced_security_entitlements_unit_test_impl(ctx):
    env = unittest.begin(ctx)
    enabled_settings = struct(validate_enhanced_security_entitlements = True)
    disabled_settings = struct(validate_enhanced_security_entitlements = False)
    expected_profile_keys = [
        key
        for key in secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS
        if key != "com.apple.security.hardened-process.no-guard-objects"
    ]

    asserts.true(
        env,
        entitlements_support.should_validate_enhanced_security_entitlements(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app"),
        ),
    )
    asserts.equals(
        env,
        expected_profile_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app"),
        ),
    )
    asserts.true(
        env,
        entitlements_support.should_validate_enhanced_security_entitlements(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app"),
        ),
    )
    asserts.equals(
        env,
        expected_profile_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app"),
        ),
    )
    asserts.true(
        env,
        entitlements_support.should_validate_enhanced_security_entitlements(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/watchos:simple_pointer_authentication_app"),
        ),
    )
    asserts.equals(
        env,
        expected_profile_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/watchos:simple_pointer_authentication_app"),
        ),
    )
    asserts.true(
        env,
        entitlements_support.should_validate_enhanced_security_entitlements(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app.__internal__.__test_bundle"),
        ),
    )
    asserts.equals(
        env,
        expected_profile_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = enabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app.__internal__.__test_bundle"),
        ),
    )
    asserts.false(
        env,
        entitlements_support.should_validate_enhanced_security_entitlements(
            build_settings = disabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app"),
        ),
    )
    asserts.equals(
        env,
        [],
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app"),
        ),
    )
    asserts.equals(
        env,
        [],
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app"),
        ),
    )
    asserts.equals(
        env,
        ["com.apple.security.hardened-process.checked-allocations"],
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:app_checked_allocations"),
        ),
    )
    asserts.equals(
        env,
        [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.soft-mode",
        ],
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = [
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.checked-allocations",
            ],
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:app_checked_allocations"),
        ),
    )
    all_mte_keys = list(secure_features_support.CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS)
    cpa_key = secure_features_support.CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY
    all_always_matched_keys = all_mte_keys + [cpa_key]
    asserts.equals(
        env,
        all_mte_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = all_mte_keys + ["com.apple.security.hardened-process"],
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app"),
        ),
    )
    asserts.equals(
        env,
        [
            "com.apple.security.hardened-process.checked-allocations",
            cpa_key,
        ],
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                cpa_key,
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            rule_label = Label("//test/starlark_tests/targets_under_test/ios:app_checked_allocations"),
        ),
    )
    asserts.equals(
        env,
        all_always_matched_keys,
        entitlements_support.secure_features_keys_to_match_profile(
            build_settings = disabled_settings,
            emitted_secure_features_keys = all_always_matched_keys + ["com.apple.security.hardened-process"],
            rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app"),
        ),
    )
    enabled_with_mte_keys = entitlements_support.secure_features_keys_to_match_profile(
        build_settings = enabled_settings,
        emitted_secure_features_keys = all_always_matched_keys + ["com.apple.security.hardened-process"],
        rule_label = Label("//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app"),
    )
    asserts.equals(env, expected_profile_keys, enabled_with_mte_keys)
    asserts.equals(env, len(enabled_with_mte_keys), len(set(enabled_with_mte_keys)))

    return unittest.end(env)

_validate_enhanced_security_entitlements_unit_test = unittest.make(
    _validate_enhanced_security_entitlements_unit_test_impl,
)

analysis_target_actions_macos_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_tree_artifacts_macos_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        build_settings_labels.signing_certificate_name: "",
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_macos_codesigning_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

analysis_target_actions_xplat_imported_framework_processor_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.force_codesigningtool_on_mac: False,
        build_settings_labels.force_imported_dynamic_framework_processor_on_mac: False,
        build_settings_labels.signing_certificate_name: "",
        "//command_line_option:macos_cpus": "arm64",
    },
)

def macos_application_test_suite(name):
    """Test suite for macos_application.

    Args:
      name: the base name to be used in things created by this macro
    """
    apple_verification_test(
        name = "{}_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    # Verifies that a macOS app with a versioned framework, ad-hoc signed on Linux via adhoc_sign
    # (ProcessAndSign on xplat), passes `codesign --verify` on macOS.
    apple_verification_test(
        name = "{}_xplat_codesigning_with_fmwk_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_tree_artifact_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_imported_unversioned_fmwk_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_unversioned_fmwk",
        expected_error = "Error: The contents of macOS frameworks must be defined within a Versions/A directory.",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_entitlements_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    # Verifies that XML and DER entitlements embedded on Linux via adhoc_sign (ProcessAndSign on
    # xplat) are readable via `codesign --display` on macOS.
    apple_verification_test(
        name = "{}_xplat_codesigning_entitlements_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        tags = [name],
    )

    # Tests that the required Xcode 26 entitlements are added when enhanced security features are
    # assigned to a target.
    apple_verification_test(
        name = "{}_enhanced_security_features_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process"],
        },
        tags = [name],
    )
    apple_verification_test(
        name = "{}_enhanced_security_features_xcode_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_enhanced_security_adopt_guard_objects_xcode_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_adopt_guard_objects_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": ["com.apple.security.hardened-process.no-guard-objects"],
            "ENTITLEMENTS_KEY": ["com.apple.security.hardened-process.enhanced-security-version-string"],
            "ENTITLEMENT_VALUES": ["com.apple.security.hardened-process.enhanced-security-version-string=2"],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.dyld-ro=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [
            name,
        ],
    )
    apple_verification_test(
        name = "{}_xplat_codesigning_enhanced_security_without_entitlements_or_profile_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.dyld-ro=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [
            name,
        ],
    )
    analysis_target_actions_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        target_mnemonic = "ProcessEntitlementsFiles",
        tags = [
            name,
        ],
    )
    analysis_target_actions_test(
        name = "{}_enhanced_security_without_entitlements_or_profile_dossier_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        target_mnemonic = "GenerateCodesigningDossier",
        expected_argv = ["--entitlements-file-path"],
        expected_inputs = [
            "simple_enhanced_security_app_without_entitlements_or_profile_entitlements.entitlements",
        ],
        not_expected_argv = ["--provisioning-profile-path"],
        tags = [
            name,
        ],
    )
    analysis_failure_message_test(
        name = "{}_enhanced_security_adopt_guard_objects_missing_xcode_opt_in_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_adopt_guard_objects_without_opt_in_app",
        expected_error = """
Apple enhanced security features were requested, but the build is missing the required feature \
"apple.enable_enhanced_security" that is needed to enable required entitlements in Xcode 26.0 or later.
""",
        tags = [name],
    )
    _secure_features_entitlements_unit_test(
        name = "{}_secure_features_entitlements_unit_test".format(name),
        tags = [name],
    )

    # Verifies pre-signed imported frameworks are not re-signed by ProcessAndSign.
    apple_verification_test(
        name = "{}_imported_versioned_fmwk_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_versioned_fmwk",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_imported_versioned_static_framework_xcframework_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_codesigningtool_on_mac: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_static_versioned_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_imported_versioned_xcframework_codesign_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_imported_versioned_xcframework_xplat_processor_codesign_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        verifier_script = "verifier_scripts/codesign_verifier.sh",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_imported_versioned_xcframework_xplat_processor_contents_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.force_imported_dynamic_framework_processor_on_mac: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/generated_dynamic_macos_versioned_xcframework",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        not_contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Modules/module.modulemap",
        ],
        assert_file_permissions = {
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist": "644",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/generated_dynamic_macos_versioned_xcframework": "755",
        },
        is_symlink = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_additional_contents_test".format(name),
        build_type = "device",
        contains = [
            "$CONTENT_ROOT/Additional/additional.txt",
            "$CONTENT_ROOT/Nested/non_nested.txt",
            "$CONTENT_ROOT/Nested/nested/nested.txt",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_correct_rpath_header_value_test".format(name),
        build_type = "device",
        binary_test_file = "$CONTENT_ROOT/MacOS/app",
        macho_load_commands_contain = ["path @executable_path/../Frameworks (offset 12)"],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_resources_test".format(name),
        build_type = "device",
        contains = [
            "$CONTENT_ROOT/Resources/resource_bundle.bundle/Info.plist",
            "$CONTENT_ROOT/Resources/Another.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_strings_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        contains = [
            "$RESOURCE_ROOT/localization.bundle/en.lproj/files.stringsdict",
            "$RESOURCE_ROOT/localization.bundle/en.lproj/greetings.strings",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_custom_linkopts_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_special_linkopts",
        binary_test_file = "$CONTENT_ROOT/MacOS/app_special_linkopts",
        compilation_mode = "opt",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_linkopts_test_main"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_bundle_name_with_space_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_space_in_bundle_name",
        compilation_mode = "opt",
        contains = [
            "$ARCHIVE_ROOT/app with space.app",
        ],
        not_contains = [
            "$ARCHIVE_ROOT/app.app",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_additional_contents_bundling_app_with_bundles_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_bundling_app",
        contains = [
            "$ARCHIVE_ROOT/app_bundling_app.app/Contents/Helpers/app_basic_swift.app",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_additional_contents_bundling_app_with_zips_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.use_tree_artifacts_outputs: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_bundling_app",
        contains = [
            "$ARCHIVE_ROOT/app_bundling_app.app/Contents/Helpers/app_basic_swift.app",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_prebuilt_dynamic_versioned_framework_dependency_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_versioned_fmwk",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/generated_macos_dynamic_versioned_fmwk",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/generated_macos_dynamic_versioned_fmwk",
        ],
        not_contains = [
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/B/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/B/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/B/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/B/generated_macos_dynamic_versioned_fmwk",
        ],
        assert_file_permissions = {
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/Resources/Info.plist": "644",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/A/generated_macos_dynamic_versioned_fmwk": "755",
        },
        is_symlink = [
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_macos_dynamic_versioned_fmwk.framework/generated_macos_dynamic_versioned_fmwk",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_prebuilt_static_versioned_xcframework_dependency_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_static_versioned_xcframework",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/generated_static_macos_versioned_xcframework",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/generated_static_macos_versioned_xcframework",
        ],
        not_contains = [
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/B/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/B/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/B/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/B/generated_static_macos_versioned_xcframework",
        ],
        assert_file_permissions = {
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist": "644",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/A/generated_static_macos_versioned_xcframework": "755",
        },
        is_symlink = [
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_static_macos_versioned_xcframework.framework/generated_static_macos_versioned_xcframework",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_prebuilt_dynamic_versioned_xcframework_dependency_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/generated_dynamic_macos_versioned_xcframework",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        not_contains = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/B/Headers/SharedClass.h",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/B/Modules/module.modulemap",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/B/Resources/Info.plist",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/B/generated_dynamic_macos_versioned_xcframework",
        ],
        assert_file_permissions = {
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/Resources/Info.plist": "644",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/A/generated_dynamic_macos_versioned_xcframework": "755",
        },
        is_symlink = [
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Resources",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/Versions/Current",
            "$CONTENT_ROOT/Frameworks/generated_dynamic_macos_versioned_xcframework.framework/generated_dynamic_macos_versioned_xcframework",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        output_group_name = "dsyms",
        expected_outputs = [
            "app.app.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_files_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_direct_dsyms = [
            "app.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app.app.dSYM",
        ],
        tags = [name],
    )

    analysis_runfiles_dsym_test(
        name = "{}_runfiles_dsymutil_bundle_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_runfiles = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/app.app.dSYM",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_files_test_with_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app with space in target name",
        output_group_name = "dsyms",
        expected_outputs = [
            "app with space in target name.app.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_files_test_with_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app with space in target name",
        expected_direct_dsyms = [
            "app with space in target name.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app with space in target name.app.dSYM",
        ],
        tags = [name],
    )

    analysis_runfiles_dsym_test(
        name = "{}_runfiles_dsymutil_bundle_test_with_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app with space in target name",
        expected_runfiles = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/app with space in target name.app.dSYM",
        ],
        tags = [name],
    )

    analysis_output_group_info_files_test(
        name = "{}_dsyms_output_group_dsymutil_bundle_files_test_with_bundle_name_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_space_in_bundle_name",
        output_group_name = "dsyms",
        expected_outputs = [
            "app with space.app.dSYM",
        ],
        tags = [name],
    )
    apple_dsym_bundle_info_test(
        name = "{}_dsym_bundle_info_dsymutil_bundle_files_test_with_bundle_name_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_space_in_bundle_name",
        expected_direct_dsyms = [
            "app with space.app.dSYM",
        ],
        expected_transitive_dsyms = [
            "app with space.app.dSYM",
        ],
        tags = [name],
    )

    analysis_runfiles_dsym_test(
        name = "{}_runfiles_dsymutil_bundle_test_with_bundle_name_spaces".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_space_in_bundle_name",
        expected_runfiles = [
            "third_party/bazel_rules/rules_apple/test/starlark_tests/targets_under_test/macos/app with space.app.dSYM",
        ],
        tags = [name],
    )

    directory_test(
        name = "{}_dsym_directory_test".format(name),
        apple_generate_dsym = True,
        build_type = "device",
        compilation_mode = "opt",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_directories = {
            "app.app.dSYM": [
                "Contents/Resources/DWARF/app_bin",
                "Contents/Info.plist",
            ],
        },
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_values = {
            "BuildMachineOSBuild": "*",
            "CFBundleExecutable": "app",
            "CFBundleIdentifier": "com.google.example",
            "CFBundleName": "app",
            "CFBundlePackageType": "APPL",
            "CFBundleSupportedPlatforms:0": "MacOSX",
            "DTCompiler": "com.apple.compilers.llvm.clang.1_0",
            "DTPlatformBuild": "*",
            "DTPlatformName": "macosx",
            "DTPlatformVersion": "*",
            "DTSDKBuild": "*",
            "DTSDKName": "macosx*",
            "DTXcode": "*",
            "DTXcodeBuild": "*",
            "LSMinimumSystemVersion": common.min_os_macos.min_deployment_target,
        },
        tags = [name],
    )

    # Tests xcasset tool is passed the correct arguments.
    analysis_target_actions_test(
        name = "{}_xcasset_actool_argv".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_mnemonic = "AssetCatalogCompile",
        expected_argv = [
            "--compile",
            "--minimum-deployment-target " + common.min_os_macos.min_deployment_target,
            "--platform macosx",
        ],
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_multiple_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_multiple_infoplists",
        expected_values = {
            "AnotherKey": "AnotherValue",
            "CFBundleExecutable": "app_multiple_infoplists",
        },
        tags = [name],
    )

    # Verify importing versioned framework with tree artifacts enabled requires disabling legacy
    # signing.
    analysis_failure_message_with_tree_artifact_outputs_test(
        name = "{}_fails_with_imported_versioned_framework_and_tree_artifact_outputs".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_versioned_fmwk",
        expected_error = (
            "Error: \"imported_dynamic_versioned_fmwk\" does not support versioned frameworks " +
            "with the bundle outputs feature/build setting without disabling legacy signing."
        ),
        tags = [name],
    )

    # Test app with App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_contains_app_intents_metadata_bundle".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_app_intents",
        contains = [
            "$RESOURCE_ROOT/Metadata.appintents/extract.actionsdata",
            "$RESOURCE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_app_intents",
        validation_file_name = "app_with_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_hinted_app_intent_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    # Test app with transitive App Intents generates and bundles Metadata.appintents bundle.
    archive_contents_test(
        name = "{}_with_transitive_app_intents_contains_app_intents_metadata_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_transitive_app_intents",
        contains = [
            "$RESOURCE_ROOT/Metadata.appintents/extract.actionsdata",
            "$RESOURCE_ROOT/Metadata.appintents/version.json",
        ],
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_with_transitive_app_intents_conformances_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_transitive_app_intents",
        validation_file_name = "app_with_transitive_app_intents_app_intents_conformances_validation.txt",
        allow_empty = True,
        tags = [name],
    )
    validation_output_contents_test(
        name = "{}_with_transitive_app_intents_aspect_validation_execution_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_transitive_app_intents",
        validation_file_name = "hinted_app_intent_app_intents_validation.txt",
        allow_empty = True,
        tags = [name],
    )

    infoplist_contents_test(
        name = "{}_capability_set_derived_bundle_id_plist_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_capability_set_derived_bundle_id",
        expected_values = {
            "CFBundleIdentifier": "com.bazel.app.example",
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_is_building_apple_bundle_test".format(name),
        build_type = "simulator",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:bundled_app_to_test_building_apple_bundle",
        binary_test_file = "$CONTENT_ROOT/MacOS/bundled_app_to_test_building_apple_bundle",
        binary_test_architecture = "arm64",
        binary_contains_symbols = ["_IsBuildingAppleBundle"],
        binary_not_contains_symbols = ["_IsNotBuildingAppleBundle"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_with_fmwk_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk",
        contains = [
            "$CONTENT_ROOT/Frameworks/fmwk.framework/Versions/A/fmwk",
            "$CONTENT_ROOT/Frameworks/fmwk.framework/Versions/A/Resources/Info.plist",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_with_ext_with_fmwk_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_ext_with_fmwk",
        contains = [
            "$CONTENT_ROOT/Frameworks/fmwk.framework/Versions/A/fmwk",
            "$CONTENT_ROOT/Frameworks/fmwk.framework/Versions/A/Resources/Info.plist",
            "$CONTENT_ROOT/PlugIns/ext_with_fmwk.appex/Contents/MacOS/ext_with_fmwk",
        ],
        not_contains = [
            "$CONTENT_ROOT/PlugIns/ext_with_fmwk.appex/Contents/Frameworks/fmwk.framework/Versions/A/fmwk",
        ],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_pkginfo_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_app_fixture",
        contains = [
            "$CONTENT_ROOT/PkgInfo",
        ],
        text_test_file = "$CONTENT_ROOT/PkgInfo",
        text_test_values = [
            "^APPL????$",
        ],
        tags = [name],
    )

    analysis_failure_message_with_intel_test(
        name = "{}_x86_64_macos_27_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_minimum_os_intel_deprecation",
        expected_error = "macOS 27.0 and later is Apple Silicon only, and has no Intel native counterpart.",
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_defaults_to_arm64_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_minimum_os_intel_deprecation",
        binary_test_file = "$CONTENT_ROOT/MacOS/app_minimum_os_intel_deprecation",
        binary_test_architecture = "arm64",
        cpus = {"macos_cpus": []},
        binary_contains_symbols = ["_main"],
        tags = [
            name,
        ],
    )

    analysis_target_actions_disable_legacy_signing_test(
        name = "{}_disable_legacy_signing_skips_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_mnemonic = "BundleApp",
        expected_argv = ["--control_schema_version=2"],
        expected_content = ["app.zip"],
        not_expected_content = ['"compression_level"', "unprocessed_archive.zip"],
        not_expected_mnemonic = ["ProcessAndSign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    analysis_target_actions_disable_legacy_signing_compressed_test(
        name = "{}_disable_legacy_signing_compressed_skips_process_and_sign_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_mnemonic = "BundleApp",
        expected_argv = ["--control_schema_version=2"],
        expected_content = ["app.zip", '"compression_level":6'],
        not_expected_content = ["unprocessed_archive.zip"],
        not_expected_mnemonic = ["ProcessAndSign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    archive_contents_test(
        name = "{}_disable_legacy_signing_contents_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_features = ["disable_legacy_signing"],
        contains = [
            "$CONTENT_ROOT/Info.plist",
            "$CONTENT_ROOT/MacOS/app",
            "$CONTENT_ROOT/PkgInfo",
        ],
        tags = [name],
    )

    _validate_macos_application_identifier_unit_test(
        name = "{}_validate_macos_application_identifier_unit_test".format(name),
        tags = [name],
    )

    entitlements_options_action_test(
        name = "{}_validate_macos_application_identifier_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_validate_macos_application_identifier = "omitted",
        tags = [name],
    )

    entitlements_options_action_test(
        name = "{}_validate_macos_application_identifier_omitted_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        expected_validate_macos_application_identifier = "omitted",
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_macos_application_identifier_injects_entitlement_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": ["com.apple.application-identifier"],
            "ENTITLEMENT_VALUES": ["com.apple.application-identifier=FOOBARBAZ1.*"],
        },
        tags = [name],
    )

    analysis_target_actions_macos_signing_test(
        name = "{}_process_and_sign_unprovisioned_uses_codesign_when_forced_on_mac_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["/usr/bin/codesign"],
        not_expected_content = ["adhoc_sign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_tree_artifacts_macos_signing_test(
        name = "{}_bundle_tree_app_unprovisioned_uses_codesign_when_forced_on_mac_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_icon_bundle",
        target_mnemonic = "BundleTreeApp",
        expected_content = ["/usr/bin/codesign"],
        not_expected_content = ["adhoc_sign"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_xplat_codesigning_test(
        name = "{}_process_and_sign_provisioned_uses_codesign_on_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_mnemonic = "ProcessAndSign",
        expected_argv = ["should_sign"],
        expected_content = ["/usr/bin/codesign", "--mobileprovision"],
        not_expected_content = ["adhoc_sign"],
        expected_inputs = ["_macos.provisionprofile"],
        expected_execution_requirements = {
            "no-sandbox": "1",
            "requires-darwin": "",
        },
        tags = [name],
    )

    analysis_target_actions_macos_codesigning_test(
        name = "{}_imported_versioned_fmwk_excludes_presigned_framework_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_versioned_fmwk",
        target_mnemonic = "ProcessAndSign",
        expected_content = [
            '--signed_path "$WORK_DIR/app_with_imported_versioned_fmwk.app/Contents/Frameworks/generated_macos_dynamic_versioned_fmwk.framework"',
        ],
        tags = [name],
    )

    analysis_target_actions_xplat_imported_framework_processor_test(
        name = "{}_imported_versioned_xcframework_xplat_processor_omits_darwin_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_imported_dynamic_versioned_xcframework",
        target_mnemonic = "ImportedDynamicFrameworkProcessor",
        expected_argv = ["--disable-signing"],
        not_expected_argv = ["--codesign"],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    plisttool_action_test(
        name = "{}_root_infoplist_requires_version_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "info_plist_options": {
                "version_keys_required": True,
            },
        }),
        tags = [name],
    )

    _validate_enhanced_security_entitlements_unit_test(
        name = "{}_validate_enhanced_security_entitlements_unit_test".format(name),
        tags = [name],
    )

    enhanced_security_entitlements_options_action_test(
        name = "{}_validate_enhanced_security_entitlements_default_disabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_strip_disallowed_secure_features_keys = "omitted",
        tags = [name],
    )

    enhanced_security_entitlements_options_disabled_action_test(
        name = "{}_validate_enhanced_security_entitlements_disabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_strip_disallowed_secure_features_keys = "omitted",
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.enhanced-security-version-string",
        ],
        expected_strip_disallowed_secure_features_keys = "omitted",
        expected_xcode_27_allowed_secure_features_keys = [
            "com.apple.security.hardened-process.no-guard-objects",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_action_test(
        name = "{}_validate_enhanced_security_entitlements_default_disabled_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.enhanced-security-version-string",
            "com.apple.security.hardened-process.hardened-heap",
        ],
        expected_strip_disallowed_secure_features_keys = "omitted",
        expected_xcode_27_allowed_secure_features_keys = [
            "com.apple.security.hardened-process.no-guard-objects",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_disabled_action_test(
        name = "{}_validate_enhanced_security_entitlements_disabled_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_strip_disallowed_secure_features_keys = "omitted",
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_strip_disallowed_secure_features_keys = "omitted",
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_extracted_entitlements_strips_disallowed_secure_features_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_enhanced_security_app_with_extracted_entitlements",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.enhanced-security-version-string",
        ],
        expected_strip_disallowed_secure_features_keys = "true",
        expected_xcode_27_allowed_secure_features_keys = [
            "com.apple.security.hardened-process.no-guard-objects",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_extracted_entitlements_without_secure_feature_entitlements_strips_all_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_extracted_entitlements_without_enhanced_security",
        expect_empty_allowed_secure_features_keys = True,
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_strip_disallowed_secure_features_keys = "true",
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_adopt_guard_objects_extracted_entitlements_strips_no_guard_objects_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_adopt_guard_objects_with_extracted_entitlements",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.enhanced-security-version-string",
        ],
        expected_strip_disallowed_secure_features_keys = "true",
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_without_entitlements_or_profile_omits_strip_disallowed_secure_features_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.dyld-ro",
            "com.apple.security.hardened-process.enhanced-security-version-string",
        ],
        expected_strip_disallowed_secure_features_keys = "omitted",
        expected_xcode_27_allowed_secure_features_keys = [
            "com.apple.security.hardened-process.no-guard-objects",
        ],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
                "com.apple.security.hardened-process.no-guard-objects",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
                "com.apple.security.hardened-process.no-guard-objects=true",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_disabled_unmodified_profile_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "False",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_enhanced_security_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_validate_enhanced_security_entitlements_enabled_without_profile_device_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.validate_enhanced_security_entitlements: "True",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app_without_entitlements_or_profile",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.dyld-ro",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.dyld-ro=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    enhanced_security_entitlements_options_action_test(
        name = "{}_checked_allocations_always_matched_profile_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
            "com.apple.security.hardened-process.checked-allocations.soft-mode",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_enabled_action_test(
        name = "{}_checked_allocations_enabled_profile_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app",
        expect_enhanced_security_keys_in_extra_keys = True,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
            "com.apple.security.hardened-process.checked-allocations.soft-mode",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_action_test(
        name = "{}_checked_allocations_always_matched_profile_keys_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_action_test(
        name = "{}_checked_allocations_all_subfeatures_always_matched_profile_keys_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_all_subfeatures",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
            "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
            "com.apple.security.hardened-process.checked-allocations.soft-mode",
        ],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_enhanced_security_checked_allocations_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_checked_allocations_app",
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data=true",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive=true",
                "com.apple.security.hardened-process.checked-allocations.soft-mode=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    enhanced_security_entitlements_options_ios_arm64e_action_test(
        name = "{}_checked_allocations_arm64e_without_x1_omits_cpa_profile_key_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
        ],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_ios_arm64e_x1_action_test(
        name = "{}_arm64e_x1_only_extracted_entitlements_strips_disallowed_secure_features_keys_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_arm64e_x1_only_with_extracted_entitlements",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_allowed_secure_features_keys = [
            "com.apple.security.hardened-process",
            "com.apple.security.hardened-process.enhanced-security-version-string",
        ],
        expected_strip_disallowed_secure_features_keys = "true",
        expected_validation_mode = "error",
        expected_xcode_27_allowed_secure_features_keys = [
            "com.apple.security.hardened-process.no-guard-objects",
        ],
        tags = [name],
    )

    enhanced_security_entitlements_options_ios_arm64e_x1_action_test(
        name = "{}_arm64e_x1_mte_without_cpa_omits_cpa_profile_key_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
        ],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_ios_arm64e_x1_action_test(
        name = "{}_checked_pointer_arithmetic_always_matched_profile_key_on_ios_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_checked_allocations_cpa",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
        ],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_macos_arm64e_x1_action_test(
        name = "{}_arm64e_x1_only_omits_mte_and_cpa_profile_keys_on_macos_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_arm64e_x1_only",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_watchos_arm64e_x1_action_test(
        name = "{}_arm64e_x1_only_omits_mte_and_cpa_profile_keys_on_watchos_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_arm64e_x1_only",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_macos_arm64e_x1_action_test(
        name = "{}_checked_pointer_arithmetic_always_matched_profile_key_on_macos_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_checked_allocations_cpa",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
        ],
        expected_validation_mode = "error",
        tags = [name],
    )

    enhanced_security_entitlements_options_watchos_arm64e_x1_action_test(
        name = "{}_checked_pointer_arithmetic_always_matched_profile_key_on_watchos_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/watchos:app_checked_allocations_cpa",
        expect_enhanced_security_keys_in_extra_keys = False,
        expected_always_matched_keys = [
            "com.apple.security.hardened-process.checked-allocations",
            "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
        ],
        expected_validation_mode = "error",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_arm64e_x1_only_slice_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_arm64e_x1_only",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_only_omits_mte_and_cpa_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_arm64e_x1_only",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    archive_contents_test(
        name = "{}_arm64e_x1_checked_pointer_arithmetic_slice_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_checked_allocations_cpa",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        binary_test_file = "$BINARY",
        binary_test_architecture = "arm64e.x1",
        macho_load_commands_contain = ["cmd LC_BUILD_VERSION", "platform MACOS"],
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64e_x1_checked_pointer_arithmetic_entitlements_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_checked_allocations_cpa",
        cpus = {
            "macos_cpus": ["arm64", "arm64e", "arm64e.x1"],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
                "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    apple_verification_test(
        name = "{}_arm64_and_arm64e_omits_cpa_entitlement_device_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_checked_allocations_cpa",
        cpus = {
            "macos_cpus": ["arm64", "arm64e"],
        },
        verifier_script = "verifier_scripts/entitlements_verifier.sh",
        env = {
            "ABSENT_ENTITLEMENT_KEYS": [
                "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
                "com.apple.security.hardened-process.checked-allocations.soft-mode",
            ],
            "ENTITLEMENTS_KEY": [
                "com.apple.security.hardened-process",
                "com.apple.security.hardened-process.checked-allocations",
                "com.apple.security.hardened-process.enhanced-security-version-string",
            ],
            "ENTITLEMENT_VALUES": [
                "com.apple.security.hardened-process=true",
                "com.apple.security.hardened-process.checked-allocations=true",
                "com.apple.security.hardened-process.enhanced-security-version-string=2",
            ],
        },
        tags = [name],
    )

    analysis_failure_message_with_macos_arm64e_x1_test(
        name = "{}_arm64e_x1_without_secure_features_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/macos:app` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.

Please add `secure_features = ["apple.enable_enhanced_security"]` (along with any other desired \
Enhanced Security features) to \
`//test/starlark_tests/targets_under_test/macos:app`, or \
remove `arm64e.x1` from the requested target CPUs. Note that for App Store distribution, \
`arm64e.x1` should be built alongside `arm64` and `arm64e` (for example, \
`--macos_cpus=arm64,arm64e,arm64e.x1`).
""",
        tags = [name],
    )

    analysis_failure_message_with_macos_arm64e_x1_test(
        name = "{}_cmd_app_without_bundle_id_arm64e_x1_should_fail_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:cmd_app_basic",
        expected_error = """
Building `//test/starlark_tests/targets_under_test/macos:cmd_app_basic` \
for the `arm64e.x1` architecture requires opting into Apple Enhanced Security by adding \
"apple.enable_enhanced_security" to the target's `secure_features` attribute.
""",
        tags = [name],
    )

    macos_secure_features_config_sharing_test(
        name = "{}_entitlement_only_secure_features_share_config_macos_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        same_config_targets = [
            "//test/starlark_tests/targets_under_test/macos:app",
            "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_adopt_guard_objects_app",
        ],
        tags = [name],
    )

    macos_stray_cli_apple_feature_config_sharing_test(
        name = "{}_stray_cli_apple_secure_feature_stripped_macos_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:simple_enhanced_security_app",
        same_config_targets = [
            "//test/starlark_tests/targets_under_test/macos:app",
        ],
        tags = [name],
    )

    macos_secure_features_config_sharing_test(
        name = "{}_crosstool_secure_features_split_config_macos_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:pointer_authentication_dylib",
        different_config_targets = [
            "//test/starlark_tests/targets_under_test/macos:simple_trivial_auto_var_init_dylib",
        ],
        tags = [name],
    )

    ios_device_secure_features_config_sharing_test(
        name = "{}_entitlement_only_secure_features_share_config_host_and_extension_ios_device_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_fmwk_and_standard_extension",
        same_config_targets = [
            "//test/starlark_tests/targets_under_test/ios:ext",
        ],
        expected_shared_objc_link_input_substring = "objc_main_lib",
        expected_same_root_input_suffixes = [
            "/ext-intermediates/Info.plist",
        ],
        tags = [name],
    )

    ios_simulator_secure_features_config_sharing_test(
        name = "{}_entitlement_only_secure_features_share_config_host_and_extension_ios_simulator_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:simple_pointer_authentication_app_with_fmwk_and_standard_extension",
        same_config_targets = [
            "//test/starlark_tests/targets_under_test/ios:ext",
        ],
        expected_shared_objc_link_input_substring = "objc_main_lib",
        expected_same_root_input_suffixes = [
            "/ext-intermediates/Info.plist",
        ],
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
