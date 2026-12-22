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

"""Implementation of iOS rules."""

load("@bazel_skylib//lib:collections.bzl", "collections")
load(
    "@build_bazel_apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@build_bazel_apple_support//lib:providers.bzl",
    "ApplePlatformInfo",
)
load("@build_bazel_apple_support//xcode:providers.bzl", "XcodeVersionInfo")
load(
    "@build_bazel_rules_apple//apple/internal:apple_bundler.bzl",
    "apple_bundler",
)
load(
    "@build_bazel_rules_apple//apple/internal:apple_product_type.bzl",
    "apple_product_type",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_support.bzl",
    "bundle_id_suffix_default",
    "bundling_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:bundling_tasks.bzl",
    "bundling_tasks",
)
load(
    "@build_bazel_rules_apple//apple/internal:cc_info_support.bzl",
    "cc_info_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:codesigning_support.bzl",
    "codesigning_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:entitlements_support.bzl",
    "entitlements_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:features_support.bzl",
    "features_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:infoplist_support.bzl",
    "infoplist_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:linking_support.bzl",
    "linking_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:location_enum.bzl",
    "location_enum",
)
load(
    "@build_bazel_rules_apple//apple/internal:outputs.bzl",
    "outputs",
)
load(
    "@build_bazel_rules_apple//apple/internal:platform_support.bzl",
    "platform_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleBundleInfo",
    "AppleDsymBundleInfo",
    "AppleFrameworkImportInfo",
    "AppleLinkmapInfo",
    "AppleResourceInfo",
    "AppleResourceLocalesInfo",
    "AppleRunfilesInfo",
    "AppleSwiftDylibsInfo",
    "AppleUnloadedFrameworkInfo",
    "IosAppClipBundleInfo",
    "IosExtensionBundleInfo",
    "IosFrameworkBundleInfo",
    "WatchosApplicationBundleInfo",
    "merge_apple_framework_import_info",
    "new_appleexecutablebinaryinfo",
    "new_appleframeworkbundleinfo",
    "new_appleresourceinfo",
    "new_appleunloadedframeworkinfo",
    "new_iosappclipbundleinfo",
    "new_iosapplicationbundleinfo",
    "new_iosextensionbundleinfo",
    "new_iosframeworkbundleinfo",
    "new_iosimessageextensionbundleinfo",
    "new_iosstaticframeworkbundleinfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:required_minimum_os.bzl",
    "required_minimum_os",
)
load(
    "@build_bazel_rules_apple//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "@build_bazel_rules_apple//apple/internal:resources.bzl",
    "resources",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_attrs.bzl",
    "rule_attrs",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_factory.bzl",
    "rule_factory",
)
load(
    "@build_bazel_rules_apple//apple/internal:rule_support.bzl",
    "rule_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:run_support.bzl",
    "run_support",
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
    "@build_bazel_rules_apple//apple/internal:swift_support.bzl",
    "swift_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:transition_support.bzl",
    "transition_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:framework_provider_aspect.bzl",
    "framework_provider_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:swift_const_values_aspect.bzl",
    "swift_const_values_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/aspects:swift_generated_header_aspect.bzl",
    "swift_generated_header_aspect",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:app_extension_point_info.bzl",
    "AppExtensionPointInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:app_intents_info.bzl",
    "AppIntentsBundleInfo",
    "AppIntentsInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:apple_resource_validation_info.bzl",
    "AppleResourceValidationInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embeddable_info.bzl",
    "AppleEmbeddableInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embedded_codesigning_dossier_info.bzl",
    "AppleEmbeddedCodesigningDossierInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embedded_framework_bundle_info.bzl",
    "AppleEmbeddedFrameworkBundleInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:extension_foundation_info.bzl",
    "ExtensionFoundationInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:swift_generated_header_info.bzl",
    "SwiftGeneratedHeaderInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:targets.bzl",
    "targets",
)
load("@build_bazel_rules_swift//swift:providers.bzl", "SwiftInfo")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _validate_no_requires_manual_loading_frameworks(*, frameworks, rule_label):
    """Rejects `ios_framework(requires_manual_loading = True)` targets passed to `frameworks`.

    `framework_provider_aspect` rejects any target carrying `AppleUnloadedFrameworkInfo` on rules
    that attach it to `frameworks` (`ios_application` and `ios_app_clip`); this check covers rules
    that do not attach the aspect to `frameworks`.
    """
    for framework in frameworks:
        if AppleUnloadedFrameworkInfo in framework:
            fail("""
Error: Target {label} embeds framework {framework_label} in `frameworks`, but {framework_label} sets \
`requires_manual_loading = True`.

Frameworks with `requires_manual_loading = True` skip standalone bundling and may only be passed \
to `ios_application.unloaded_frameworks`.
""".format(
                framework_label = str(framework.label),
                label = str(rule_label),
            ))

def _ios_application_impl(ctx):
    """Implementation of ios_application."""

    _validate_no_requires_manual_loading_frameworks(
        frameworks = ctx.attr.frameworks,
        rule_label = ctx.label,
    )

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.application,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo]
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()

    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    bundle_id = bundling_support.bundle_full_id(
        bundle_id = ctx.attr.bundle_id,
        bundle_id_suffix = ctx.attr.bundle_id_suffix,
        bundle_name = bundle_name,
        suffix_default = ctx.attr._bundle_id_suffix_default,
        shared_capabilities = ctx.attr.shared_capabilities,
    )
    bundle_verification_targets = [
        struct(apple_bundle_info = ext[AppleBundleInfo])
        for ext in ctx.attr.extensions
    ]
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    embeddable_targets = (
        ctx.attr.frameworks +
        ctx.attr.extensions +
        ctx.attr.app_clips
    )
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = xcode_version_config,
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    resource_deps = ctx.attr.deps + ctx.attr.resources
    top_level_infoplists = resources.collect(
        attr = ctx.attr,
        res_attrs = ["infoplists"],
        rule_label = label,
    )

    top_level_resources = resources.collect(
        attr = ctx.attr,
        res_attrs = [
            "app_icons",
            "launch_storyboard",
            "strings",
            "resources",
        ],
        rule_label = ctx.label,
    )

    entitlements = entitlements_support.process_entitlements(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_id = bundle_id,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements_file = ctx.file.entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        product_type = rule_descriptor.product_type,
        provisioning_profile = provisioning_profile,
        rule_label = label,
        secure_features = ctx.attr.secure_features,
        validation_mode = ctx.attr.entitlements_validation,
        xplat_exec_group = xplat_exec_group,
    )

    extra_linkopts = []

    if ctx.attr.sdk_frameworks:
        extra_linkopts.extend(
            collections.before_each("-framework", ctx.attr.sdk_frameworks),
        )

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = ctx.attr.frameworks,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = entitlements,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)
    linking_contexts = [output.linking_context for output in link_result.outputs]

    xcode_version_less_than_27 = (
        xcode_version_config.xcode_version() < apple_common.dotted_version("27.0")
    )
    default_launch_screen = True
    if ctx.attr.default_launch_screen == False and ctx.attr.testonly and xcode_version_less_than_27:
        # If we're at the current default of "False", set it to "True" unless we're an app declared
        # as `testonly`. This change does require manual migration of iOS UI tests due to the change
        # shifting default rendering from scaled to native when a launch_storyboard isn't set.
        default_launch_screen = False

    launch_screen_values = infoplist_support.launch_screen_values(
        default_launch_screen = default_launch_screen,
        launch_storyboard = ctx.file.launch_storyboard,
        platform_prerequisites = platform_prerequisites,
    )

    watch_app_to_bundle = (
        apple_xplat_toolchain_info.build_settings.bundle_watch_apps and ctx.attr.watch_application
    )

    if watch_app_to_bundle:
        embeddable_targets.append(watch_app_to_bundle)

        bundle_verification_targets.append(
            struct(
                apple_bundle_info = watch_app_to_bundle[AppleBundleInfo],
                parent_bundle_id_reference = ["WKCompanionAppBundleIdentifier"],
            ),
        )

    app_extension_point_providers = targets.providers(ctx.attr.deps, AppExtensionPointInfo)

    pending_bundling_tasks = [
        bundling_tasks.app_assets_validation(
            app_icons = ctx.files.app_icons,
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
        ),
        bundling_tasks.app_extension_point(
            actions = actions,
            app_extension_point_providers = app_extension_point_providers,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_id = bundle_id,
            label = label,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.extension_point_name_validation(
            actions = actions,
            app_extension_point_providers = app_extension_point_providers,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_id = bundle_id,
            extension_foundation_providers = targets.providers(
                ctx.attr.extensions,
                ExtensionFoundationInfo,
            ),
            label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.app_intents_metadata_bundle(
            actions = actions,
            app_intents_providers = targets.providers(
                ctx.split_attr.deps,
                AppIntentsInfo,
                first_split_only = True,
            ),
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_id = bundle_id,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            embedded_bundle_app_intents_providers = targets.providers(
                embeddable_targets,
                AppIntentsBundleInfo,
            ),
            framework_app_intents_providers = targets.providers(
                ctx.attr.frameworks,
                AppIntentsBundleInfo,
            ),
            label = label,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
            entitlements = entitlements,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = binary_artifact,
            bundle_name = bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.codesigning_dossier(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            embedded_dossier_providers = targets.providers(
                embeddable_targets,
                AppleEmbeddedCodesigningDossierInfo,
            ),
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.child_bundle_info_validation(
            framework_bundle_infos = targets.providers(
                ctx.attr.frameworks,
                AppleBundleInfo,
            ),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(
                resource_deps,
                AppleResourceValidationInfo,
            ),
            rule_label = label,
        ),
        bundling_tasks.clang_rt_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            cc_configured_features = cc_configured_features,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                embeddable_targets + resource_deps,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                embeddable_targets + resource_deps,
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            bundle_embedded_bundles = True,
            embeddable_providers = targets.providers(
                embeddable_targets,
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
        ),
        bundling_tasks.framework_import(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            cc_configured_features = cc_configured_features,
            framework_import_providers = targets.providers(
                ctx.attr.deps + ctx.attr.extensions + ctx.attr.frameworks,
                AppleFrameworkImportInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.resources(
            actions = actions,
            additional_forced_root_infoplist_values = launch_screen_values.forced_plists,
            additional_overridable_root_infoplist_values = launch_screen_values.overridable_plists,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            bundle_verification_targets = bundle_verification_targets,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            primary_icon_name = ctx.attr.primary_app_icon,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = targets.providers(resource_deps, AppleResourceInfo),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(
                resource_deps + ctx.attr.frameworks,
                AppleRunfilesInfo,
            ),
            settings_bundle = (
                ctx.attr.settings_bundle[AppleResourceInfo] if ctx.attr.settings_bundle else None
            ),
            top_level_infoplists = top_level_infoplists,
            top_level_resources = top_level_resources,
            version = ctx.attr.version,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.settings_bundle(
            settings_bundle = (
                ctx.attr.settings_bundle[AppleResourceInfo] if ctx.attr.settings_bundle else None
            ),
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            bundle_dylibs = True,
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            package_swift_support_if_needed = True,
            platform_prerequisites = platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                embeddable_targets,
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if platform_prerequisites.platform.is_device:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                profile_artifact = provisioning_profile,
                rule_label = label,
            ),
        )

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
        entitlements = entitlements,
        ipa_post_processor = ctx.executable.ipa_post_processor,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    executable = outputs.executable(
        actions = actions,
        label_name = label.name,
    )

    simulator_runfiles = run_support.register_simulator_executable(
        actions = actions,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        create_runfiles = lambda *args, **kwargs: ctx.runfiles(*args, **kwargs),
        output = executable,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        runner_template = ctx.file._runner_template,
    )

    dsyms = outputs.dsyms(
        bundler_result = bundler_result,
    )

    return [
        # TODO(b/121155041): Should we do the same for ios_framework and ios_extension?
        coverage_common.instrumented_files_info(ctx, dependency_attributes = ["deps"]),
        DefaultInfo(
            executable = executable,
            files = bundler_result.output_files,
            runfiles = ctx.runfiles(
                transitive_files = dsyms,
            ).merge(simulator_runfiles),
        ),
        new_iosapplicationbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
        new_appleexecutablebinaryinfo(
            binary = binary_artifact,
            binary_linking_context = cc_common.merge_linking_contexts(
                linking_contexts = linking_contexts,
            ),
        ),
    ] + bundler_result.providers + link_result.providers

def _ios_app_clip_impl(ctx):
    """Implementation of ios_app_clip."""

    _validate_no_requires_manual_loading_frameworks(
        frameworks = ctx.attr.frameworks,
        rule_label = ctx.label,
    )

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.app_clip,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )

    bundle_id = bundling_support.bundle_full_id(
        bundle_id = ctx.attr.bundle_id,
        bundle_id_suffix = ctx.attr.bundle_id_suffix,
        bundle_name = bundle_name,
        suffix_default = ctx.attr._bundle_id_suffix_default,
        shared_capabilities = ctx.attr.shared_capabilities,
    )
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    embeddable_targets = ctx.attr.frameworks
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    resource_deps = ctx.attr.deps + ctx.attr.resources
    top_level_infoplists = resources.collect(
        attr = ctx.attr,
        res_attrs = ["infoplists"],
        rule_label = ctx.label,
    )
    top_level_resources = resources.collect(
        attr = ctx.attr,
        res_attrs = [
            "app_icons",
            "launch_storyboard",
            "strings",
            "resources",
        ],
        rule_label = ctx.label,
    )

    entitlements = entitlements_support.process_entitlements(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_id = bundle_id,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements_file = ctx.file.entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        product_type = rule_descriptor.product_type,
        provisioning_profile = provisioning_profile,
        rule_label = label,
        secure_features = ctx.attr.secure_features,
        validation_mode = ctx.attr.entitlements_validation,
        xplat_exec_group = xplat_exec_group,
    )

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = ctx.attr.frameworks,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = entitlements,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)
    linking_contexts = [output.linking_context for output in link_result.outputs]

    launch_screen_values = infoplist_support.launch_screen_values(
        default_launch_screen = True,
        launch_storyboard = ctx.file.launch_storyboard,
        platform_prerequisites = platform_prerequisites,
    )

    archive_for_embedding = outputs.archive_for_embedding(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        label_name = label.name,
        predeclared_outputs = predeclared_outputs,
        rule_descriptor = rule_descriptor,
    )

    pending_bundling_tasks = [
        bundling_tasks.app_assets_validation(
            app_icons = ctx.files.app_icons,
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
        ),
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
            entitlements = entitlements,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = binary_artifact,
            bundle_name = bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.child_bundle_info_validation(
            framework_bundle_infos = targets.providers(
                ctx.attr.frameworks,
                AppleBundleInfo,
            ),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(
                resource_deps,
                AppleResourceValidationInfo,
            ),
            rule_label = label,
        ),
        bundling_tasks.codesigning_dossier(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = location_enum.app_clip,
            bundle_name = bundle_name,
            embedded_dossier_providers = targets.providers(
                embeddable_targets,
                AppleEmbeddedCodesigningDossierInfo,
            ),
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = getattr(ctx.file, "provisioning_profile", None),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.clang_rt_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            cc_configured_features = cc_configured_features,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                embeddable_targets + resource_deps,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                embeddable_targets + resource_deps,
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            app_clips = [archive_for_embedding],
            build_settings = apple_xplat_toolchain_info.build_settings,
            bundle_embedded_bundles = True,
            embeddable_providers = targets.providers(
                embeddable_targets,
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
        ),
        bundling_tasks.framework_import(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            cc_configured_features = cc_configured_features,
            framework_import_providers = targets.providers(
                ctx.attr.deps + ctx.attr.frameworks,
                AppleFrameworkImportInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = getattr(ctx.file, "provisioning_profile", None),
            rule_descriptor = rule_descriptor,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.resources(
            actions = actions,
            additional_forced_root_infoplist_values = launch_screen_values.forced_plists,
            additional_overridable_root_infoplist_values = launch_screen_values.overridable_plists,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = targets.providers(resource_deps, AppleResourceInfo),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(
                resource_deps + ctx.attr.frameworks,
                AppleRunfilesInfo,
            ),
            top_level_infoplists = top_level_infoplists,
            top_level_resources = top_level_resources,
            version = ctx.attr.version,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            bundle_dylibs = True,
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                embeddable_targets,
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if platform_prerequisites.platform.is_device:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                profile_artifact = ctx.file.provisioning_profile,
                rule_label = label,
            ),
        )

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
        entitlements = entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = getattr(ctx.file, "provisioning_profile", None),
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    executable = outputs.executable(
        actions = actions,
        label_name = label.name,
    )

    simulator_runfiles = run_support.register_simulator_executable(
        actions = actions,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        create_runfiles = lambda *args, **kwargs: ctx.runfiles(*args, **kwargs),
        output = executable,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        runner_template = ctx.file._runner_template,
    )

    return [
        # TODO(b/121155041): Should we do the same for ios_framework?
        coverage_common.instrumented_files_info(ctx, dependency_attributes = ["deps"]),
        DefaultInfo(
            executable = executable,
            files = bundler_result.output_files,
            runfiles = ctx.runfiles().merge(simulator_runfiles),
        ),
        new_iosappclipbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
        new_appleexecutablebinaryinfo(
            binary = binary_artifact,
            binary_linking_context = cc_common.merge_linking_contexts(
                linking_contexts = linking_contexts,
            ),
        ),
    ] + bundler_result.providers + link_result.providers

def _ios_framework_impl(ctx):
    """Implementation of ios_framework."""
    if ctx.attr.requires_manual_loading:
        return _ios_unloaded_framework_impl(ctx)
    return _ios_standard_framework_impl(ctx)

def _prepare_ios_framework(ctx):
    """Runs shared validation, setup, and binary linking for `ios_framework` modes."""
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.framework,
    )

    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    bundle_id = bundling_support.bundle_full_id(
        base_bundle_id = ctx.attr.base_bundle_id,
        bundle_id = ctx.attr.bundle_id,
        bundle_id_suffix = ctx.attr.bundle_id_suffix,
        bundle_name = bundle_name,
        suffix_default = ctx.attr._bundle_id_suffix_default,
    )
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
        extra_requested_features = ["link_dylib"],
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    resource_deps = ctx.attr.deps + ctx.attr.resources
    top_level_infoplists = resources.collect(
        attr = ctx.attr,
        res_attrs = ["infoplists"],
        rule_label = ctx.label,
    )
    top_level_resources = resources.collect(
        attr = ctx.attr,
        res_attrs = ["resources"],
        rule_label = ctx.label,
    )

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = ctx.attr.frameworks,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = None,  # Frameworks do not have entitlements.
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = [
            "-install_name",
            "@rpath/{name}{extension}/{name}".format(
                extension = bundle_extension,
                name = bundle_name,
            ),
        ],
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)

    return struct(
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        binary_artifact = link_result.binary,
        bundle_extension = bundle_extension,
        bundle_id = bundle_id,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        debug_outputs = debug_outputs,
        link_result = link_result,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        resource_deps = resource_deps,
        rule_descriptor = rule_descriptor,
        top_level_infoplists = top_level_infoplists,
        top_level_resources = top_level_resources,
        xplat_exec_group = xplat_exec_group,
    )

def _ios_unloaded_framework_impl(ctx):
    """Implementation of `ios_framework` with `requires_manual_loading = True`."""
    label = ctx.label
    if not apple_toolchain_utils.get_xplat_toolchain(ctx).build_settings.enable_wip_features:
        fail("""
Error: `ios_framework` target {label} sets `requires_manual_loading = True`, which is a \
work-in-progress feature that is not yet available. It is currently only enabled for automated \
testing of the Apple BUILD rules.
""".format(label = str(label)))
    if ctx.attr.frameworks:
        fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with \
`frameworks`.
""".format(label = str(label)))
    if ctx.attr.provisioning_profile:
        fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with \
`provisioning_profile`.
""".format(label = str(label)))
    resource_deps = ctx.attr.deps + ctx.attr.resources
    if any([
        bool(p.frameworks)
        for p in targets.providers(resource_deps, AppleEmbeddedFrameworkBundleInfo)
    ]):
        fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with nested \
frameworks in `deps` or `resources`.
""".format(label = str(label)))
    if targets.providers(resource_deps, AppleRunfilesInfo):
        fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with \
`AppleRunfilesInfo` dependencies.
""".format(label = str(label)))

    # `swift_const_values_aspect` folds `apple_skills_bundle` hints into `AppIntentsInfo`, and
    # `requires_manual_loading = True` forbids nested `frameworks` (which could carry
    # `AppIntentsBundleInfo`). Check across all split architectures rather than only the first
    # split.
    if targets.providers(ctx.split_attr.deps, AppIntentsInfo):
        fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with App \
Intents metadata.
""".format(label = str(label)))

    common = _prepare_ios_framework(ctx)
    non_resource_bundle_files = (
        [(location_enum.bundle, "Headers", depset(ctx.files.hdrs))] if ctx.files.hdrs else []
    )
    raw_framework_imports = targets.providers(ctx.attr.deps, AppleFrameworkImportInfo)
    framework_import_info = (
        merge_apple_framework_import_info(raw_framework_imports) if raw_framework_imports else None
    )
    actions = ctx.actions
    predeclared_outputs = ctx.outputs

    actions.write(
        output = predeclared_outputs.archive,
        content = "Unloaded-only ios_framework; assembled by host ios_application.unloaded_frameworks.\n",
    )
    output_archive = outputs.archive(
        actions = actions,
        build_settings = common.apple_xplat_toolchain_info.build_settings,
        bundle_extension = common.bundle_extension,
        bundle_name = common.bundle_name,
        predeclared_outputs = predeclared_outputs,
    )
    if common.apple_xplat_toolchain_info.build_settings.use_tree_artifacts_outputs:
        actions.run_shell(
            arguments = [output_archive.path],
            command = 'mkdir -p "$1"',
            env = shared_environment.default_env,
            exec_group = common.xplat_exec_group,
            mnemonic = "UnloadedFrameworkPlaceholderDir",
            outputs = [output_archive],
        )

    unloaded_bundling_tasks = [
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                common.cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            bundle_extension = common.bundle_extension,
            bundle_id = common.bundle_id,
            bundle_name = common.bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            platform_prerequisites = common.platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = common.rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = common.binary_artifact,
            bundle_name = common.bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = common.bundle_extension,
            bundle_name = common.bundle_name,
            dsym_bundle_providers = targets.providers(
                common.resource_deps,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = common.debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                common.resource_deps,
                AppleLinkmapInfo,
            ),
            linkmaps = common.debug_outputs.linkmaps,
            platform_prerequisites = common.platform_prerequisites,
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = common.apple_mac_toolchain_info,
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            binary_artifact = common.binary_artifact,
            label_name = label.name,
            mac_exec_group = common.mac_exec_group,
            platform_prerequisites = common.platform_prerequisites,
            xplat_exec_group = common.xplat_exec_group,
        ),
    ]

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = common.apple_mac_toolchain_info,
        apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
        bundle_extension = common.bundle_extension,
        bundle_name = common.bundle_name,
        bundle_post_process_and_sign = False,
        bundling_tasks = unloaded_bundling_tasks,
        cc_configured_features = common.cc_configured_features,
        mac_exec_group = common.mac_exec_group,
        platform_prerequisites = common.platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = common.apple_mac_toolchain_info.process_and_sign_template,
        rule_descriptor = common.rule_descriptor,
        rule_label = label,
        xplat_exec_group = common.xplat_exec_group,
    )

    if not common.bundle_id:
        fail("""
Error: Attempted to generate a required root Info.plist, but no bundle ID was given for the target \
"{label_name}". One is required to assign a unique identifier to this bundle target and verify it \
with dependencies where applicable. Please add a bundle ID to your target definition.
""".format(label_name = label.name))

    infoplist = outputs.infoplist(
        actions = actions,
        label_name = label.name,
        output_discriminator = None,
    )
    resource_actions.merge_root_infoplists(
        actions = actions,
        apple_mac_toolchain_info = common.apple_mac_toolchain_info,
        apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
        bundle_extension = common.bundle_extension,
        bundle_id = common.bundle_id,
        bundle_name = common.bundle_name,
        environment_plist = ctx.file._environment_plist,
        input_plists = [f for t in common.top_level_infoplists for f in t.files.to_list()],
        mac_exec_group = common.mac_exec_group,
        output_pkginfo = None,
        output_plist = infoplist,
        platform_prerequisites = common.platform_prerequisites,
        resource_locales = ctx.attr.resource_locales,
        rule_descriptor = common.rule_descriptor,
        rule_label = label,
        version = ctx.attr.version,
        version_keys_required = False,
        xplat_exec_group = common.xplat_exec_group,
    )

    raw_resource_providers = list(targets.providers(common.resource_deps, AppleResourceInfo))
    if common.top_level_resources:
        raw_resource_providers.append(resources.bucketize(
            owner = str(label),
            resources = common.top_level_resources,
        ))
    if common.top_level_infoplists:
        raw_resource_providers.append(resources.bucketize_typed(
            bucket_type = "infoplists",
            owner = str(label),
            resources = common.top_level_infoplists,
        ))
    framework_resource_info = (
        resources.merge_providers(
            default_owner = str(label),
            providers = raw_resource_providers,
        ) if raw_resource_providers else new_appleresourceinfo(
            owners = depset(),
            unowned_resources = depset(),
        )
    )
    for parent_dir, _, files_depset in getattr(framework_resource_info, "asset_catalogs", None) or []:
        if parent_dir:
            continue
        for f in files_depset.to_list():
            if ".appiconset/" in f.path or ".icon/" in f.path:
                fail("""
Error: `ios_framework` target {label} cannot combine `requires_manual_loading = True` with app \
icon sets (`.appiconset` or `.icon`) in its asset catalogs. Frameworks do not use app icons; \
assign app icons to the host application instead.
""".format(label = str(label)))

    return [
        DefaultInfo(
            files = depset([output_archive, infoplist], transitive = [bundler_result.output_files]),
        ),
        framework_resource_info,
        new_appleframeworkbundleinfo(),
        new_appleunloadedframeworkinfo(
            framework_import_info = framework_import_info,
            non_resource_bundle_files = non_resource_bundle_files,
            resource_locales = (
                ctx.attr.resource_locales[AppleResourceLocalesInfo] if ctx.attr.resource_locales else None
            ),
        ),
        new_iosframeworkbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                common.link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers + common.link_result.providers

def _ios_standard_framework_impl(ctx):
    """Implementation of standard `ios_framework`."""
    label = ctx.label
    _validate_no_requires_manual_loading_frameworks(
        frameworks = ctx.attr.frameworks,
        rule_label = label,
    )

    common = _prepare_ios_framework(ctx)
    actions = ctx.actions
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    signed_frameworks = []
    if codesigning_support.should_mark_framework_signed(
        build_settings = common.apple_xplat_toolchain_info.build_settings,
        cc_configured_features = common.cc_configured_features,
        platform_prerequisites = common.platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_descriptor = common.rule_descriptor,
    ):
        signed_frameworks = [
            common.bundle_name + common.rule_descriptor.bundle_extension,
        ]
    linking_contexts = [output.linking_context for output in common.link_result.outputs]

    archive_for_embedding = outputs.archive_for_embedding(
        actions = actions,
        build_settings = common.apple_xplat_toolchain_info.build_settings,
        bundle_extension = common.bundle_extension,
        bundle_name = common.bundle_name,
        label_name = label.name,
        predeclared_outputs = predeclared_outputs,
        rule_descriptor = common.rule_descriptor,
    )

    app_intents_providers = targets.providers(
        ctx.split_attr.deps,
        AppIntentsInfo,
        first_split_only = True,
    )
    framework_app_intents_providers = targets.providers(
        ctx.attr.frameworks,
        AppIntentsBundleInfo,
    )

    pending_bundling_tasks = [
        bundling_tasks.app_intents_metadata_bundle(
            actions = actions,
            app_intents_providers = app_intents_providers,
            apple_mac_toolchain_info = common.apple_mac_toolchain_info,
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            bundle_id = common.bundle_id,
            cc_toolchain_providers = targets.providers(
                common.cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            embedded_bundle_app_intents_providers = framework_app_intents_providers,
            framework_app_intents_providers = framework_app_intents_providers,
            label = label,
            mac_exec_group = common.mac_exec_group,
            platform_prerequisites = common.platform_prerequisites,
            xplat_exec_group = common.xplat_exec_group,
        ),
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                common.cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            bundle_extension = common.bundle_extension,
            bundle_id = common.bundle_id,
            bundle_name = common.bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
            platform_prerequisites = common.platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = common.rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = common.binary_artifact,
            bundle_name = common.bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.child_bundle_info_validation(
            framework_bundle_infos = targets.providers(
                ctx.attr.frameworks,
                AppleBundleInfo,
            ),
            platform_prerequisites = common.platform_prerequisites,
            product_type = common.rule_descriptor.product_type,
            resource_validation_infos = targets.providers(
                common.resource_deps,
                AppleResourceValidationInfo,
            ),
            rule_label = label,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = common.bundle_extension,
            bundle_name = common.bundle_name,
            dsym_bundle_providers = targets.providers(
                ctx.attr.frameworks + common.resource_deps,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = common.debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                ctx.attr.frameworks + common.resource_deps,
                AppleLinkmapInfo,
            ),
            linkmaps = common.debug_outputs.linkmaps,
            platform_prerequisites = common.platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = common.apple_xplat_toolchain_info.build_settings,
            embeddable_providers = targets.providers(
                ctx.attr.frameworks,
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                common.resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
            frameworks = [archive_for_embedding],
            signed_frameworks = depset(signed_frameworks),
        ),
        bundling_tasks.framework_headers(hdrs = ctx.files.hdrs),
        bundling_tasks.framework_provider(
            actions = actions,
            binary_artifact = common.binary_artifact,
            cc_configured_features = common.cc_configured_features,
            cc_linking_contexts = linking_contexts,
            cc_toolchain = common.cc_toolchain_forwarder.values()[0][cc_common.CcToolchainInfo],
            rule_label = label,
        ),
        bundling_tasks.resources(
            actions = actions,
            apple_mac_toolchain_info = common.apple_mac_toolchain_info,
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            bundle_extension = common.bundle_extension,
            bundle_id = common.bundle_id,
            bundle_name = common.bundle_name,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = common.mac_exec_group,
            platform_prerequisites = common.platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = targets.providers(common.resource_deps, AppleResourceInfo),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = common.rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(
                common.resource_deps + ctx.attr.frameworks,
                AppleRunfilesInfo,
            ),
            top_level_infoplists = common.top_level_infoplists,
            top_level_resources = common.top_level_resources,
            version = ctx.attr.version,
            version_keys_required = False,
            xplat_exec_group = common.xplat_exec_group,
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = common.apple_mac_toolchain_info,
            apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
            binary_artifact = common.binary_artifact,
            label_name = label.name,
            mac_exec_group = common.mac_exec_group,
            platform_prerequisites = common.platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                ctx.attr.frameworks,
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = common.xplat_exec_group,
        ),
    ]

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = common.apple_mac_toolchain_info,
        apple_xplat_toolchain_info = common.apple_xplat_toolchain_info,
        bundle_extension = common.bundle_extension,
        bundle_name = common.bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = common.cc_configured_features,
        mac_exec_group = common.mac_exec_group,
        platform_prerequisites = common.platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = common.apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = common.rule_descriptor,
        rule_label = label,
        xplat_exec_group = common.xplat_exec_group,
    )

    return [
        DefaultInfo(files = bundler_result.output_files),
        new_appleframeworkbundleinfo(),
        new_iosframeworkbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                common.link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers + common.link_result.providers

def _ios_extension_impl(ctx):
    """Implementation of ios_extension."""

    _validate_no_requires_manual_loading_frameworks(
        frameworks = ctx.attr.frameworks,
        rule_label = ctx.label,
    )

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )

    is_extensionkit_extension = ctx.attr.extensionkit_extension
    product_type = apple_product_type.app_extension
    if is_extensionkit_extension:
        product_type = apple_product_type.extensionkit_extension

    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = product_type,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    bundle_id = bundling_support.bundle_full_id(
        bundle_id = ctx.attr.bundle_id,
        bundle_id_suffix = ctx.attr.bundle_id_suffix,
        bundle_name = bundle_name,
        suffix_default = ctx.attr._bundle_id_suffix_default,
        shared_capabilities = ctx.attr.shared_capabilities,
    )
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    label = ctx.label

    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    resource_deps = ctx.attr.deps + ctx.attr.resources
    top_level_infoplists = resources.collect(
        attr = ctx.attr,
        res_attrs = ["infoplists"],
        rule_label = ctx.label,
    )
    top_level_resources = resources.collect(
        attr = ctx.attr,
        res_attrs = [
            "app_icons",
            "strings",
        ],
        rule_label = ctx.label,
    )

    entitlements = entitlements_support.process_entitlements(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_id = bundle_id,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements_file = ctx.file.entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        product_type = rule_descriptor.product_type,
        provisioning_profile = provisioning_profile,
        rule_label = label,
        secure_features = ctx.attr.secure_features,
        validation_mode = ctx.attr.entitlements_validation,
        xplat_exec_group = xplat_exec_group,
    )

    extra_linkopts = [
        "-fapplication-extension",
        "-e",
        "_NSExtensionMain",
    ]
    if ctx.attr.sdk_frameworks:
        extra_linkopts.extend(
            collections.before_each("-framework", ctx.attr.sdk_frameworks),
        )

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = ctx.attr.frameworks,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = entitlements,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)

    archive_for_embedding = outputs.archive_for_embedding(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        label_name = label.name,
        predeclared_outputs = predeclared_outputs,
        rule_descriptor = rule_descriptor,
    )

    bundle_location = ""
    embedded_bundles_args = {}
    if rule_descriptor.product_type == apple_product_type.app_extension:
        bundle_location = location_enum.plugin
        embedded_bundles_args["plugins"] = [archive_for_embedding]
    elif rule_descriptor.product_type == apple_product_type.extensionkit_extension:
        bundle_location = location_enum.extension
        embedded_bundles_args["extensions"] = [archive_for_embedding]
    else:
        fail("Internal Error: Unexpectedly found product_type " + rule_descriptor.product_type)

    extension_foundation = infoplist_support.extension_foundation_infoplist(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        bundle_id = bundle_id,
        is_extensionkit_extension = is_extensionkit_extension,
        label = label,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        split_attr_deps = ctx.split_attr.deps,
    )
    extra_resource_providers = extension_foundation.resource_providers
    framework_app_intents_providers = targets.providers(
        ctx.attr.frameworks,
        AppIntentsBundleInfo,
    )
    pending_bundling_tasks = [
        bundling_tasks.app_assets_validation(
            app_icons = ctx.files.app_icons,
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
        ),
        bundling_tasks.app_intents_metadata_bundle(
            actions = actions,
            app_intents_providers = targets.providers(
                ctx.split_attr.deps,
                AppIntentsInfo,
                first_split_only = True,
            ),
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_id = bundle_id,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            embedded_bundle_app_intents_providers = framework_app_intents_providers,
            framework_app_intents_providers = framework_app_intents_providers,
            label = label,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
            entitlements = entitlements,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = binary_artifact,
            bundle_name = bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.child_bundle_info_validation(
            framework_bundle_infos = targets.providers(
                ctx.attr.frameworks,
                AppleBundleInfo,
            ),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(
                resource_deps,
                AppleResourceValidationInfo,
            ),
            rule_label = label,
        ),
        bundling_tasks.codesigning_dossier(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = bundle_location,
            bundle_name = bundle_name,
            embedded_dossier_providers = targets.providers(
                ctx.attr.frameworks,
                AppleEmbeddedCodesigningDossierInfo,
            ),
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.clang_rt_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            cc_configured_features = cc_configured_features,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                ctx.attr.frameworks + resource_deps,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                ctx.attr.frameworks + resource_deps,
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            embeddable_providers = targets.providers(
                ctx.attr.frameworks,
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
            **embedded_bundles_args
        ),
        bundling_tasks.resources(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            extensionkit_keys_required = is_extensionkit_extension,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = (
                targets.providers(resource_deps, AppleResourceInfo) + extra_resource_providers
            ),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(
                resource_deps + ctx.attr.frameworks,
                AppleRunfilesInfo,
            ),
            top_level_infoplists = top_level_infoplists,
            top_level_resources = top_level_resources,
            version = ctx.attr.version,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                ctx.attr.frameworks,
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if platform_prerequisites.platform.is_device:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                profile_artifact = provisioning_profile,
                rule_label = label,
            ),
        )

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
        entitlements = entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    result_providers = [
        DefaultInfo(
            files = bundler_result.output_files,
        ),
        new_iosextensionbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers

    if extension_foundation and extension_foundation.swiftconstvalues_files:
        result_providers.append(ExtensionFoundationInfo(
            bundle_id = bundle_id,
            product_type = rule_descriptor.product_type,
            swiftconstvalues_files = depset(extension_foundation.swiftconstvalues_files),
        ))

    return result_providers

def _ios_static_framework_impl(ctx):
    """Implementation of ios_static_framework."""

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.static_framework,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    avoid_deps = ctx.attr.avoid_deps
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    deps = ctx.attr.deps
    label = ctx.label
    predeclared_outputs = ctx.outputs
    split_deps = ctx.split_attr.deps
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    resource_deps = ctx.attr.deps + ctx.attr.resources
    secure_features = ctx.attr.secure_features

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        rule_label = label,
        secure_features = secure_features,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    archive_result = linking_support.register_static_library_archive_action(
        ctx = ctx,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        verify_platform_variants = False,
    )
    binary_artifact = archive_result.library

    pending_bundling_tasks = [
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = binary_artifact,
            bundle_name = bundle_name,
            label_name = label.name,
        ),
    ]

    swift_generated_headers = {}
    swift_infos = {}
    if swift_support.uses_swift(deps):
        for split_attr_key, cc_toolchain in cc_toolchain_forwarder.items():
            apple_platform_info = cc_toolchain[ApplePlatformInfo]
            for dep in split_deps[split_attr_key]:
                if SwiftInfo in dep:
                    swift_infos[apple_platform_info.target_arch] = dep[SwiftInfo]
                if SwiftGeneratedHeaderInfo in dep:
                    header = dep[SwiftGeneratedHeaderInfo]
                    swift_generated_headers[apple_platform_info.target_arch] = header

    # If there's any Swift dependencies on the static framework rule, treat it as a Swift static
    # framework.
    if swift_infos:
        pending_bundling_tasks.append(
            bundling_tasks.swift_framework(
                actions = actions,
                avoid_swift_infos = targets.providers(avoid_deps, SwiftInfo),
                bundle_name = bundle_name,
                generated_headers = swift_generated_headers,
                is_legacy_static_framework = True,
                label_name = label.name,
                swift_infos = swift_infos,
            ),
        )
    else:
        pending_bundling_tasks.append(
            bundling_tasks.framework_header_modulemap(
                actions = actions,
                bundle_name = bundle_name,
                hdrs = ctx.files.hdrs,
                is_legacy_static_framework = True,
                label_name = label.name,
                sdk_dylibs = cc_info_support.get_sdk_dylibs(deps = deps),
                sdk_frameworks = cc_info_support.get_sdk_frameworks(deps = deps),
            ),
        )

    if not ctx.attr.exclude_resources:
        pending_bundling_tasks.append(bundling_tasks.resources(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            avoid_root_infoplist = True,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = targets.providers(resource_deps, AppleResourceInfo),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
            version = ctx.attr.version,
            xplat_exec_group = xplat_exec_group,
        ))

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    return [
        DefaultInfo(files = bundler_result.output_files),
        new_iosstaticframeworkbundleinfo(),
        OutputGroupInfo(**bundler_result.output_groups),
    ] + bundler_result.providers

def _ios_imessage_extension_impl(ctx):
    """Implementation of ios_imessage_extension."""

    _validate_no_requires_manual_loading_frameworks(
        frameworks = ctx.attr.frameworks,
        rule_label = ctx.label,
    )

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.messages_extension,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    bundle_id = bundling_support.bundle_full_id(
        bundle_id = ctx.attr.bundle_id,
        bundle_id_suffix = ctx.attr.bundle_id_suffix,
        bundle_name = bundle_name,
        suffix_default = ctx.attr._bundle_id_suffix_default,
        shared_capabilities = ctx.attr.shared_capabilities,
    )
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = ctx.attr.families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    resource_deps = ctx.attr.deps + ctx.attr.resources
    top_level_infoplists = resources.collect(
        attr = ctx.attr,
        res_attrs = ["infoplists"],
        rule_label = ctx.label,
    )
    top_level_resources = resources.collect(
        attr = ctx.attr,
        res_attrs = [
            "app_icons",
            "strings",
            "resources",
        ],
        rule_label = ctx.label,
    )

    entitlements = entitlements_support.process_entitlements(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_id = bundle_id,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements_file = ctx.file.entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        product_type = rule_descriptor.product_type,
        provisioning_profile = provisioning_profile,
        rule_label = label,
        secure_features = ctx.attr.secure_features,
        validation_mode = ctx.attr.entitlements_validation,
        xplat_exec_group = xplat_exec_group,
    )

    extra_linkopts = [
        "-fapplication-extension",
        "-e",
        "_NSExtensionMain",
    ]

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = ctx.attr.frameworks,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = entitlements,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)

    archive_for_embedding = outputs.archive_for_embedding(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        label_name = label.name,
        predeclared_outputs = predeclared_outputs,
        rule_descriptor = rule_descriptor,
    )

    pending_bundling_tasks = [
        bundling_tasks.app_assets_validation(
            app_icons = ctx.files.app_icons,
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
        ),
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(
                cc_toolchain_forwarder,
                ApplePlatformInfo,
            ),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
            entitlements = entitlements,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            product_type = rule_descriptor.product_type,
            rule_label = label,
        ),
        bundling_tasks.binary(
            actions = actions,
            binary_artifact = binary_artifact,
            bundle_name = bundle_name,
            label_name = label.name,
        ),
        bundling_tasks.child_bundle_info_validation(
            framework_bundle_infos = targets.providers(
                ctx.attr.frameworks,
                AppleBundleInfo,
            ),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(
                resource_deps,
                AppleResourceValidationInfo,
            ),
            rule_label = label,
        ),
        bundling_tasks.codesigning_dossier(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = location_enum.plugin,
            bundle_name = bundle_name,
            embedded_dossier_providers = targets.providers(
                ctx.attr.frameworks,
                AppleEmbeddedCodesigningDossierInfo,
            ),
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.clang_rt_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            cc_configured_features = cc_configured_features,
            cc_toolchain_providers = targets.providers(
                cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                ctx.attr.frameworks,
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                ctx.attr.frameworks,
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            embeddable_providers = targets.providers(
                ctx.attr.frameworks,
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
            plugins = [archive_for_embedding],
        ),
        bundling_tasks.resources(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = targets.providers(resource_deps, AppleResourceInfo),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(
                resource_deps + ctx.attr.frameworks,
                AppleRunfilesInfo,
            ),
            top_level_infoplists = top_level_infoplists,
            top_level_resources = top_level_resources,
            version = ctx.attr.version,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.swift_dylibs(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            binary_artifact = binary_artifact,
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                ctx.attr.frameworks,
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if platform_prerequisites.platform.is_device:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                profile_artifact = provisioning_profile,
                rule_label = label,
            ),
        )

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
        entitlements = entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    return [
        DefaultInfo(
            files = bundler_result.output_files,
        ),
        new_iosextensionbundleinfo(),
        new_iosimessageextensionbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers

ios_application = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS Application.",
    implementation = _ios_application_impl,
    is_executable = True,
    predeclared_outputs = {"archive": "%{name}.ipa"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(
            icon_extension = ".appiconset",
            icon_parent_extension = ".xcassets",
            supports_alternate_icons = True,
        ),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                swift_const_values_aspect,
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = True,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.ipa_post_processor_attrs(),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        rule_attrs.settings_bundle_attrs(),
        rule_attrs.signing_attrs(),
        rule_attrs.simulator_runner_template_attr(),
        {
            "app_clips": attr.label_list(
                providers = [[AppleBundleInfo, IosAppClipBundleInfo]],
                doc = """
A list of iOS app clips to include in the final application bundle.
""",
            ),
            "default_launch_screen": attr.bool(
                default = False,
                doc = """
If `True`, indicates if this target should declare an empty default launch screen if the
`launch_storyboard` is set to `None`, rendering the app clip at App Store native resolution rather
than scaled resolution. This attribute has no effect unless the app is declared as `testonly`, in
which case it is `False` by default to temporarily accommodate migrating test apps with UI.

This will always be `True` by default in a future iteration of the rules.
""",
            ),
            "extensions": attr.label_list(
                providers = [[AppleBundleInfo, IosExtensionBundleInfo]],
                doc = """
A list of iOS application extensions to include in the final application bundle.
""",
            ),
            "frameworks": attr.label_list(
                aspects = [framework_provider_aspect],
                providers = [[AppleBundleInfo, IosFrameworkBundleInfo]],
                doc = """
A list of framework targets (see
[`ios_framework`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-ios.md#ios_framework))
that this target depends on.
""",
            ),
            "launch_storyboard": attr.label(
                allow_single_file = [".storyboard", ".xib"],
                doc = """
The `.storyboard` or `.xib` file that should be used as the launch screen for the application. The
provided file will be compiled into the appropriate format (`.storyboardc` or `.nib`) and placed in
the root of the final bundle. The generated file will also be registered in the bundle's
Info.plist under the key `UILaunchStoryboardName`.
""",
            ),
            # TODO(b/162600187): `sdk_frameworks` was never documented on `ios_application` but it
            # leaked through due to the old macro passing it to the underlying `apple_binary`.
            # Support this temporarily for a limited set of product types until we can migrate teams
            # off the attribute, once explicit build targets are used to propagate linking
            # information for system frameworks.
            "sdk_frameworks": attr.string_list(
                allow_empty = True,
                doc = """
Names of SDK frameworks to link with (e.g., `AddressBook`, `QuartzCore`).
`UIKit` and `Foundation` are always included, even if this attribute is
provided and does not list them.

This attribute is discouraged; in general, targets should list system
framework dependencies in the library targets where that framework is used,
not in the top-level bundle.
""",
            ),
            "watch_application": attr.label(
                providers = [[AppleBundleInfo, WatchosApplicationBundleInfo]],
                doc = """
A `watchos_application` target that represents an Apple Watch application that should be embedded
in the application bundle.
""",
            ),
        },
    ],
)

ios_app_clip = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS App Clip.",
    implementation = _ios_app_clip_impl,
    is_executable = True,
    predeclared_outputs = {"archive": "%{name}.ipa"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(
            icon_extension = ".appiconset",
            icon_parent_extension = ".xcassets",
        ),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = True,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
        ),
        rule_attrs.simulator_runner_template_attr(),
        {
            "frameworks": attr.label_list(
                aspects = [framework_provider_aspect],
                providers = [[AppleBundleInfo, IosFrameworkBundleInfo]],
                doc = """
A list of framework targets (see
[`ios_framework`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-ios.md#ios_framework))
that this target depends on.
""",
            ),
            "launch_storyboard": attr.label(
                allow_single_file = [".storyboard", ".xib"],
                doc = """
The `.storyboard` or `.xib` file that should be used as the launch screen for the app clip. The
provided file will be compiled into the appropriate format (`.storyboardc` or `.nib`) and placed in
the root of the final bundle. The generated file will also be registered in the bundle's
Info.plist under the key `UILaunchStoryboardName`.
""",
            ),
        },
    ],
)

ios_extension = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS Application Extension.",
    implementation = _ios_extension_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(
            icon_extension = ".appiconset",
            icon_parent_extension = ".xcassets",
        ),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                swift_const_values_aspect,
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = True,
        ),
        rule_attrs.extensionkit_attrs(),
        rule_attrs.infoplist_attrs(),
        # No-op; retained temporarily while remaining callers pass `ipa_post_processor = None`.
        rule_attrs.ipa_post_processor_attrs(),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
        ),
        {
            "frameworks": attr.label_list(
                providers = [[AppleBundleInfo, IosFrameworkBundleInfo]],
                doc = """
A list of framework targets (see
[`ios_framework`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-ios.md#ios_framework))
that this target depends on.
""",
            ),
            # TODO(b/162600187): `sdk_frameworks` was never documented on `ios_application` but it
            # leaked through due to the old macro passing it to the underlying `apple_binary`.
            # Support this temporarily for a limited set of product types until we can migrate teams
            # off the attribute, once explicit build targets are used to propagate linking
            # information for system frameworks.
            "sdk_frameworks": attr.string_list(
                allow_empty = True,
                doc = """
Names of SDK frameworks to link with (e.g., `AddressBook`, `QuartzCore`).
`UIKit` and `Foundation` are always included, even if this attribute is
provided and does not list them.

This attribute is discouraged; in general, targets should list system
framework dependencies in the library targets where that framework is used,
not in the top-level bundle.
""",
            ),
        },
    ],
)

ios_framework = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS Dynamic Framework.",
    implementation = _ios_framework_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                swift_const_values_aspect,
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = True,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
            supports_capabilities = False,
        ),
        {
            "frameworks": attr.label_list(
                providers = [[AppleBundleInfo, IosFrameworkBundleInfo]],
                doc = """
A list of framework targets (see
[`ios_framework`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-ios.md#ios_framework))
that this target depends on.
""",
            ),
            # TODO(b/251214758): Remove this attribute when all usages of ios_frameworks with hdrs
            # are migrated to apple_xcframework.
            "hdrs": attr.label_list(
                allow_files = [".h"],
            ),
            "requires_manual_loading": attr.bool(
                default = False,
                doc = """
When `True`, compiles the framework's own root `Info.plist` (without asset-catalog partial keys)
while skipping standalone framework resource compilation, validation, and bundle packaging,
delegating resource compilation, validation, and assembly to a hosting `ios_application`'s
`unloaded_frameworks` attribute. Frameworks with `requires_manual_loading = True` cannot be passed
to `frameworks` or library/resource dependencies, and cannot combine
`requires_manual_loading = True` with `frameworks`, `provisioning_profile`, nested frameworks,
`AppleRunfilesInfo`, App Intents metadata, or app icon sets (`.appiconset` or `.icon`) in root
asset catalogs. Required for targets passed to `ios_application.unloaded_frameworks`. This is a
work-in-progress feature and is only available when the internal `enable_wip_features` build
setting is enabled (automated tests only).
""",
            ),
        },
    ],
)

ios_static_framework = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS Static Framework.",
    implementation = _ios_static_framework_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                framework_provider_aspect,
                swift_generated_header_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = False,
        ),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        {
            "_emitswiftinterface": attr.bool(
                default = True,
                doc = "Private attribute to generate Swift interfaces for static frameworks.",
            ),
            "avoid_deps": attr.label_list(
                cfg = transition_support.apple_platform_split_transition,
                doc = """
A list of library targets on which this framework depends in order to compile, but the transitive
closure of which will not be linked into the framework's binary.
""",
            ),
            "exclude_resources": attr.bool(
                default = False,
                doc = """
Indicates whether resources should be excluded from the bundle. This can be used to avoid
unnecessarily bundling resources if the static framework is being distributed in a different
fashion, such as a Cocoapod.
""",
            ),
            "hdrs": attr.label_list(
                allow_files = [".h"],
                doc = """
A list of `.h` files that will be publicly exposed by this framework. These headers should have
framework-relative imports, and if non-empty, an umbrella header named `%{bundle_name}.h` will also
be generated that imports all of the headers listed here.
""",
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target. Including `"apple.enable_enhanced_security"` is required when building for `arm64e` or
`arm64e.x1`.
""",
            ),
        },
    ],
)

ios_imessage_extension = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles an iOS iMessage Extension.",
    implementation = _ios_imessage_extension_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(
            icon_extension = ".appiconset",
            icon_parent_extension = ".xcassets",
        ),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_bundle_attrs(),
        rule_attrs.common_tool_attrs(),
        rule_attrs.device_family_attrs(
            allowed_families = rule_attrs.defaults.allowed_families.ios,
            is_mandatory = True,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.platform_attrs(
            platform_type = "ios",
            add_environment_plist = True,
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
        ),
        {
            "frameworks": attr.label_list(
                providers = [[AppleBundleInfo, IosFrameworkBundleInfo]],
                doc = """
A list of framework targets (see
[`ios_framework`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-ios.md#ios_framework))
that this target depends on.
""",
            ),
        },
    ],
)
