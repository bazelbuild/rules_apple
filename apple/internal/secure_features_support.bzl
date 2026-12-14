# Copyright 2025 The Bazel Authors. All rights reserved.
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

"""Enhanced security feature support methods."""

load(
    "@build_bazel_apple_support//lib:providers.bzl",
    "ApplePlatformInfo",
)
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

_ALLOWED_USERS_OF_ARM64E_WITHOUT_ENHANCED_SECURITY = []

# The name of the secure feature that opts into Guard Objects on Xcode 27.0 or later by removing the
# default "com.apple.security.hardened-process.no-guard-objects" opt-out entitlement.
_ADOPT_GUARD_OBJECTS = "apple.adopt_guard_objects"

# The name of the secure feature that's required for opting into any set of enhanced security
# features on Xcode 26.0 or later.
_REQUIRED_XCODE_26_OPT_IN = "apple.enable_enhanced_security"

# Secure features for ARM MTE Hardware Memory Tagging (Xcode 26.4+; ios, macos, visionos, watchos)
# and Checked Pointer Arithmetic overflow enforcement (Xcode 27.0+; ios, macos, watchos).
_CHECKED_ALLOCATIONS = "apple.checked_allocations"
_CHECKED_ALLOCATIONS_ENABLE_PURE_DATA = "apple.checked_allocations_enable_pure_data"
_CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW = (
    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow"
)
_CHECKED_ALLOCATIONS_NO_TAGGED_RECEIVE = "apple.checked_allocations_no_tagged_receive"
_CHECKED_ALLOCATIONS_SOFT_MODE = "apple.checked_allocations_soft_mode"

_CHECKED_ALLOCATIONS_SUBFEATURES = set([
    _CHECKED_ALLOCATIONS_ENABLE_PURE_DATA,
    _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW,
    _CHECKED_ALLOCATIONS_NO_TAGGED_RECEIVE,
    _CHECKED_ALLOCATIONS_SOFT_MODE,
])

_ALL_CHECKED_ALLOCATIONS_SECURE_FEATURES = set([
    _CHECKED_ALLOCATIONS,
]) | _CHECKED_ALLOCATIONS_SUBFEATURES

_CHECKED_ALLOCATIONS_SUPPORTED_OSES = set([
    "ios",
    "macos",
    "visionos",
    "watchos",
])

_ARM64E_X1_ARCH = "arm64e.x1"

_MIN_ARM64E_X1_XCODE_VERSION = apple_common.dotted_version("27.0")

_CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES = set([
    "ios",
    "macos",
    "watchos",
])

_CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY = (
    "com.apple.security.hardened-process.checked-allocations." +
    "enforce-checked-pointer-arithmetic-overflow"
)

_OS_TO_CPUS_FLAG = {
    "ios": "--ios_multi_cpus",
    "macos": "--macos_cpus",
    "tvos": "--tvos_cpus",
    "visionos": "--visionos_cpus",
    "watchos": "--watchos_cpus",
}

_MIN_CHECKED_ALLOCATIONS_XCODE_VERSION = apple_common.dotted_version("26.4")

# Entitlement keys emitted by the ARM MTE `apple.checked_allocations*` secure features.
_CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS = [
    "com.apple.security.hardened-process.checked-allocations",
    "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
    "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
    "com.apple.security.hardened-process.checked-allocations.soft-mode",
]

# Every key that has been defined for the entitlements of Enhanced Security capabilities, including
# those that have been deprecated or unused.
_ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS = [
    # Required opt-in entitlement for Xcode 26.0
    "com.apple.security.hardened-process",
    # Read-only platform memory.
    "com.apple.security.hardened-process.dyld-ro",
    # All forms of typed allocator support.
    "com.apple.security.hardened-process.hardened-heap",
    # Required opt-in entitlements for Xcode 26.0 - only the "-string" variant is functional.
    "com.apple.security.hardened-process.enhanced-security-version",
    "com.apple.security.hardened-process.enhanced-security-version-string",
    # Opt-out entitlement for Guard Objects in Xcode 27.0 and later.
    "com.apple.security.hardened-process.no-guard-objects",
    # Additional runtime platform restrictions, typically enabled by Xcode when opting into the
    # "enhanced-security-version" entitlement and its capability; only the "-string" variant is
    # functional.
    "com.apple.security.hardened-process.platform-restrictions",
    "com.apple.security.hardened-process.platform-restrictions-string",
    # ARM MTE, requiring Xcode 26.4 or later and an M5 or A19 or later chip (Device or Simulator).
    "com.apple.security.hardened-process.checked-allocations",
    "com.apple.security.hardened-process.checked-allocations.enable-pure-data",
    "com.apple.security.hardened-process.checked-allocations.no-tagged-receive",
    "com.apple.security.hardened-process.checked-allocations.soft-mode",
    # Checked Pointer Arithmetic, requiring Xcode 27.0 or later, an `arm64e.x1` slice,
    # `com.apple.security.hardened-process.checked-allocations`, and a `FEAT_CPA2`-capable chip
    # (such as A20 Pro, S11, or M6 or later).
    "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow",
]

# A map of all of the secure features that requires crosstool support and the entitlements that they
# enable. If a secure feature does not enable any entitlements, it should be mapped to an empty
# object.
_ENTITLEMENTS_FROM_SECURE_FEATURES = {
    # A subset of "secure features" will not be mapped to any crosstool features, but they do still
    # provide required entitlements for Xcode 26 and later. These are prefixed with "apple." to
    # separate them from the crosstool namespace.
    "apple.additional_runtime_platform_restrictions": {
        # The value 2 declares that the entitlement "instructs the system to protect against
        # particular attacks that target the dynamic loader and Mach messaging." as of Xcode 26.0:
        # https://developer.apple.com/documentation/BundleResources/Entitlements/com.apple.security.hardened-process.platform-restrictions
        # This was replaced in Xcode 26.4 to allow for compatibility with Apple OSes prior to 26.0
        # with a string-based value of "2":
        # https://developer.apple.com/documentation/xcode-release-notes/xcode-26_4-release-notes#Signing-and-Capabilities
        # https://developer.apple.com/documentation/BundleResources/Entitlements/com.apple.security.hardened-process.platform-restrictions-string
        "com.apple.security.hardened-process.platform-restrictions-string": "2",
    },
    "apple.adopt_guard_objects": {},
    "apple.checked_allocations": {
        "com.apple.security.hardened-process.checked-allocations": True,
    },
    "apple.checked_allocations_enable_pure_data": {
        "com.apple.security.hardened-process.checked-allocations.enable-pure-data": True,
    },
    # Emits `com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow`
    # dynamically in `_entitlements_from_secure_features` only when building an `arm64e.x1` slice
    # on a CPA-supported OS, so Simulator and non-`arm64e.x1` builds omit it cleanly.
    "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow": {},
    "apple.checked_allocations_no_tagged_receive": {
        "com.apple.security.hardened-process.checked-allocations.no-tagged-receive": True,
    },
    "apple.checked_allocations_soft_mode": {
        "com.apple.security.hardened-process.checked-allocations.soft-mode": True,
    },
    "apple.read_only_platform_memory": {
        "com.apple.security.hardened-process.dyld-ro": True,
    },
    "c_bounds_safety": {},
    "c_typed_allocator_support": {
        "com.apple.security.hardened-process.hardened-heap": True,
    },
    "cpp_bounds_safe_buffers": {},
    "cpp_typed_allocator_support": {
        "com.apple.security.hardened-process.hardened-heap": True,
    },
    "libcxx_hardened_mode": {},
    "security_compiler_warnings": {},
    "trivial_auto_var_init": {},
    "typed_allocator_support": {
        "com.apple.security.hardened-process.hardened-heap": True,
    },
    "warn_unsafe_buffer_usage": {},
    _REQUIRED_XCODE_26_OPT_IN: {
        "com.apple.security.hardened-process": True,
        # Initially this was the integer 1 in Xcode 26.0:
        # https://developer.apple.com/documentation/BundleResources/Entitlements/com.apple.security.hardened-process.enhanced-security-version
        # This was revised in Xcode 26.4 to allow for compatibility with Apple OSes prior to 26.0
        # with a string-based value of "1":
        # https://developer.apple.com/documentation/xcode-release-notes/xcode-26_4-release-notes#Signing-and-Capabilities
        # https://developer.apple.com/documentation/BundleResources/Entitlements/com.apple.security.hardened-process.enhanced-security-version-string
        "com.apple.security.hardened-process.enhanced-security-version-string": "1",
    },
}

# All of the possible values for `secure_features` reserved for Apple Enhanced Security.
_SUPPORTED_SECURE_FEATURES = set(list(_ENTITLEMENTS_FROM_SECURE_FEATURES.keys()))

# Subset of `_SUPPORTED_SECURE_FEATURES` backed by Crosstool compiler/linker features (i.e. not
# entitlement-only `"apple.*"` features). Only these are emitted into
# `//command_line_option:features` by rule/split transitions so entitlement-only changes do not
# split Bazel configurations or invalidate transitive C++/ObjC/Swift action caches.
_CROSSTOOL_SECURE_FEATURES = set([
    feature_name
    for feature_name in list(_SUPPORTED_SECURE_FEATURES)
    if not feature_name.startswith("apple.")
])

# Features that don't require compile time or link time support, and therefore do not require a
# framework or SDK to be precompiled with those features enabled. That said, the vendor of the
# framework should still test their artifacts with these features enabled, and might need to make
# changes to support them, i.e. for apple.read_only_platform_memory and ARM MTE-adjacent features.
_SECURE_FEATURES_WITHOUT_CLANG_REQUIREMENTS = set([
    "apple.additional_runtime_platform_restrictions",
    _ADOPT_GUARD_OBJECTS,
    _CHECKED_ALLOCATIONS,
    _CHECKED_ALLOCATIONS_ENABLE_PURE_DATA,
    _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW,
    _CHECKED_ALLOCATIONS_NO_TAGGED_RECEIVE,
    _CHECKED_ALLOCATIONS_SOFT_MODE,
    "apple.read_only_platform_memory",
    "security_compiler_warnings",
    "warn_unsafe_buffer_usage",
    _REQUIRED_XCODE_26_OPT_IN,
])

# Features that do not require the Xcode 26 opt-in entitlement to be present in order to be enabled.
_SECURE_FEATURES_WITHOUT_XCODE_26_OPT_IN_REQUIREMENT = set([
    "trivial_auto_var_init",
    _REQUIRED_XCODE_26_OPT_IN,
])

# User-disabled versions of the above.
_POSSIBLE_DISABLED_SECURE_FEATURES = set([
    "-{}".format(x)
    for x in list(_ENTITLEMENTS_FROM_SECURE_FEATURES.keys())
])

_NONE_TYPE = type(None)

def _resolve_crosstool_features_from_secure_features(*, features, name, secure_features):
    """Resolves Crosstool-relevant `//command_line_option:features` for a target's `secure_features`.

    Args:
      features: The incoming `//command_line_option:features` list from the transition settings.
      name: The short name (`attr.name`) of the target being transitioned.
      secure_features: The target's `secure_features` attribute value, or `None` if the rule does
        not declare a `secure_features` attribute.

    Returns:
      A `(resolved_features, error)` tuple where `resolved_features` is the updated feature list
      (with entitlement-only `"apple.*"` secure features omitted) and `error` is `None` on success,
      or `(None, error_message)` if validation failed.
    """

    # If this rule does not allow for enhanced security features to be specified as an attribute,
    # which is interpreted as "secure_features" being exactly "None", return the features as-is,
    # allowing any secure features that might be in "features" to remain as-is.
    if type(secure_features) == _NONE_TYPE:
        return features, None

    requested_secure_features = set(secure_features)

    # Check that all of the requested secure features are supported.
    unsupported_secure_features = requested_secure_features - _SUPPORTED_SECURE_FEATURES
    if unsupported_secure_features:
        return None, """
Unsupported secure_features requested:
{unsupported_features}

Please remove these from this target's "secure_features" attribute.

The full list of supported secure_features is:
{all_supported_features}
        """.format(
            unsupported_features = str(list(unsupported_secure_features)),
            all_supported_features = str(list(_SUPPORTED_SECURE_FEATURES)),
        )

    # Start building the set of features to build with, starting from the set of features already
    # requested by the user.
    requested_features = set(features)

    # Check that no disabled secure features are present in the list of requested features before
    # filtering out entitlement-only "apple.*" secure features, since that would conflict with the
    # top level target's declaration of "secure_features". Disabled "-apple.*" entries that do not
    # conflict on this target are left intact in `requested_features` so they still propagate to
    # embedded targets (such as extensions) that may request them.
    for disabled_secure_feature in _POSSIBLE_DISABLED_SECURE_FEATURES:
        if (disabled_secure_feature in requested_features and
            disabled_secure_feature.removeprefix("-") in requested_secure_features):
            return None, """
Attempted to disable the secure feature `{disabled_secure_feature}` but it is explicitly enabled \
in the target's "secure_features" attribute at `{name}`.

Either remove the secure feature from the "secure_features" attribute to disable it, or remove the \
`--features=-{disabled_secure_feature}` from the command line to keep it enabled.
""".format(
                disabled_secure_feature = disabled_secure_feature.removeprefix("-"),
                name = name,
            )

    # Remove all supported secure features from "features" (including any inherited from a parent
    # target or stray command line `--features=apple.*`) before re-adding only the Crosstool
    # secure features explicitly requested on this target. Entitlement-only "apple.*" features are
    # consumed directly from `attr.secure_features` during rule analysis and never read by
    # Crosstool, so omitting them from `//command_line_option:features` avoids unnecessary
    # configuration splits and action cache invalidation.
    requested_features -= _SUPPORTED_SECURE_FEATURES
    requested_features |= requested_secure_features & _CROSSTOOL_SECURE_FEATURES

    # If we don't need to make any changes, return the features as-is.
    if requested_features == set(features):
        return features, None

    # Return the full, sorted list of requested crosstool-relevant features.
    return sorted(list(requested_features)), None

def _crosstool_features_from_secure_features(*, features, name, secure_features):
    resolved_features, error = _resolve_crosstool_features_from_secure_features(
        features = features,
        name = name,
        secure_features = secure_features,
    )
    if error:
        fail(error)
    return resolved_features

def _entitlements_from_secure_features(
        *,
        cc_toolchain_forwarder,
        rule_label,
        secure_features,
        xcode_version_config):
    if not secure_features:
        return {}

    requested_secure_features = set(secure_features)

    # Build a set of all of the entitlements that are required by the requested secure features.
    required_entitlements = dict()
    for feature_name in secure_features:
        required_entitlements |= _ENTITLEMENTS_FROM_SECURE_FEATURES[feature_name]

    _validate_required_xcode_26_opt_in(
        requested_features = requested_secure_features,
        rule_label = rule_label,
    )

    _validate_checked_allocations_dependencies(
        requested_features = requested_secure_features,
        rule_label = rule_label,
    )

    xcode_error = _validate_checked_allocations_xcode_version(
        rule_label = rule_label,
        secure_features = requested_secure_features,
        xcode_version_config = xcode_version_config,
    )
    if xcode_error:
        fail(xcode_error)

    arm64e_x1_xcode_error = _validate_arm64e_x1_xcode_version(
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        rule_label = rule_label,
        xcode_version_config = xcode_version_config,
    )
    if arm64e_x1_xcode_error:
        fail(arm64e_x1_xcode_error)

    has_mandatory_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN in requested_secure_features
    xcode_version = xcode_version_config.xcode_version()
    if has_mandatory_xcode_26_opt_in and (
        xcode_version != None and xcode_version >= apple_common.dotted_version("27.0")
    ):
        required_entitlements["com.apple.security.hardened-process.enhanced-security-version-string"] = "2"
        required_entitlements["com.apple.security.hardened-process.no-guard-objects"] = True

    if _ADOPT_GUARD_OBJECTS in requested_secure_features:
        required_entitlements.pop("com.apple.security.hardened-process.no-guard-objects", None)

    if (
        has_mandatory_xcode_26_opt_in and
        _CHECKED_ALLOCATIONS in requested_secure_features and
        _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW in requested_secure_features and
        _has_checked_pointer_arithmetic_slice(cc_toolchain_forwarder)
    ):
        required_entitlements[_CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY] = True

    return required_entitlements

def _validate_required_xcode_26_opt_in(*, requested_features, rule_label):
    has_mandatory_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN in requested_features
    requires_xcode_26_opt_in = bool(
        requested_features - _SECURE_FEATURES_WITHOUT_XCODE_26_OPT_IN_REQUIREMENT,
    )
    if requires_xcode_26_opt_in and not has_mandatory_xcode_26_opt_in:
        fail("""
Apple enhanced security features were requested, but the build is missing the required feature \
"{required_xcode_26_opt_in}" that is needed to enable required entitlements in Xcode 26.0 or later.

Please add it to the "secure_features" rule attribute at `{rule_label}`.
        """.format(
            required_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN,
            rule_label = str(rule_label),
        ))

def _normalized_label_str(rule_label):
    label_name = rule_label.name.removesuffix(".__internal__.__test_bundle")
    return "//{}:{}".format(rule_label.package, label_name)

def _is_allowed_arm64e_without_enhanced_security(rule_label):
    return _normalized_label_str(rule_label) in _ALLOWED_USERS_OF_ARM64E_WITHOUT_ENHANCED_SECURITY

def _checked_allocations_capability_name(checked_allocations_features):
    if checked_allocations_features == [_CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW]:
        return "Checked Pointer Arithmetic"
    if _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW in checked_allocations_features:
        return "Hardware Memory Tagging (ARM MTE) / Checked Pointer Arithmetic"
    return "Hardware Memory Tagging (ARM MTE)"

def _validate_checked_allocations_dependencies(*, requested_features, rule_label):
    missing_parent_subfeatures = sorted(list(
        requested_features & _CHECKED_ALLOCATIONS_SUBFEATURES,
    ))
    if missing_parent_subfeatures and _CHECKED_ALLOCATIONS not in requested_features:
        fail(
            """
Requested {capability_name} sub-feature(s) {subfeatures} at `{rule_label}`, but the parent \
"{checked_allocations}" feature is missing from `secure_features`.

Please add "{checked_allocations}" (along with "{required_xcode_26_opt_in}") to `secure_features` \
at `{rule_label}`, or remove {subfeatures}.
""".format(
                capability_name = _checked_allocations_capability_name(missing_parent_subfeatures),
                checked_allocations = _CHECKED_ALLOCATIONS,
                required_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN,
                rule_label = str(rule_label),
                subfeatures = str(missing_parent_subfeatures),
            ),
        )

def _validate_checked_allocations_xcode_version(
        *,
        rule_label,
        secure_features,
        xcode_version_config):
    """Validates the minimum Xcode version for checked allocations (26.4+) and CPA (27.0+).

    Args:
      rule_label: The label of the target being analyzed.
      secure_features: A list or set of requested `secure_features`.
      xcode_version_config: The `XcodeVersionInfo` provider from the current context.

    Returns:
      An error message string if `apple.checked_allocations*` was requested on an unsupported
      Xcode version, or `None` if valid.
    """
    requested = secure_features if type(secure_features) == "set" else set(secure_features)
    checked_allocations_features = sorted(list(
        requested & _ALL_CHECKED_ALLOCATIONS_SECURE_FEATURES,
    ))
    if not checked_allocations_features:
        return None
    xcode_version = xcode_version_config.xcode_version()
    if _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW in requested:
        if not xcode_version or xcode_version < _MIN_ARM64E_X1_XCODE_VERSION:
            return """
Checked Pointer Arithmetic secure_feature "{cpa_feature}" requested at `{rule_label}` requires \
Xcode 27.0 or later (found Xcode {xcode_version}).
""".format(
                cpa_feature = _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW,
                rule_label = str(rule_label),
                xcode_version = str(xcode_version),
            )
    if not xcode_version or xcode_version < _MIN_CHECKED_ALLOCATIONS_XCODE_VERSION:
        return """
ARM MTE secure_features {checked_allocations_features} requested at `{rule_label}` require \
Xcode 26.4 or later (found Xcode {xcode_version}).
""".format(
            checked_allocations_features = str(checked_allocations_features),
            rule_label = str(rule_label),
            xcode_version = str(xcode_version),
        )
    return None

def _validate_arm64e_x1_xcode_version(
        *,
        cc_toolchain_forwarder = None,
        rule_label,
        target_archs = None,
        xcode_version_config):
    """Validates that the configured Xcode version is 27.0 or later for `arm64e.x1` slices.

    Args:
      cc_toolchain_forwarder: Optional dictionary of split toolchain targets providing
        `ApplePlatformInfo`.
      rule_label: The label of the target being analyzed.
      target_archs: Optional list of architecture strings to inspect when `cc_toolchain_forwarder`
        is not available (for example, `apple_universal_binary`).
      xcode_version_config: The `XcodeVersionInfo` provider from the current context.

    Returns:
      An error message string if an `arm64e.x1` slice was requested on an unsupported Xcode
      version, or `None` if valid.
    """
    has_arm64e_x1 = False
    if cc_toolchain_forwarder != None:
        has_arm64e_x1 = _has_arm64e_x1_slice(cc_toolchain_forwarder)
    if not has_arm64e_x1 and target_archs:
        has_arm64e_x1 = _ARM64E_X1_ARCH in target_archs
    if not has_arm64e_x1:
        return None
    xcode_version = xcode_version_config.xcode_version()
    if not xcode_version or xcode_version < _MIN_ARM64E_X1_XCODE_VERSION:
        return """
Building `{rule_label}` for the `arm64e.x1` architecture requires Xcode 27.0 or later (found \
Xcode {xcode_version}).
""".format(
            rule_label = str(rule_label),
            xcode_version = str(xcode_version),
        )
    return None

def _has_arm64e_x1_slice(cc_toolchain_forwarder):
    for cc_toolchain in cc_toolchain_forwarder.values():
        if cc_toolchain[ApplePlatformInfo].target_arch == _ARM64E_X1_ARCH:
            return True
    return False

def _has_checked_pointer_arithmetic_slice(cc_toolchain_forwarder):
    for cc_toolchain in cc_toolchain_forwarder.values():
        apple_platform_info = cc_toolchain[ApplePlatformInfo]
        if (
            apple_platform_info.target_arch == _ARM64E_X1_ARCH and
            apple_platform_info.target_os in _CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES
        ):
            return True
    return False

def _is_arm64e_arch(target_arch):
    return target_arch == "arm64e" or target_arch.startswith("arm64e.")

def _validate_expected_secure_features(
        *,
        cc_configured_features,
        expected_secure_features,
        rule_label):
    declared_expected_secure_features = set(expected_secure_features)
    unsupported_expected_secure_features = (
        declared_expected_secure_features - _SUPPORTED_SECURE_FEATURES
    )
    if unsupported_expected_secure_features:
        fail("""
Unsupported expected_secure_features declared at `{rule_label}`:
{unsupported_features}

Please remove these from this target's "expected_secure_features" attribute.

The full list of supported expected_secure_features is:
{all_supported_features}
""".format(
            all_supported_features = str(sorted(list(
                _SUPPORTED_SECURE_FEATURES - _ALL_CHECKED_ALLOCATIONS_SECURE_FEATURES,
            ))),
            rule_label = str(rule_label),
            unsupported_features = str(sorted(list(unsupported_expected_secure_features))),
        ))

    checked_allocations_features = sorted(list(
        declared_expected_secure_features & _ALL_CHECKED_ALLOCATIONS_SECURE_FEATURES,
    ))
    if checked_allocations_features:
        fail(
            """
{capability_name} secure_features {checked_allocations_features} are process-level entitlements \
and cannot be set in `expected_secure_features` on precompiled import `{rule_label}`.

Remove them from `expected_secure_features` and set them on the consuming application or \
extension target instead.
""".format(
                capability_name = _checked_allocations_capability_name(checked_allocations_features),
                checked_allocations_features = str(checked_allocations_features),
                rule_label = str(rule_label),
            ),
        )

    requested_secure_features = cc_configured_features.enabled_features & _SUPPORTED_SECURE_FEATURES
    if not requested_secure_features:
        return

    # Check for any requesteed secure features that require precompiled artifacts to be provided by
    # the vendor of the framework or SDK, and fail if they've not been called out by the
    # `expected_secure_features` list.
    missing_expected_secure_features = (
        requested_secure_features - declared_expected_secure_features
    ) - _SECURE_FEATURES_WITHOUT_CLANG_REQUIREMENTS

    if missing_expected_secure_features:
        fail(
            """
The precompiled artifact at `{rule_label}` was expected to be compatible with the following secure \
features requested from the build, but they were not indicated as supported by the target's \
`expected_secure_features` attribute:
- {missing_secure_features}

Please contact the owner of this target to supply a precompiled artifact (likely a framework or \
XCFramework) that is built with the required Enhanced Security features enabled, and update the \
"expected_secure_features" attribute to match.
""".format(
                rule_label = str(rule_label),
                missing_secure_features = "\n- ".join(list(missing_expected_secure_features)),
            ),
        )

def _validate_secure_features_support(
        *,
        cc_configured_features,
        cc_toolchain_forwarder,
        require_enhanced_security_for_arm64e = True,
        rule_label,
        secure_features,
        supports_entitlements = False,
        xcode_version_config):
    requested_secure_features = set(secure_features) if secure_features else set()
    unsupported_secure_features = requested_secure_features - _SUPPORTED_SECURE_FEATURES
    if unsupported_secure_features:
        fail("""
Unsupported secure_features requested at `{rule_label}`:
{unsupported_features}

Please remove these from this target's "secure_features" attribute.

The full list of supported secure_features is:
{all_supported_features}
        """.format(
            all_supported_features = str(list(_SUPPORTED_SECURE_FEATURES)),
            rule_label = str(rule_label),
            unsupported_features = str(list(unsupported_secure_features)),
        ))

    checked_allocations_features = sorted(list(
        requested_secure_features & _ALL_CHECKED_ALLOCATIONS_SECURE_FEATURES,
    ))
    if checked_allocations_features and not supports_entitlements:
        fail(
            """
{capability_name} secure_features {checked_allocations_features} are process-level entitlements \
and cannot be set on non-entitled target `{rule_label}`.

Set them on the consuming application or extension target instead.
""".format(
                capability_name = _checked_allocations_capability_name(checked_allocations_features),
                checked_allocations_features = str(checked_allocations_features),
                rule_label = str(rule_label),
            ),
        )

    has_enhanced_security_opt_in = _REQUIRED_XCODE_26_OPT_IN in requested_secure_features

    # Collect OS and architecture facts across all split toolchains in a single pre-pass so each
    # ordered validation below does not repeatedly iterate `cc_toolchain_forwarder.values()`.
    first_unsupported_mte_os = None
    first_unsupported_cpa_os = None
    arm64e_x1_os = None
    first_disallowed_arm64e_slice = None
    for cc_toolchain in cc_toolchain_forwarder.values():
        apple_platform_info = cc_toolchain[ApplePlatformInfo]
        target_os = apple_platform_info.target_os
        target_arch = apple_platform_info.target_arch
        if (
            first_unsupported_mte_os == None and
            target_os not in _CHECKED_ALLOCATIONS_SUPPORTED_OSES
        ):
            first_unsupported_mte_os = target_os
        if (
            first_unsupported_cpa_os == None and
            target_os not in _CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES
        ):
            first_unsupported_cpa_os = target_os
        if arm64e_x1_os == None and target_arch == _ARM64E_X1_ARCH:
            arm64e_x1_os = target_os
        if (
            first_disallowed_arm64e_slice == None and
            require_enhanced_security_for_arm64e and
            _is_arm64e_arch(target_arch) and
            not has_enhanced_security_opt_in and
            not (
                target_arch == "arm64e" and
                _is_allowed_arm64e_without_enhanced_security(rule_label)
            )
        ):
            first_disallowed_arm64e_slice = apple_platform_info

    if checked_allocations_features:
        has_cpa = _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW in checked_allocations_features
        has_non_cpa_mte = len(checked_allocations_features) > (1 if has_cpa else 0)
        if first_unsupported_mte_os != None:
            if has_cpa and not has_non_cpa_mte:
                fail(
                    """
Target `{rule_label}` requested "{cpa_feature}" for `{target_os}`, but Checked Pointer Arithmetic \
is only supported on {cpa_supported_oses}.
""".format(
                        cpa_feature = _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW,
                        cpa_supported_oses = str(sorted(list(_CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES))),
                        rule_label = str(rule_label),
                        target_os = first_unsupported_mte_os,
                    ),
                )
            if has_cpa:
                fail(
                    """
Target `{rule_label}` requested {checked_allocations_features} for `{target_os}`, but Hardware \
Memory Tagging (ARM MTE) is only supported on {supported_oses} and Checked Pointer Arithmetic is \
only supported on {cpa_supported_oses}.
""".format(
                        checked_allocations_features = str(checked_allocations_features),
                        cpa_supported_oses = str(sorted(list(_CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES))),
                        rule_label = str(rule_label),
                        supported_oses = str(sorted(list(_CHECKED_ALLOCATIONS_SUPPORTED_OSES))),
                        target_os = first_unsupported_mte_os,
                    ),
                )
            fail(
                """
Target `{rule_label}` requested {checked_allocations_features} for `{target_os}`, but Hardware \
Memory Tagging (ARM MTE) is only supported on {supported_oses}.
""".format(
                    checked_allocations_features = str(checked_allocations_features),
                    rule_label = str(rule_label),
                    supported_oses = str(sorted(list(_CHECKED_ALLOCATIONS_SUPPORTED_OSES))),
                    target_os = first_unsupported_mte_os,
                ),
            )

        if has_cpa and first_unsupported_cpa_os != None:
            fail(
                """
Target `{rule_label}` requested "{cpa_feature}" for `{target_os}`, but Checked Pointer Arithmetic \
is only supported on {supported_oses}.
""".format(
                    cpa_feature = _CHECKED_ALLOCATIONS_ENFORCE_CPA_OVERFLOW,
                    rule_label = str(rule_label),
                    supported_oses = str(sorted(list(_CHECKED_POINTER_ARITHMETIC_SUPPORTED_OSES))),
                    target_os = first_unsupported_cpa_os,
                ),
            )

        _validate_checked_allocations_dependencies(
            requested_features = requested_secure_features,
            rule_label = rule_label,
        )

        _validate_required_xcode_26_opt_in(
            requested_features = requested_secure_features,
            rule_label = rule_label,
        )

        xcode_error = _validate_checked_allocations_xcode_version(
            rule_label = rule_label,
            secure_features = requested_secure_features,
            xcode_version_config = xcode_version_config,
        )
        if xcode_error:
            fail(xcode_error)

    has_arm64e_x1 = arm64e_x1_os != None
    if has_arm64e_x1:
        arm64e_x1_xcode_error = _validate_arm64e_x1_xcode_version(
            rule_label = rule_label,
            target_archs = [_ARM64E_X1_ARCH],
            xcode_version_config = xcode_version_config,
        )
        if arm64e_x1_xcode_error:
            fail(arm64e_x1_xcode_error)

        # Validate `arm64e.x1` slices before plain `arm64e` slices so multi-slice builds (such as
        # `arm64,arm64e,arm64e.x1`) immediately report Enhanced Security opt-in (with no legacy
        # `arm64e_without_enhanced_security` exemption) and recommend the full 3-slice CPU list.
        if (supports_entitlements or require_enhanced_security_for_arm64e) and not has_enhanced_security_opt_in:
            cpus_flag = _OS_TO_CPUS_FLAG.get(arm64e_x1_os, "--ios_multi_cpus")
            fail(
                """
Building `{rule_label}` for the `arm64e.x1` architecture requires opting into Apple Enhanced \
Security by adding "{required_xcode_26_opt_in}" to the target's `secure_features` attribute.

Please add `secure_features = ["{required_xcode_26_opt_in}"]` (along with any other desired \
Enhanced Security features) to `{rule_label}`, or remove `arm64e.x1` from the requested target \
CPUs. Note that for App Store distribution, `arm64e.x1` should be built alongside `arm64` and \
`arm64e` (for example, `{cpus_flag}=arm64,arm64e,arm64e.x1`).
                """.format(
                    cpus_flag = cpus_flag,
                    required_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN,
                    rule_label = str(rule_label),
                ),
            )

    if first_disallowed_arm64e_slice != None:
        target_arch = first_disallowed_arm64e_slice.target_arch
        cpus_flag = _OS_TO_CPUS_FLAG.get(
            first_disallowed_arm64e_slice.target_os,
            "--ios_multi_cpus",
        )
        fail(
            """
Building `{rule_label}` for the `{target_arch}` architecture requires opting into Apple Enhanced \
Security by adding "{required_xcode_26_opt_in}" to the target's `secure_features` attribute.

Please add `secure_features = ["{required_xcode_26_opt_in}"]` (along with any other desired \
Enhanced Security features) to `{rule_label}`, or remove `{target_arch}` from the requested target \
CPUs. Note that for App Store distribution, `{target_arch}` must be built alongside `arm64` (for \
example, `{cpus_flag}=arm64,{target_arch}`).
                """.format(
                cpus_flag = cpus_flag,
                required_xcode_26_opt_in = _REQUIRED_XCODE_26_OPT_IN,
                rule_label = str(rule_label),
                target_arch = target_arch,
            ),
        )

    # If the feature is an Apple crosstool feature (i.e. NOT prefixed with "apple."), check that
    # the feature is explicitly enabled in the current configuration.
    crosstool_secure_features = [
        feature_name
        for feature_name in list(requested_secure_features)
        if not feature_name.startswith("apple.")
    ]
    if not crosstool_secure_features:
        return

    for cc_toolchain in cc_toolchain_forwarder.values():
        cc_toolchain_info = cc_toolchain[cc_common.CcToolchainInfo]

        # Calculate the effective set of Crosstool features for this toolchain, as we do want to
        # double check that the secure features are supported and enabled.
        feature_configuration = cc_configured_features.configure_features(
            cc_toolchain = cc_toolchain_info,
            language = "objc",
        )

        for feature_name in crosstool_secure_features:
            if not (
                cc_common.is_enabled(
                    feature_configuration = feature_configuration,
                    feature_name = feature_name,
                )
            ):
                fail(
                    """
Attempted to enable the secure feature `{feature_name}` for the target at `{rule_label}` with the \
target triple '{target_triple}', but it appears to be disabled.

Check that the selected toolchain supports `{feature_name}` and that your invocation is not \
attempting to explicitly disable the feature via minus prefixed feature names, such as \
`--features=-{feature_name}`, and that the rule is not attempting to disable the feature via the \
`features` attribute by assigning a `-{feature_name}` value.
                    """.format(
                        target_triple = cc_toolchain_info.target_gnu_system_name,
                        feature_name = feature_name,
                        rule_label = str(rule_label),
                    ),
                )

secure_features_support = struct(
    ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS = _ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS,
    CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS = _CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS,
    CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY = _CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY,
    crosstool_features_from_secure_features = _crosstool_features_from_secure_features,
    entitlements_from_secure_features = _entitlements_from_secure_features,
    resolve_crosstool_features_from_secure_features = _resolve_crosstool_features_from_secure_features,
    validate_arm64e_x1_xcode_version = _validate_arm64e_x1_xcode_version,
    validate_checked_allocations_xcode_version = _validate_checked_allocations_xcode_version,
    validate_expected_secure_features = _validate_expected_secure_features,
    validate_secure_features_support = _validate_secure_features_support,
)
