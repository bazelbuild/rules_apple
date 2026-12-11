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

"""Actions related to codesigning."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:shell.bzl",
    "shell",
)
load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
)
load(
    "@build_bazel_rules_apple//apple/internal:features_support.bzl",
    "features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:intermediates.bzl",
    "intermediates",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_support.bzl",
    "rule_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)
load(
    "@build_bazel_rules_apple//apple/internal:symlink_support.bzl",
    "symlink_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:defines.bzl",
    "defines",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

# The adhoc signature used as an identity, partially documented at https://developer.apple.com/documentation/security/seccodesignatureflags/1397793-adhoc
_ADHOC_PSEUDO_IDENTITY = "-"
_MACOS_CODESIGN_PATH = "/usr/bin/codesign"

def _double_quote(raw_string):
    """Add double quotes around the string and preserve existing quote characters.

    Args:
      raw_string: A string that might have shell-syntaxed environment variables.

    Returns:
      The string with double quotes.
    """
    return "\"" + raw_string.replace("\"", "\\\"") + "\""

def _no_op(x):
    """Helper that does not nothing be return the result."""
    return x

def _preferred_codesigning_identity(
        *,
        build_settings,
        requires_adhoc_signing):
    """Returns the preferred codesigning identity from platform prerequisites.

    Args:
      build_settings: The build settings from apple_xplat_toolchain_info or platform_prerequisites.
      requires_adhoc_signing: Whether this signing operation requires adhoc signing with the adhoc
          pseudo identity. i.e. if this is a simulator build.
    """
    if requires_adhoc_signing:
        return _ADHOC_PSEUDO_IDENTITY
    if build_settings:
        return build_settings.signing_certificate_name
    return None

def _resolve_signing_identity(
        *,
        build_settings,
        force_adhoc_signing = False,
        platform_prerequisites,
        provisioning_profile):
    """Resolves how codesigningtool should select the signing identity.

    This is the single source of truth for identity selection, shared by the code signing command
    lines and by the decision of whether signing can execute on xplat with ad-hoc signing.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      force_adhoc_signing: If `True`, always use the ad-hoc pseudo-identity (`"-"`) regardless of
          `signing_certificate_name` or `provisioning_profile`.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: The provisioning profile file. May be `None`.

    Returns:
      A `struct` with the following fields:
        identity: The identity to pass via `--identity`, or `None` if codesigningtool should
            select the identity from the provisioning profile.
        use_mobileprovision: Whether `--mobileprovision` should be passed to codesigningtool.
    """
    identity = _preferred_codesigning_identity(
        build_settings = build_settings,
        requires_adhoc_signing = force_adhoc_signing or not platform_prerequisites.platform.is_device,
    )
    if identity:
        return struct(identity = identity, use_mobileprovision = False)
    if provisioning_profile:
        return struct(identity = None, use_mobileprovision = True)
    return struct(identity = _ADHOC_PSEUDO_IDENTITY, use_mobileprovision = False)

def _should_sign_on_mac(
        *,
        apple_xplat_toolchain_info,
        is_adhoc):
    """Returns True if code signing must execute on macOS rather than on xplat."""
    if apple_xplat_toolchain_info.build_settings.force_codesigningtool_on_mac:
        return True

    return not is_adhoc

def _resolve_codesigning_config(
        *,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        force_adhoc_signing = False,
        force_sign_on_mac = False,
        platform_prerequisites,
        provisioning_profile):
    """Resolves the execution mode, tool targets, and codesign binary path for signing."""
    signing_identity = _resolve_signing_identity(
        build_settings = apple_xplat_toolchain_info.build_settings,
        force_adhoc_signing = force_adhoc_signing,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
    )
    is_adhoc = signing_identity.identity == _ADHOC_PSEUDO_IDENTITY
    use_adhoc_sign = (
        is_adhoc and
        not apple_xplat_toolchain_info.build_settings.force_codesigningtool_on_mac
    )
    sign_on_mac = force_sign_on_mac or _should_sign_on_mac(
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        is_adhoc = is_adhoc,
    )
    if sign_on_mac:
        if use_adhoc_sign:
            return struct(
                codesign_path = apple_mac_toolchain_info.adhoc_sign.executable.path,
                codesigningtool = apple_mac_toolchain_info.codesigningtool,
                sign_on_mac = True,
                tools = [
                    apple_mac_toolchain_info.codesigningtool,
                    apple_mac_toolchain_info.adhoc_sign,
                ],
                use_adhoc_sign = True,
                use_mobileprovision = signing_identity.use_mobileprovision,
            )
        return struct(
            codesign_path = _MACOS_CODESIGN_PATH,
            codesigningtool = apple_mac_toolchain_info.codesigningtool,
            sign_on_mac = True,
            tools = [apple_mac_toolchain_info.codesigningtool],
            use_adhoc_sign = False,
            use_mobileprovision = signing_identity.use_mobileprovision,
        )
    return struct(
        codesign_path = apple_xplat_toolchain_info.adhoc_sign.executable.path,
        codesigningtool = apple_xplat_toolchain_info.codesigningtool,
        sign_on_mac = False,
        tools = [
            apple_xplat_toolchain_info.codesigningtool,
            apple_xplat_toolchain_info.adhoc_sign,
        ],
        use_adhoc_sign = True,
        use_mobileprovision = signing_identity.use_mobileprovision,
    )

def _codesign_args_for_path(
        *,
        build_settings,
        codesign_path,
        entitlements_file,
        force_adhoc_signing = False,
        path_to_sign,
        platform_prerequisites,
        provisioning_profile,
        shell_quote = True):
    """Returns a command line for the codesigning tool wrapper script.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      codesign_path: Path to the underlying `codesign` or `adhoc_sign` binary.
      entitlements_file: The entitlements file to pass to codesign. May be `None`
          for non-app binaries (e.g. test bundles).
      force_adhoc_signing: If `True`, always use the ad-hoc pseudo-identity (`"-"`).
      path_to_sign: A struct indicating the path that should be signed and its
          optionality (see `_path_to_sign`).
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: The provisioning profile file. May be `None`.
      shell_quote: Sanitizes the arguments to be evaluated in a shell.

    Returns:
      The codesign command invocation for the given directory as a list.
    """
    if not path_to_sign.is_directory and path_to_sign.signed_frameworks:
        fail("Internal Error: Received a list of signed frameworks as exceptions " +
             "for code signing, but path to sign is not a directory.")

    for x in path_to_sign.signed_frameworks:
        if not x.startswith(path_to_sign.path):
            fail("Internal Error: Signed framework does not have the current path " +
                 "to sign (%s) as its prefix (%s)." % (path_to_sign.path, x))

    cmd_codesigning = [
        "--codesign",
        codesign_path,
    ]

    # Add quotes for sanitizing inputs when they're invoked directly from a shell script, for
    # instance when using this string to assemble the output of codesigning_command.
    maybe_quote = shell.quote if shell_quote else _no_op
    maybe_double_quote = _double_quote if shell_quote else _no_op

    # First, try to use the identity passed on the command line, if any. If it's a simulator build,
    # use an ad hoc identity. Otherwise, select the identity from the provisioning profile, falling
    # back to an ad hoc identity if there is no provisioning profile.
    signing_identity = _resolve_signing_identity(
        build_settings = build_settings,
        force_adhoc_signing = force_adhoc_signing,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
    )
    if signing_identity.use_mobileprovision:
        cmd_codesigning.extend([
            "--mobileprovision",
            maybe_quote(provisioning_profile.path),
        ])

    if signing_identity.identity:
        cmd_codesigning.extend([
            "--identity",
            maybe_quote(signing_identity.identity),
        ])

    if platform_prerequisites.platform.is_device:
        if path_to_sign.use_entitlements and entitlements_file:
            cmd_codesigning.extend([
                "--entitlements",
                maybe_quote(entitlements_file.path),
            ])
        cmd_codesigning.append("--force")
    else:
        cmd_codesigning.extend([
            "--force",
            "--disable_timestamp",
        ])

    if path_to_sign.is_directory:
        cmd_codesigning.append("--directory_to_sign")
    else:
        cmd_codesigning.append("--target_to_sign")

    # Because the path does include environment variables which need to be expanded, path has to be
    # quoted using double quotes, this means that path can't be quoted using shell.quote.
    cmd_codesigning.append(maybe_double_quote(path_to_sign.path))

    if path_to_sign.signed_frameworks:
        for signed_framework in path_to_sign.signed_frameworks:
            # Signed frameworks must also be double quoted, as they too have an environment
            # variable to be expanded.
            cmd_codesigning.extend([
                "--signed_path",
                maybe_double_quote(signed_framework),
            ])

    return cmd_codesigning

def _path_to_sign(*, path, is_directory = False, signed_frameworks = [], use_entitlements = True):
    """Returns a "path to sign" value to be passed to `_signing_command_lines`.

    Args:
      path: The path to sign, relative to wherever the code signing command lines
          are being executed.
      is_directory: If `True`, the path is a directory and not a bundle, indicating
          that the contents of each item in the directory should be code signed
          except for the invisible files prefixed with a period.
      signed_frameworks: If provided, a list of frameworks that have already been signed.
      use_entitlements: If provided, indicates if the entitlements on the bundling
          target should be used for signing this path (useful to disabled the use
          when signing frameworks within an iOS app).

    Returns:
      A `struct` that can be passed to `_signing_command_lines`.
    """
    return struct(
        path = path,
        is_directory = is_directory,
        signed_frameworks = signed_frameworks,
        use_entitlements = use_entitlements,
    )

def _validate_provisioning_profile(
        *,
        rule_descriptor,
        platform_prerequisites,
        provisioning_profile):
    # Verify that a provisioning profile was provided for device builds on
    # platforms that require it.
    if (platform_prerequisites.platform.is_device and
        rule_descriptor.cannot_adhoc_sign_on_device and
        not provisioning_profile):
        fail("The provisioning_profile attribute must be set for device " +
             "builds on this platform (%s)." %
             platform_prerequisites.platform_type)

def _signing_command_lines(
        *,
        build_settings,
        codesigning_config,
        entitlements_file,
        force_adhoc_signing = False,
        paths_to_sign,
        platform_prerequisites,
        provisioning_profile):
    """Returns a multi-line string with codesign invocations for the bundle.

    For any signing identity other than ad hoc, the identity is verified as being
    valid in the keychain and an error will be emitted if the identity cannot be
    used for signing for any reason.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      codesigning_config: Struct returned by `_resolve_codesigning_config`.
      entitlements_file: The entitlements file to pass to codesign.
      force_adhoc_signing: If `True`, always use the ad-hoc pseudo-identity (`"-"`).
      paths_to_sign: A list of values returned from `path_to_sign` that indicate
          paths that should be code-signed.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: The provisioning profile file. May be `None`.

    Returns:
      A multi-line string with codesign invocations for the bundle.
    """
    commands = []

    # Use of the entitlements file is not recommended for the signing of frameworks. As long as
    # this remains the case, we do have to split the "paths to sign" between multiple invocations
    # of codesign.
    for path_to_sign in paths_to_sign:
        codesign_command = [codesigning_config.codesigningtool.executable.path]
        codesign_command.extend(_codesign_args_for_path(
            build_settings = build_settings,
            codesign_path = codesigning_config.codesign_path,
            entitlements_file = entitlements_file,
            force_adhoc_signing = force_adhoc_signing,
            path_to_sign = path_to_sign,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
        ))
        commands.append(" ".join(codesign_command))
    return "\n".join(commands)

def _should_sign_simulator_bundles(
        *,
        build_settings,
        config_vars,
        rule_descriptor):
    """Check if a main bundle should be codesigned.

    The Frameworks/* bundles should *always* be signed, this is just for
    the other bundles.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      config_vars: The config_vars from `ctx.var`.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.

    Returns:
      True/False for if the bundle should be signed.
    """
    if not rule_descriptor.skip_simulator_signing_allowed:
        return True

    if build_settings.codesign_simulator_bundles == "true":
        return True
    elif build_settings.codesign_simulator_bundles == "false":
        return False

    # Default is to sign.
    return defines.bool_value(
        config_vars = config_vars,
        define_name = "apple.codesign_simulator_bundles",
        default = True,
    )

def _should_sign_bundles(*, cc_configured_features, provisioning_profile, rule_descriptor):
    should_sign_bundles = True

    codesigning_exceptions = rule_descriptor.codesigning_exceptions
    if "disable_legacy_signing" in cc_configured_features.enabled_features:
        should_sign_bundles = False
    elif (codesigning_exceptions ==
          rule_support.codesigning_exceptions.sign_with_provisioning_profile):
        # If the rule doesn't have a provisioning profile, do not sign the binary or its
        # frameworks.
        if not provisioning_profile:
            should_sign_bundles = False
    elif codesigning_exceptions == rule_support.codesigning_exceptions.skip_signing:
        should_sign_bundles = False
    elif codesigning_exceptions != rule_support.codesigning_exceptions.none:
        fail("Internal Error: Encountered unsupported state for codesigning_exceptions.")

    return should_sign_bundles

def _will_sign_bundle_path(*, build_settings, platform_prerequisites, rule_descriptor):
    """Returns whether the bundle path itself is eligible for signing on the target platform."""
    return (
        platform_prerequisites.platform.is_device or
        _should_sign_simulator_bundles(
            build_settings = build_settings,
            config_vars = platform_prerequisites.config_vars,
            rule_descriptor = rule_descriptor,
        )
    )

def _will_sign_top_level_bundle(
        *,
        build_settings,
        cc_configured_features,
        platform_prerequisites,
        provisioning_profile,
        rule_descriptor):
    """Returns whether build-time signing will sign the top-level bundle."""
    return (
        _should_sign_bundles(
            cc_configured_features = cc_configured_features,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
        ) and
        _will_sign_bundle_path(
            build_settings = build_settings,
            platform_prerequisites = platform_prerequisites,
            rule_descriptor = rule_descriptor,
        )
    )

def _codesigning_args(
        *,
        build_settings,
        cc_configured_features,
        codesign_path,
        entitlements,
        full_archive_path,
        is_framework = False,
        platform_prerequisites,
        provisioning_profile,
        rule_descriptor):
    """Returns a set of codesigning arguments to be passed to the codesigning tool.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
        to capture the rule ctx for a deferred `cc_common.configure_features(...)` call.
      codesign_path: Path to the underlying `codesign` or `adhoc_sign` binary.
      entitlements: The entitlements file to sign with. Can be None.
      full_archive_path: The full path to the codesigning target.
      is_framework: If the target is a framework. False by default.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: File for the provisioning profile.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.

    Returns:
      A list containing the arguments to pass to the codesigning tool.
    """
    should_sign_bundles = _should_sign_bundles(
        cc_configured_features = cc_configured_features,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    )
    if not should_sign_bundles:
        return []

    if not is_framework and not _will_sign_bundle_path(
        build_settings = build_settings,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
    ):
        return []

    _validate_provisioning_profile(
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    )

    return _codesign_args_for_path(
        build_settings = build_settings,
        codesign_path = codesign_path,
        entitlements_file = entitlements,
        path_to_sign = _path_to_sign(path = full_archive_path),
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        shell_quote = False,
    )

def _codesigning_command(
        *,
        build_settings,
        bundle_path = "",
        cc_configured_features,
        codesigning_config,
        entitlements,
        frameworks_path,
        label_name,
        platform_prerequisites,
        provisioning_profile,
        rule_descriptor,
        signed_frameworks):
    """Returns a codesigning command that includes framework embedded bundles.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      bundle_path: The location of the bundle, relative to the archive.
      cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
          to capture the rule ctx for a deferred `cc_common.configure_features(...)` call.
      codesigning_config: Struct returned by `_resolve_codesigning_config`.
      entitlements: The entitlements file to sign with. Can be None.
      frameworks_path: The location of the Frameworks directory, relative to the archive.
      label_name: Name of the target being built.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: File for the provisioning profile.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      signed_frameworks: A depset containing each framework that has already been signed.

    Returns:
        A string containing the codesigning commands.
    """
    commands = []

    # Generate macOS framework symlinks if needed, supporting legacy code signing.
    if (platform_prerequisites.platform_type == "macos" and
        rule_descriptor.product_type == apple_product_type.framework):
        features_support.validate_framework_legacy_signing(
            cc_configured_features = cc_configured_features,
            label_name = label_name,
            target_os = platform_prerequisites.platform_type,
            tree_artifact_enabled = build_settings.use_tree_artifacts_outputs,
        )

        # features_support.validate_framework_legacy_signing will fail if tree artifacts are
        # enabled and disable_legacy_signing is not included in the enabled features.
        #
        # We still check for it again so that we don't create extra macOS code signing actions for
        # unsigned frameworks in an archive. These would be better handled via xplat actions.
        #
        # TODO(b/520059769): Create a dedicated bundling API for symlink generation and management
        # to avoid the need to tie this functionality into the macOS codesigning commands.
        if "disable_legacy_signing" not in cc_configured_features.enabled_features:
            target_dir = "$WORK_DIR"
            if bundle_path:
                target_dir = paths.join("$WORK_DIR", bundle_path)

            # Following the exact parameters required by
            # https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle#Support-a-single-framework-version-on-macOS
            commands.extend(
                symlink_support.macos_framework_symlink_commands(
                    target_dir,
                    is_macos = codesigning_config.sign_on_mac,
                ),
            )

    should_sign_bundles = _should_sign_bundles(
        cc_configured_features = cc_configured_features,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    )
    if should_sign_bundles:
        _validate_provisioning_profile(
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
        )
        paths_to_sign = []

        # The command returned by this function is executed as part of a bundling shell script.
        # Each directory to be signed must be prefixed by $WORK_DIR, which is the variable in that
        # script that contains the path to the directory where the bundle is being built.
        if frameworks_path:
            framework_root = paths.join("$WORK_DIR", frameworks_path) + "/"
            full_signed_frameworks = []

            for signed_framework in signed_frameworks.to_list():
                full_signed_frameworks.append(paths.join(framework_root, signed_framework))

            paths_to_sign.append(
                _path_to_sign(
                    path = framework_root,
                    is_directory = True,
                    signed_frameworks = full_signed_frameworks,
                    use_entitlements = False,
                ),
            )
        if _will_sign_bundle_path(
            build_settings = build_settings,
            platform_prerequisites = platform_prerequisites,
            rule_descriptor = rule_descriptor,
        ):
            path_to_sign = paths.join("$WORK_DIR", bundle_path)
            paths_to_sign.append(
                _path_to_sign(path = path_to_sign),
            )

        signing_commands = _signing_command_lines(
            build_settings = build_settings,
            codesigning_config = codesigning_config,
            entitlements_file = entitlements,
            paths_to_sign = paths_to_sign,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
        )
        if signing_commands:
            commands.append(signing_commands)

    return "\n".join(commands)

def _generate_dossier_file(
        *,
        actions,
        apple_platform_info,
        apple_xplat_toolchain_info,
        codesign_identity,
        dossier_codesigningtool,
        embedded_dossiers,
        entitlements,
        rule_label,
        mac_exec_group,
        provisioning_profile,
        target_signs_with_entitlements,
        xcode_config,
        xplat_exec_group):
    """Generates an action for a codesigning dossier file based on parameters.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_platform_info: The `ApplePlatformInfo` provider from the current ctx.
      apple_xplat_toolchain_info: An `AppleXPlatToolsToolchainInfo` provider.
      codesign_identity: The identity for the dossier to sign with.
      dossier_codesigningtool: The files_to_run for the Mac code signing tool.
      embedded_dossiers: An optional List of structs indicating which dossiers to embed in the
          generated dossier. Each struct should have the following fields:
            * relative_bundle_path: The path to the artifact to sign relative to the bundle root.
            * dossier_file: The dossier zip file that provides context and inputs for signing.
      entitlements: Optional file representing the entitlements to sign with. May be `None`.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      provisioning_profile: The provisioning profile file. May be `None`.
      rule_label: The label of the rule being built.
      target_signs_with_entitlements: Whether the target platform needs signing with entitlements,
          which is true for non-simulator builds.
      xcode_config: The `XcodeVersionInfo` provider from the context.
      xplat_exec_group: The exec_group associated with apple_xplat_toolchain.

    Returns:
      The `File` representing the generated dossier zip file.
    """
    build_settings = apple_xplat_toolchain_info.build_settings
    label_name = rule_label.name
    dossier_file = actions.declare_file("%s_dossier.zip" % label_name)

    input_files = []

    mnemonic = "GenerateCodesigningDossier"
    progress_message = "Generating codesigning dossier for %s" % label_name

    args = actions.args()
    args.add("create")
    args.add("--output-path", dossier_file)

    # Try to use the identity passed through, if any. Use the ad-hoc pseudo-identity if no identity
    # or provisioning profile is passed through.
    if not codesign_identity and not provisioning_profile:
        codesign_identity = _ADHOC_PSEUDO_IDENTITY
    if codesign_identity:
        args.add("--code-signing-identity", codesign_identity)
    if entitlements and target_signs_with_entitlements:
        # Entitlements are embedded as segments of the linked simulator binary. They should not be
        # used for signing simulator binaries.
        input_files.append(entitlements)
        args.add("--entitlements-file-path", entitlements)
    if provisioning_profile and codesign_identity != _ADHOC_PSEUDO_IDENTITY:
        # If we're signing with the ad-hoc pseudo-identity, no identity may be retrieved from the
        # signed artifact and any code requirement placing restrictions on the signing identity will
        # fail.
        #
        # Therefore, restrictions placed from the provisioning profile will effectively break an
        # ad-hoc signed artifact, and will always result in failing code signing checks on the
        # bundle or binary.
        #
        # Only reference and embed the provisioning profile in standard code signing.
        input_files.append(provisioning_profile)
        args.add("--provisioning-profile-path", provisioning_profile)

    for embedded_dossier in embedded_dossiers:
        input_files.append(embedded_dossier.dossier_file)
        args.add("--relative-path-to-embed", embedded_dossier.relative_bundle_path)
        args.add("--dossier-file-to-embed", embedded_dossier.dossier_file)

    run_on_darwin = build_settings.force_dossier_codesigningtool_on_mac
    if run_on_darwin:
        apple_support.run(
            actions = actions,
            apple_platform_info = apple_platform_info,
            arguments = [args],
            env = shared_environment.archive_env(build_settings),
            exec_group = mac_exec_group,
            executable = dossier_codesigningtool,
            execution_requirements = {
                # Added so that the output of this action is not cached remotely, in case multiple
                # developers sign the same artifact with different identities.
                "no-cache": "1",
                # Unsure, but may be needed for keychain access, especially for files that live in
                # $HOME.
                "no-sandbox": "1",
            },
            inputs = input_files,
            mnemonic = mnemonic,
            outputs = [dossier_file],
            progress_message = progress_message,
            xcode_config = xcode_config,
        )
    else:
        actions.run(
            arguments = [args],
            env = shared_environment.default_env,
            exec_group = xplat_exec_group,
            executable = apple_xplat_toolchain_info.dossier_codesigningtool,
            inputs = input_files,
            mnemonic = mnemonic,
            outputs = [dossier_file],
            progress_message = progress_message,
        )

    return dossier_file

def _post_process_and_sign_archive_action(
        *,
        actions,
        apple_xplat_toolchain_info,
        archive_codesigning_path,
        cc_configured_features,
        codesigning_config,
        entitlements = None,
        frameworks_path,
        input_archive,
        ipa_post_processor,
        label_name,
        mac_exec_group,
        output_archive,
        output_archive_root_path,
        output_discriminator,
        platform_prerequisites,
        process_and_sign_template,
        provisioning_profile,
        rule_descriptor,
        signed_frameworks,
        signing_command_lines = None,
        xplat_exec_group):
    """Post-processes and signs an archived bundle.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_xplat_toolchain_info: An `AppleXPlatToolsToolchainInfo` provider.
      archive_codesigning_path: The codesigning path relative to the archive.
      cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
          to capture the rule ctx for a deferred `cc_common.configure_features(...)` call.
      codesigning_config: Struct returned by `_resolve_codesigning_config`.
      entitlements: Optional file representing the entitlements to sign with.
      frameworks_path: The Frameworks path relative to the archive.
      input_archive: The `File` representing the archive containing the bundle
          that has not yet been processed or signed.
      ipa_post_processor: A file that acts as a bundle post processing tool. May be `None`.
      label_name: Name of the target being built.
      mac_exec_group: The exec_group associated with apple_mac_toolchain.
      output_archive: The `File` representing the processed and signed archive.
      output_archive_root_path: The `string` path to where the processed, uncompressed archive
          should be located.
      output_discriminator: A string to differentiate between different target intermediate files
          or `None`.
      platform_prerequisites: Struct containing information on the platform being targeted.
      process_and_sign_template: A template for a shell script to process and sign as a file.
      provisioning_profile: The provisioning profile file. May be `None`.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      signed_frameworks: Depset containing each framework that has already been signed.
      signing_command_lines: Optional precomputed codesigning command lines string; if `None`,
          `_codesigning_command` will be evaluated.
      xplat_exec_group: The exec_group for action using xplat toolchain.
      """
    build_settings = apple_xplat_toolchain_info.build_settings
    input_files = [input_archive]
    processing_tools = []
    sign_on_mac = codesigning_config.sign_on_mac

    if signing_command_lines == None:
        signing_command_lines = _codesigning_command(
            build_settings = build_settings,
            bundle_path = archive_codesigning_path,
            cc_configured_features = cc_configured_features,
            codesigning_config = codesigning_config,
            entitlements = entitlements,
            frameworks_path = frameworks_path,
            label_name = label_name,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            signed_frameworks = signed_frameworks,
        )
    if signing_command_lines:
        processing_tools.extend(codesigning_config.tools)
        if entitlements:
            input_files.append(entitlements)
        if codesigning_config.use_mobileprovision:
            input_files.append(provisioning_profile)

    ipa_post_processor_path = ""
    if ipa_post_processor:
        processing_tools.append(ipa_post_processor)
        ipa_post_processor_path = ipa_post_processor.path

    # Compress the IPA when requested. By default, enable compression for optimized (release) builds
    # to reduce file size, and disable compression for debug builds to speed up the build.
    should_compress = _should_compress_archive(
        build_settings = build_settings,
        platform_prerequisites = platform_prerequisites,
    )

    # These mnemonics are kept the same for the three different actions that could be run to ensure
    # anything keying off these values (e.g. Bazel scheduler, metrics collection) continues to work.
    mnemonic = "ProcessAndSign"
    progress_message = "Processing and signing %s" % label_name

    # If there is no work to be done, skip the processing/signing action, just
    # copy the file over.
    has_work = any([signing_command_lines, ipa_post_processor_path, should_compress])
    if not has_work:
        copy_command = "cp -p '%s' '%s'" % (input_archive.path, output_archive.path)

        actions.run_shell(
            command = copy_command,
            exec_group = xplat_exec_group,
            inputs = [input_archive],
            mnemonic = mnemonic,
            outputs = [output_archive],
            progress_message = progress_message,
        )
        return

    process_and_sign_expanded_template = intermediates.file(
        actions = actions,
        target_name = label_name,
        output_discriminator = output_discriminator,
        file_name = "process-and-sign-%s.sh" % hash(output_archive.path),
    )
    actions.expand_template(
        template = process_and_sign_template,
        output = process_and_sign_expanded_template,
        is_executable = True,
        substitutions = {
            "%ipa_post_processor%": shell.quote(ipa_post_processor_path) or "",
            "%output_path%": shell.quote(output_archive.path),
            "%should_compress%": "1" if should_compress else "",
            "%should_verify%": "1",  # always verify the crc
            "%signing_command_lines%": signing_command_lines,
            "%unprocessed_archive_path%": shell.quote(input_archive.path),
            "%work_dir%": shell.quote(output_archive_root_path),
        },
    )

    # Build up some arguments for the script to allow logging to tell what work
    # is being done within the action's script.
    arguments = []
    if signing_command_lines:
        arguments.append("should_sign")
    if ipa_post_processor_path:
        arguments.append("should_process")
    if should_compress:
        arguments.append("should_compress")

    run_on_darwin = any([signing_command_lines and sign_on_mac, ipa_post_processor_path])
    if run_on_darwin:
        execution_requirements = {}
        if signing_command_lines and not codesigning_config.use_adhoc_sign:
            execution_requirements = {
                # Added so that the output of this action is not cached remotely, in case multiple
                # developers sign the same artifact with different identities.
                "no-cache": "1",
                # Unsure, but may be needed for keychain access, especially for files that live in
                # $HOME.
                "no-sandbox": "1",
            }
        apple_support.run(
            actions = actions,
            apple_platform_info = platform_prerequisites.apple_platform_info,
            arguments = arguments,
            env = shared_environment.default_env,
            executable = process_and_sign_expanded_template,
            execution_requirements = execution_requirements,
            exec_group = mac_exec_group,
            inputs = input_files,
            mnemonic = mnemonic,
            outputs = [output_archive],
            progress_message = progress_message,
            tools = processing_tools,
            xcode_config = platform_prerequisites.xcode_version_config,
        )
    else:
        actions.run(
            arguments = arguments,
            env = shared_environment.default_env,
            executable = process_and_sign_expanded_template,
            inputs = input_files,
            mnemonic = mnemonic,
            outputs = [output_archive],
            progress_message = progress_message,
            tools = processing_tools,
            exec_group = xplat_exec_group,
        )

def _sign_binary_action(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        entitlements,
        force_adhoc_signing = False,
        input_binary,
        mac_exec_group,
        output_binary,
        platform_prerequisites,
        provisioning_profile,
        rule_descriptor,
        xplat_exec_group):
    """Signs the input binary file, copying it into the given output binary file.

    Args:
      actions: The actions provider from `ctx.actions`.
      apple_mac_toolchain_info: An `AppleMacToolsToolchainInfo` provider.
      apple_xplat_toolchain_info: An `AppleXPlatToolsToolchainInfo` provider.
      entitlements: The `File` representing entitlements to use for signing. May be `None`.
      force_adhoc_signing: If `True`, sign with the ad-hoc pseudo-identity (`"-"`) rather than any
          globally configured `signing_certificate_name`.
      input_binary: The `File` representing the binary to be signed.
      mac_exec_group: The exec group associated with apple_mac_toolchain.
      output_binary: The `File` representing signed binary.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: The provisioning profile file. May be `None`.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.
      xplat_exec_group: The exec group associated with apple_xplat_toolchain.
    """
    _validate_provisioning_profile(
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    )

    build_settings = apple_xplat_toolchain_info.build_settings
    codesigning_config = _resolve_codesigning_config(
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        force_adhoc_signing = force_adhoc_signing,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
    )

    # It's not hermetic to sign the binary that was built by the apple_binary
    # target that this rule takes as an input, so we copy it and then execute the
    # code signing commands on that copy in the same action.
    path_to_sign = _path_to_sign(path = output_binary.path)
    signing_commands = _signing_command_lines(
        build_settings = build_settings,
        codesigning_config = codesigning_config,
        entitlements_file = entitlements,
        force_adhoc_signing = force_adhoc_signing,
        paths_to_sign = [path_to_sign],
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
    )

    direct_inputs = [input_binary]
    if entitlements:
        direct_inputs.append(entitlements)
    if codesigning_config.use_mobileprovision:
        direct_inputs.append(provisioning_profile)

    command = [
        "/bin/bash",
        "-c",
        "cp {input_binary} {output_binary}".format(
            input_binary = input_binary.path,
            output_binary = output_binary.path,
        ) + "\n" + signing_commands,
    ]
    mnemonic = "SignBinary"

    if codesigning_config.sign_on_mac:
        execution_requirements = {}
        if not codesigning_config.use_adhoc_sign:
            execution_requirements = {
                # Added so that the output of this action is not cached remotely, in case multiple
                # developers sign the same artifact with different identities.
                "no-cache": "1",
                # Unsure, but may be needed for keychain access, especially for files that live in
                # $HOME.
                "no-sandbox": "1",
            }
        apple_support.run_shell(
            actions = actions,
            apple_platform_info = platform_prerequisites.apple_platform_info,
            env = shared_environment.default_env,
            command = command,
            execution_requirements = execution_requirements,
            inputs = direct_inputs,
            mnemonic = mnemonic,
            outputs = [output_binary],
            tools = codesigning_config.tools,
            xcode_config = platform_prerequisites.xcode_version_config,
            exec_group = mac_exec_group,
        )
    else:
        actions.run_shell(
            command = command,
            env = shared_environment.default_env,
            exec_group = xplat_exec_group,
            inputs = direct_inputs,
            mnemonic = mnemonic,
            outputs = [output_binary],
            tools = codesigning_config.tools,
        )

def _should_compress_archive(*, build_settings, platform_prerequisites):
    """Returns True if the output archive should be DEFLATE-compressed."""
    config_vars = platform_prerequisites.config_vars
    if build_settings.compress_zip == "true":
        return True
    elif build_settings.compress_zip == "false":
        return False
    else:
        return defines.bool_value(
            config_vars = config_vars,
            define_name = "apple.compress_ipa",
            default = (config_vars["COMPILATION_MODE"] == "opt"),
        )

def _should_mark_framework_signed(
        *,
        build_settings,
        cc_configured_features,
        platform_prerequisites,
        provisioning_profile,
        rule_descriptor):
    """Returns whether a framework bundle should be recorded in `signed_frameworks`.

    Frameworks listed in `signed_frameworks` are passed as `--signed_path` exclusions when a
    consuming application or extension signs its `Frameworks/` directory so that pre-signed
    frameworks with their own provisioning profiles are not re-signed by the outer bundle.

    Even on platforms where unprovisioned frameworks are ad-hoc signed during bundling (such as
    `macos_framework`, which uses `codesigning_exceptions.none`), a framework must only be marked
    as pre-signed when it has an explicit `provisioning_profile` and its bundle signing action
    actually signs the framework bundle (i.e., legacy bundle signing is enabled and simulator
    bundle signing has not been disabled). Otherwise, an unprovisioned ad-hoc-signed framework
    would be skipped when a provisioned consuming application signs `Frameworks/`, or an unsigned
    framework (under `disable_legacy_signing` or `apple.codesign_simulator_bundles=false`) would
    be falsely excluded from outer signing.

    Args:
      build_settings: A `dict`-like struct describing build settings.
      cc_configured_features: A struct returned by `features_support.cc_configured_features(...)`
          to capture the rule ctx for a deferred `cc_common.configure_features(...)` call.
      platform_prerequisites: Struct containing information on the platform being targeted.
      provisioning_profile: File for the provisioning profile, or `None`.
      rule_descriptor: A rule descriptor for platform and product types from the rule context.

    Returns:
      `True` if the framework is signed with a provisioning profile during bundling and should be
      excluded from re-signing by consuming bundles; `False` otherwise.
    """
    if not provisioning_profile:
        return False

    return _will_sign_top_level_bundle(
        build_settings = build_settings,
        cc_configured_features = cc_configured_features,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    )

codesigning_support = struct(
    codesigning_args = _codesigning_args,
    codesigning_command = _codesigning_command,
    generate_dossier_file = _generate_dossier_file,
    post_process_and_sign_archive_action = _post_process_and_sign_archive_action,
    preferred_codesigning_identity = _preferred_codesigning_identity,
    resolve_codesigning_config = _resolve_codesigning_config,
    should_compress_archive = _should_compress_archive,
    should_mark_framework_signed = _should_mark_framework_signed,
    sign_binary_action = _sign_binary_action,
    will_sign_top_level_bundle = _will_sign_top_level_bundle,
)
