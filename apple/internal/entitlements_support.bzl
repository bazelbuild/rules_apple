# Copyright 2017 The Bazel Authors. All rights reserved.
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

"""Actions that manipulate entitlements and provisioning profiles."""

load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_rules_apple//apple:common.bzl",
    "entitlements_validation_mode",
)
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_support.bzl",
    "bundling_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:features_support.bzl",
    "features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "@build_bazel_rules_apple//apple/internal:secure_features_support.bzl",
    "secure_features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:defines.bzl",
    "defines",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

_ALLOWED_USERS_OF_UNVALIDATED_ENHANCED_SECURITY_ENTITLEMENTS = []
_ALLOWED_USERS_OF_UNVALIDATED_MACOS_APPLICATION_IDENTIFIER = []

_SECURE_FEATURES_KEYS = secure_features_support.ALL_SECURE_FEATURES_ENTITLEMENTS_KEYS

# Keys still tracked in `_SECURE_FEATURES_KEYS` for user-tampering checks, but temporarily excluded
# from provisioning profile matching while provisioning profiles are regenerated for Xcode 27+
# Enhanced Security entitlements.
_UNVALIDATED_SECURE_FEATURES_PROFILE_KEYS = set([
    "com.apple.security.hardened-process.no-guard-objects",
])

_SECURE_FEATURES_KEYS_TO_MATCH_PROFILE = [
    key
    for key in _SECURE_FEATURES_KEYS
    if key not in _UNVALIDATED_SECURE_FEATURES_PROFILE_KEYS
]

# Entitlement keys that have no legacy users and are always validated against the provisioning
# profile whenever emitted by `secure_features`, regardless of
# `validate_enhanced_security_entitlements` or the legacy exemption allowlist.
_ALWAYS_MATCHED_SECURE_FEATURES_PROFILE_KEYS = (
    secure_features_support.CHECKED_ALLOCATIONS_ENTITLEMENTS_KEYS + [
        secure_features_support.CHECKED_POINTER_ARITHMETIC_ENTITLEMENT_KEY,
    ]
)

def _tool_validation_mode(*, is_device, rules_mode):
    """Returns the tools validation_mode to use.

    Args:
      is_device: True if this is a device build, False otherwise.
      rules_mode: The validation_mode attribute of the rule.

    Returns:
      The value to use the for the validation_mode in the entitlement
      options of the tool.
    """
    value = {
        entitlements_validation_mode.error: "error",
        entitlements_validation_mode.warn: "warn",
        entitlements_validation_mode.loose: "error" if is_device else "warn",
        entitlements_validation_mode.skip: "skip",
    }[rules_mode]

    return value

def _new_entitlements_artifact(*, actions, extension, label_name):
    """Returns a new file artifact for entitlements.

    This function creates a new file in an "entitlements" directory in the
    target's location whose name is the target's name with the given extension.

    Args:
      actions: The actions provider from `ctx.actions`.
      extension: The file extension (including the leading dot).
      label_name: The name of the target.

    Returns:
      The requested file object.
    """
    return actions.declare_file(
        "entitlements/%s%s" % (label_name, extension),
    )

def _force_debug_entitlements(*, build_settings, platform_prerequisites):
    """Returns a value indicating whether the `get-task-allow` debug entitlements should be forced.

    Debug entitlements are not forced on macOS at this level, regardless of the
    `add_debugger_entitlement` build setting or `apple.add_debugger_entitlement` define.

    Debug entitlements are forced if the `add_debugger_entitlement` build setting or
    `apple.add_debugger_entitlement` define indicates that they should be included, and if neither
    is present, they are not.

    Note however that if `get-task-allow` is in the provisioning profile, `get-task-allow` will
    still be included in the evaluated entitlements file for code signing even if this function
    returns False, on account of plisttool's behavior.

    Therefore, the ONLY practical effect of this function is to allow for debugging simulator
    targets that don't have provisioning profiles assigned if `add_debugger_entitlement` or
    `apple.add_debugger_entitlement` is set to True.

    Args:
      build_settings: The `build_settings` struct from `apple_xplat_toolchain_info`.
      platform_prerequisites: Struct containing information on the platform being targeted.

    Returns:
      True if the `get-task-allow` debug entitlements should be forced, otherwise False.
    """
    if platform_prerequisites.platform_type == "macos":
        return False
    if build_settings.add_debugger_entitlement:
        return True
    add_debugger_entitlement = defines.bool_value(
        config_vars = platform_prerequisites.config_vars,
        default = None,
        define_name = "apple.add_debugger_entitlement",
    )
    if add_debugger_entitlement != None:
        return add_debugger_entitlement
    return False

def _include_app_clip_entitlements(*, product_type):
    """Returns a value indicating whether app clip entitlements should be used.

    Args:
      product_type: The product type identifier used to describe the current bundle type.

    Returns:
      True if the app clip entitlements should be included, otherwise False.
    """
    return product_type == apple_product_type.app_clip

def _should_validate_enhanced_security_entitlements(*, build_settings, rule_label):
    """Returns whether Enhanced Security entitlements should be validated against the profile.

    Args:
      build_settings: The `build_settings` struct from `apple_xplat_toolchain_info`.
      rule_label: The label of the target being analyzed.

    Returns:
      True if Enhanced Security entitlement keys should be included in
      `extra_keys_to_match_profile`.
    """
    if not build_settings.validate_enhanced_security_entitlements:
        return False
    label_name = rule_label.name.removesuffix(".__internal__.__test_bundle")
    label_str = "//{}:{}".format(rule_label.package, label_name)
    return label_str not in _ALLOWED_USERS_OF_UNVALIDATED_ENHANCED_SECURITY_ENTITLEMENTS

def _secure_features_keys_to_match_profile(
        *,
        build_settings,
        emitted_secure_features_keys = [],
        rule_label):
    """Returns the Enhanced Security entitlement keys to validate against the profile.

    Args:
      build_settings: The `build_settings` struct from `apple_xplat_toolchain_info`.
      emitted_secure_features_keys: Entitlement keys emitted from `secure_features` for this
        target. Any emitted keys in `_ALWAYS_MATCHED_SECURE_FEATURES_PROFILE_KEYS` are always
        included regardless of `validate_enhanced_security_entitlements`.
      rule_label: The label of the target being analyzed.

    Returns:
      A list of Enhanced Security entitlement keys to append to
      `extra_keys_to_match_profile`.
    """
    if _should_validate_enhanced_security_entitlements(
        build_settings = build_settings,
        rule_label = rule_label,
    ):
        return list(_SECURE_FEATURES_KEYS_TO_MATCH_PROFILE)
    if not emitted_secure_features_keys:
        return []
    emitted_keys = set(emitted_secure_features_keys)
    return [
        key
        for key in _ALWAYS_MATCHED_SECURE_FEATURES_PROFILE_KEYS
        if key in emitted_keys
    ]

def _should_validate_macos_application_identifier(
        *,
        platform_prerequisites,
        rule_label):
    """Returns whether `com.apple.application-identifier` should be injected and validated on macOS.

    Args:
      platform_prerequisites: Struct containing information on the platform being targeted.
      rule_label: The label of the target being analyzed.

    Returns:
      True if `com.apple.application-identifier` validation applies to this target, or False if it
      is non-macOS or allowlisted to skip validation.
    """
    if platform_prerequisites.platform_type != "macos":
        return False
    label_name = rule_label.name.removesuffix(".__internal__.__test_bundle")
    label_str = "//{}:{}".format(rule_label.package, label_name)
    return label_str not in _ALLOWED_USERS_OF_UNVALIDATED_MACOS_APPLICATION_IDENTIFIER

def _extract_signing_info(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        entitlements,
        mac_exec_group,
        platform_prerequisites,
        provisioning_profile,
        rule_label,
        xplat_exec_group):
    """Inspects the current context and extracts the signing information.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: `AppleMacToolsToolchainInfo` from the shared Apple toolchain.
      apple_xplat_toolchain_info: `AppleXPlatToolsToolchainInfo` from the shared Apple toolchain.
      entitlements: The entitlements file to sign with. Can be `None` if one was not provided.
      mac_exec_group: The exec group associated with apple_mac_toolchain.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: File for the provisioning profile.
      rule_label: The label of the target being analyzed.
      xplat_exec_group: The exec group associated with apple_xplat_toolchain.

    Returns:
      A `struct` with the following args:
        entitlements: The entitlements file to use, or `None` if there are none.
        have_extracted_entitlements: Whether the entitlements were extracted from the provisioning
          profile.
        profile_metadata: The `File` representing the profile_metadata file that was generated, or
          `None` if no provisioning profile was processed.
    """
    profile_metadata = None
    have_extracted_entitlements = False

    if provisioning_profile:
        profile_metadata = _new_entitlements_artifact(
            actions = actions,
            extension = ".profile_metadata",
            label_name = rule_label.name,
        )
        outputs = [profile_metadata]
        control = {
            "profile_metadata": profile_metadata.path,
            "provisioning_profile": provisioning_profile.path,
            "target": str(rule_label),
        }
        if not entitlements:
            # No entitlements, extract the default one from the profile.
            entitlements = _new_entitlements_artifact(
                actions = actions,
                extension = ".extracted_entitlements",
                label_name = rule_label.name,
            )
            control["entitlements"] = entitlements.path
            outputs.append(entitlements)
            have_extracted_entitlements = True

        control_file = _new_entitlements_artifact(
            actions = actions,
            extension = "provisioning_profile_tool-control",
            label_name = rule_label.name,
        )
        actions.write(
            output = control_file,
            content = json.encode(struct(**control)),
        )

        if apple_xplat_toolchain_info.build_settings.force_provisioning_profile_tool_on_mac:
            apple_support.run(
                actions = actions,
                apple_platform_info = platform_prerequisites.apple_platform_info,
                arguments = [control_file.path],
                env = shared_environment.default_env,
                executable = apple_mac_toolchain_info.provisioning_profile_tool,
                # Since the tools spawns openssl and/or security tool, it doesn't
                # support being sandboxed.
                execution_requirements = {"no-sandbox": "1"},
                exec_group = mac_exec_group,
                inputs = [control_file, provisioning_profile],
                mnemonic = "ExtractFromProvisioningProfile",
                outputs = outputs,
                xcode_config = platform_prerequisites.xcode_version_config,
            )
        else:
            actions.run(
                arguments = [control_file.path],
                env = shared_environment.default_env,
                exec_group = xplat_exec_group,
                executable = apple_xplat_toolchain_info.provisioning_profile_tool,
                inputs = [control_file, provisioning_profile],
                mnemonic = "ExtractFromProvisioningProfile",
                outputs = outputs,
            )

    return struct(
        entitlements = entitlements,
        have_extracted_entitlements = have_extracted_entitlements,
        profile_metadata = profile_metadata,
    )

def _process_entitlements(
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_id,
        cc_configured_features,
        cc_toolchains,
        entitlements_file,
        mac_exec_group,
        platform_prerequisites,
        product_type,
        provisioning_profile,
        rule_label,
        secure_features,
        validation_mode,
        xplat_exec_group):
    """Processes the entitlements for a binary or bundle.

    Entitlements are generated based on a plist-format entitlements file passed
    into the target's entitlements attribute, or extracted from the provisioning
    profile if that attribute is not present, along with any entitlements forced
    by `secure_features`, debugger settings, or the product type. The team
    prefix is extracted from the provisioning profile and the following
    substitutions are performed on the entitlements:

    - "PREFIX.*" -> "PREFIX.BUNDLE_ID" (where BUNDLE_ID is the target's bundle
      ID)
    - "$(AppIdentifierPrefix)" -> "PREFIX."
    - "$(CFBundleIdentifier)" -> "BUNDLE_ID"

    For a device build, the entitlements will be passed as part of the code
    signing process. For a simulator build, the entitlements will be written
    into a Mach-O section `__TEXT,__entitlements` during linking. Each of these
    are handled during those respective processes later in the build, not here.

    Args:
        actions: The object used to register actions.
        apple_mac_toolchain_info: `AppleMacToolsToolchainInfo` from the shared Apple
            toolchain.
        apple_xplat_toolchain_info: `AppleXplatToolchainInfo` from the shared Apple
            toolchain.
        bundle_id: The bundle identifier.
        cc_configured_features: The cc_configured_features struct for the current target.
        cc_toolchains: The cc_toolchain_forwarder target with its providers.
        entitlements_file: The `File` containing the unprocessed entitlements
            (or `None` if none were provided).
        mac_exec_group: The exec group associated with apple_mac_toolchain.
        platform_prerequisites: The platform prerequisites.
        product_type: The product type being built.
        provisioning_profile: The `File` representing the provisioning profile,
            from which entitlements will be extracted if `entitlements_file` is
            `None`. This argument may also be `None`.
        rule_label: The `Label` of the target being built.
        secure_features: A list of strings representing Apple Enhanced Security crosstool features
            that should be enabled for this target.
        validation_mode: A value from `entitlements_validation_mode` describing
            how the entitlements should be validated.
        xplat_exec_group: The exec group associated with apple_xplat_toolchain.

    Returns:
        A `File` containing the processed entitlements, or `None` if there are
        no entitlements being used in the build.
    """
    bundling_support.validate_bundle_id(bundle_id)

    # Support allowlist rescritions for all but the most strict entitlements validation modes.
    # The default for most rules in `loose`, so odds are no one would want to allowlist that, but
    # support it anyway for completeness.
    if validation_mode != entitlements_validation_mode.error:
        # Entitlements validation doesn't rule level `features` to the mode, be that infrastructure
        # is reused to to allowlist some of the modes. Intentionally avoiding cc_configured_features
        # because the actual list of computed features does not matter at all here.
        validation_as_feature = "entitlements_validation:{mode}".format(mode = validation_mode)
        features_support.validate_feature_usage(
            label = rule_label,
            toolchain = apple_mac_toolchain_info,
            requested_features = [validation_as_feature],
            unsupported_features = [],
        )

    signing_info = _extract_signing_info(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        entitlements = entitlements_file,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_label = rule_label,
        xplat_exec_group = xplat_exec_group,
    )
    plists = []
    forced_plists = []
    entitlements_from_secure_features = []
    if signing_info.entitlements:
        plists.append(signing_info.entitlements)
    if _force_debug_entitlements(
        build_settings = apple_xplat_toolchain_info.build_settings,
        platform_prerequisites = platform_prerequisites,
    ):
        get_task_allow = {"get-task-allow": True}
        forced_plists.append(struct(**get_task_allow))
    if _include_app_clip_entitlements(product_type = product_type):
        app_clip = {"com.apple.developer.on-demand-install-capable": True}
        forced_plists.append(struct(**app_clip))

    # Check that the requested secure features are supported and enabled for each toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchains,
        rule_label = rule_label,
        secure_features = secure_features,
        supports_entitlements = True,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )
    if secure_features:
        # Retrieve the entitlements required by the requested secure features, if there are any.
        secure_features_entitlements = (
            secure_features_support.entitlements_from_secure_features(
                cc_toolchain_forwarder = cc_toolchains,
                rule_label = rule_label,
                secure_features = secure_features,
                xcode_version_config = platform_prerequisites.xcode_version_config,
            )
        )
        if secure_features_entitlements:
            forced_plists.append(struct(**secure_features_entitlements))
            entitlements_from_secure_features = secure_features_entitlements.keys()

    inputs = list(plists)

    # Return early if there are no entitlements to use.
    if not inputs and not forced_plists:
        return None

    final_entitlements = actions.declare_file(
        "%s_entitlements.entitlements" % rule_label.name,
    )

    extra_keys_to_match_profile = [
        # Keys for values that are not lists, which must be in the profile if they are defined
        # in the entitlements.
        "aps-environment",
        "com.apple.developer.declared-age-range",
        "com.apple.developer.networking.wifi-info",
        "com.apple.developer.passkit.pass-presentation-suppression",
        "com.apple.developer.payment-pass-provisioning",
        "com.apple.developer.siri",
        "com.apple.developer.storekit.request-data",
        "com.apple.developer.usernotifications.time-sensitive",
        # Keys which have a list of potential values in the profile, but only one in
        # the entitlements that must be in the profile's list of values
        "com.apple.developer.devicecheck.appattest-environment",
        "com.apple.developer.nfc.readersession.formats",
    ]
    if platform_prerequisites.platform_type != "macos":
        extra_keys_to_match_profile.append("com.apple.security.application-groups")
    extra_keys_to_match_profile.extend(
        _secure_features_keys_to_match_profile(
            build_settings = apple_xplat_toolchain_info.build_settings,
            emitted_secure_features_keys = entitlements_from_secure_features,
            rule_label = rule_label,
        ),
    )

    entitlements_options = {
        "all_secure_features_keys": _SECURE_FEATURES_KEYS,
        "bundle_id": bundle_id,
        "extra_keys_to_match_profile": extra_keys_to_match_profile,
    }
    if (
        platform_prerequisites.platform_type == "macos" and
        not _should_validate_macos_application_identifier(
            platform_prerequisites = platform_prerequisites,
            rule_label = rule_label,
        )
    ):
        entitlements_options["validate_macos_application_identifier"] = False
    if signing_info.profile_metadata:
        inputs.append(signing_info.profile_metadata)
        entitlements_options["profile_metadata_file"] = signing_info.profile_metadata.path
        entitlements_options["validation_mode"] = _tool_validation_mode(
            is_device = platform_prerequisites.platform.is_device,
            rules_mode = validation_mode,
        )

    if signing_info.have_extracted_entitlements:
        # Don't validate the entitlements keys for secure features if they're just the ones from the
        # provisioning profile, otherwise we will flag features that have not been opted in. e.g.
        # the "enhanced-security-version-string" will be a wildcard, which will not enable anything.
        entitlements_options["allowed_secure_features_keys"] = _SECURE_FEATURES_KEYS
    else:
        entitlements_options["allowed_secure_features_keys"] = entitlements_from_secure_features

    control = struct(
        plists = [f.path for f in plists],
        forced_plists = forced_plists,
        entitlements_options = struct(**entitlements_options),
        output = final_entitlements.path,
        target = str(rule_label),
        variable_substitutions = struct(CFBundleIdentifier = bundle_id),
    )
    resource_actions.plisttool_action(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        control = control,
        inputs = inputs,
        mac_exec_group = mac_exec_group,
        mnemonic = "ProcessEntitlementsFiles",
        outputs = [final_entitlements],
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
    )

    return final_entitlements

def _generate_der_entitlements(
        *,
        actions,
        apple_platform_info,
        apple_xplat_toolchain_info,
        entitlements,
        label_name,
        xcode_version_config,
        xplat_exec_group):
    """Creates a DER formatted entitlements file given an existing entitlements plist.

    This converts an entitlements plist into a DER encoded representation identical to that of a
    provisioning profile's "Entitlements" section under the "DER-Encoded-Profile" plist property.

    See Apple's TN3125 for more details on this representation of DER.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_platform_info: The `ApplePlatformInfo` provider from the current ctx.
      apple_xplat_toolchain_info: The `AppleXPlatToolsToolchainInfo` provider from the current ctx.
      entitlements: The entitlements file to sign with.
      label_name: The name of the target being built.
      xcode_version_config: The `XcodeVersionInfo` provider from the current context.
      xplat_exec_group: The exec group associated with the xplat toolchain.

    Returns:
      A `File` referencing the generated DER formatted entitlements.
    """

    der_entitlements = actions.declare_file(
        "entitlements/%s.der" % label_name,
    )
    if apple_xplat_toolchain_info.build_settings.force_derq_on_mac:
        apple_support.run(
            actions = actions,
            apple_platform_info = apple_platform_info,
            arguments = [
                "query",
                "-f",
                "xml",
                "-i",
                entitlements.path,
                "-o",
                der_entitlements.path,
                "--raw",
            ],
            env = shared_environment.default_env,
            executable = "/usr/bin/derq",
            inputs = [entitlements],
            mnemonic = "ProcessDEREntitlements",
            outputs = [der_entitlements],
            xcode_config = xcode_version_config,
        )
    else:
        actions.run(
            arguments = [
                "query",
                "-f",
                "xml",
                "-i",
                entitlements.path,
                "-o",
                der_entitlements.path,
                "--raw",
            ],
            env = shared_environment.default_env,
            exec_group = xplat_exec_group,
            executable = apple_xplat_toolchain_info.derq,
            inputs = [entitlements],
            mnemonic = "ProcessDEREntitlements",
            outputs = [der_entitlements],
        )
    return der_entitlements

entitlements_support = struct(
    generate_der_entitlements = _generate_der_entitlements,
    process_entitlements = _process_entitlements,
    secure_features_keys_to_match_profile = _secure_features_keys_to_match_profile,
    should_validate_enhanced_security_entitlements = _should_validate_enhanced_security_entitlements,
    should_validate_macos_application_identifier = _should_validate_macos_application_identifier,
)
