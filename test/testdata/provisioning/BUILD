load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load(
    "//test/testdata/provisioning:unencoded_provisioning_profile.bzl",
    "unencoded_provisioning_profile",
)

package(
    default_visibility = [
        "//test:__subpackages__",
    ],
)

licenses(["notice"])

bzl_library(
    name = "unencoded_provisioning_profile",
    srcs = ["unencoded_provisioning_profile.bzl"],
    visibility = ["//visibility:private"],
)

_ENHANCED_SECURITY_ENTITLEMENTS_BOOLEANS = {
    "com.apple.security.hardened-process": "true",
    "com.apple.security.hardened-process.checked-allocations": "true",
    "com.apple.security.hardened-process.checked-allocations.enable-pure-data": "true",
    "com.apple.security.hardened-process.checked-allocations.enforce-checked-pointer-arithmetic-overflow": "true",
    "com.apple.security.hardened-process.checked-allocations.no-tagged-receive": "true",
    "com.apple.security.hardened-process.checked-allocations.soft-mode": "true",
    "com.apple.security.hardened-process.dyld-ro": "true",
    "com.apple.security.hardened-process.hardened-heap": "true",
    "com.apple.security.hardened-process.no-guard-objects": "true",
}

_ENHANCED_SECURITY_ENTITLEMENTS_STRINGS = {
    "com.apple.security.hardened-process.enhanced-security-version": "*",
    "com.apple.security.hardened-process.enhanced-security-version-string": "*",
    "com.apple.security.hardened-process.platform-restrictions": "*",
    "com.apple.security.hardened-process.platform-restrictions-string": "*",
}

alias(
    name = "integration_testing_ios.mobileprovision",
    actual = "integration_testing_unencoded_ios.mobileprovision",
)

unencoded_provisioning_profile(
    name = "integration_testing_unencoded_ios_enhanced_security.mobileprovision",
    entitlements_booleans = _ENHANCED_SECURITY_ENTITLEMENTS_BOOLEANS,
    entitlements_strings = _ENHANCED_SECURITY_ENTITLEMENTS_STRINGS,
    platform_type = "ios",
    profile_name = "Integration Testing iOS Enhanced Security",
)

alias(
    name = "integration_testing_ios_enhanced_security.mobileprovision",
    actual = "integration_testing_unencoded_ios_enhanced_security.mobileprovision",
)

unencoded_provisioning_profile(
    name = "integration_testing_unencoded_ios_no_get_task_allow.mobileprovision",
    entitlements_string_lists = {
        "keychain-access-groups": ["FOOBARBAZ1.*"],
    },
    get_task_allow = "None",
)

alias(
    name = "integration_testing_ios_no_get_task_allow.mobileprovision",
    actual = "integration_testing_unencoded_ios_no_get_task_allow.mobileprovision",
)

unencoded_provisioning_profile(
    name = "integration_testing_unencoded_ios_keychain_access_groups.mobileprovision",
    entitlements_string_lists = {
        "keychain-access-groups": ["FOOBARBAZ1.*"],
    },
)

alias(
    name = "integration_testing_ios_keychain_access_groups.mobileprovision",
    actual = "integration_testing_unencoded_ios_keychain_access_groups.mobileprovision",
)

unencoded_provisioning_profile(
    name = "integration_testing_unencoded_ios_pass_type_identifiers.mobileprovision",
    entitlements_string_lists = {
        "com.apple.developer.pass-type-identifiers": ["FOOBARBAZ1.*"],
    },
)

alias(
    name = "integration_testing_ios_pass_type_identifiers.mobileprovision",
    actual = "integration_testing_unencoded_ios_pass_type_identifiers.mobileprovision",
)

alias(
    name = "integration_testing_macos.provisionprofile",
    actual = "integration_testing_unencoded_macos.provisionprofile",
)

unencoded_provisioning_profile(
    name = "integration_testing_unencoded_macos_enhanced_security.provisionprofile",
    entitlements_booleans = _ENHANCED_SECURITY_ENTITLEMENTS_BOOLEANS,
    entitlements_strings = _ENHANCED_SECURITY_ENTITLEMENTS_STRINGS,
    platform_type = "macos",
    profile_name = "Integration Testing macOS Enhanced Security",
)

alias(
    name = "integration_testing_macos_enhanced_security.provisionprofile",
    actual = "integration_testing_unencoded_macos_enhanced_security.provisionprofile",
)

alias(
    name = "integration_testing_tvos.mobileprovision",
    actual = "integration_testing_unencoded_tvos.mobileprovision",
)

alias(
    name = "integration_testing_visionos.mobileprovision",
    actual = "integration_testing_unencoded_visionos.mobileprovision",
)

exports_files(
    [
        "integration_testing_unencoded_ios.mobileprovision",
        "integration_testing_unencoded_macos.provisionprofile",
        "integration_testing_unencoded_tvos.mobileprovision",
        "integration_testing_unencoded_visionos.mobileprovision",
    ],
    visibility = [
        "//test:__subpackages__",
    ],
)
