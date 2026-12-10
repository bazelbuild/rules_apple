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

"""Implementation of macOS rules."""

load("@bazel_skylib//lib:paths.bzl", "paths")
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
    "@build_bazel_rules_apple//apple/internal:intermediates.bzl",
    "intermediates",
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
    "AppleBundleVersionInfo",
    "AppleDsymBundleInfo",
    "AppleExecutableBinaryInfo",
    "AppleFrameworkImportInfo",
    "AppleLinkmapInfo",
    "AppleResourceInfo",
    "AppleRunfilesInfo",
    "MacosApplicationBundleInfo",
    "MacosExtensionBundleInfo",
    "MacosFrameworkBundleInfo",
    "MacosXPCServiceBundleInfo",
    "new_applebinaryinfo",
    "new_appleexecutablebinaryinfo",
    "new_appleframeworkbundleinfo",
    "new_macosapplicationbundleinfo",
    "new_macosbundlebundleinfo",
    "new_macosextensionbundleinfo",
    "new_macosframeworkbundleinfo",
    "new_macosxpcservicebundleinfo",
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
    "@build_bazel_rules_apple//apple/internal/providers:swift_dylibs_info.bzl",
    "AppleSwiftDylibsInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:clang_rt_dylibs.bzl",
    "clang_rt_dylibs",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:targets.bzl",
    "targets",
)
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _macos_application_impl(ctx):
    """Implementation of macos_application."""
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

    embeddable_targets = (
        ctx.attr.frameworks +
        ctx.attr.extensions +
        ctx.attr.xpc_services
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
    bundle_verification_targets = [
        struct(apple_bundle_info = ext[AppleBundleInfo])
        for ext in ctx.attr.extensions + ctx.attr.xpc_services
    ]
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    debug_dependencies = embeddable_targets + ctx.attr.additional_contents.keys()
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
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

    pending_bundling_tasks = [
        bundling_tasks.app_extension_point(
            actions = actions,
            app_extension_point_providers = targets.providers(ctx.attr.deps, AppExtensionPointInfo),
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
            app_extension_point_providers = targets.providers(ctx.attr.deps, AppExtensionPointInfo),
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
            additional_contents_app_intents_providers = targets.providers(
                [
                    target
                    for target in ctx.attr.additional_contents.keys()
                    if MacosApplicationBundleInfo not in target
                ],
                AppIntentsBundleInfo,
            ),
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
        bundling_tasks.codesigning_dossier(
            actions = actions,
            additional_contents_dossier_providers = {
                target[AppleEmbeddedCodesigningDossierInfo]: relative_path
                for target, relative_path in ctx.attr.additional_contents.items()
                if AppleEmbeddedCodesigningDossierInfo in target
            },
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = location_enum.bundle,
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
            resource_validation_infos = targets.providers(resource_deps, AppleResourceValidationInfo),
            rule_label = label,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(debug_dependencies, AppleDsymBundleInfo),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(debug_dependencies, AppleLinkmapInfo),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            bundle_embedded_bundles = True,
            embeddable_providers = targets.providers(embeddable_targets, AppleEmbeddableInfo),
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
                ctx.attr.deps + embeddable_targets,
                AppleFrameworkImportInfo,
            ),
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.macos_additional_contents(
            additional_contents = ctx.attr.additional_contents,
        ),
        bundling_tasks.resources(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            bundle_verification_targets = bundle_verification_targets,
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
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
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

    if provisioning_profile:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                extension = "provisionprofile",
                location = location_enum.content,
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

    archive = outputs.archive(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        predeclared_outputs = predeclared_outputs,
    )
    dsyms = outputs.dsyms(
        bundler_result = bundler_result,
    )

    run_support.register_macos_executable(
        actions = actions,
        archive = archive,
        bundle_name = bundle_name,
        output = executable,
        runner_template = ctx.file._runner_template,
    )

    return [
        DefaultInfo(
            executable = executable,
            files = bundler_result.output_files,
            runfiles = ctx.runfiles(
                files = [archive],
                transitive_files = dsyms,
            ),
        ),
        new_macosapplicationbundleinfo(),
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

def _macos_bundle_impl(ctx):
    """Implementation of macos_bundle."""
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.bundle,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_extension = ctx.attr.bundle_extension,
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
        extra_requested_features = ["link_bundle"],
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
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

    link_result = linking_support.register_binary_linking_action(
        ctx,
        bundle_loader = ctx.attr.bundle_loader,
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

    archive = outputs.archive(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        predeclared_outputs = predeclared_outputs,
    )

    pending_bundling_tasks = [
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
        bundling_tasks.codesigning_dossier(
            actions = actions,
            additional_contents_dossier_providers = {
                target[AppleEmbeddedCodesigningDossierInfo]: relative_path
                for target, relative_path in ctx.attr.additional_contents.items()
                if AppleEmbeddedCodesigningDossierInfo in target
            },
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = location_enum.plugin,
            bundle_name = bundle_name,
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                ctx.attr.additional_contents.keys(),
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                ctx.attr.additional_contents.keys(),
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            plugins = [archive],
        ),
        bundling_tasks.macos_additional_contents(
            additional_contents = ctx.attr.additional_contents,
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
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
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
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if provisioning_profile:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                extension = "provisionprofile",
                location = location_enum.content,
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

    return [
        DefaultInfo(
            files = bundler_result.output_files,
        ),
        new_macosbundlebundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers

def _macos_framework_impl(ctx):
    """Implementation of macos_framework."""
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
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    resource_deps = ctx.attr.deps + ctx.attr.resources
    debug_dependencies = ctx.attr.frameworks + resource_deps
    signed_frameworks = []
    if codesigning_support.should_mark_framework_signed(
        build_settings = apple_xplat_toolchain_info.build_settings,
        cc_configured_features = cc_configured_features,
        platform_prerequisites = platform_prerequisites,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
    ):
        signed_frameworks = [
            bundle_name + rule_descriptor.bundle_extension,
        ]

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
        entitlements = None,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = [
            "-install_name",
            "@rpath/{name}{extension}/Versions/A/{name}".format(
                extension = bundle_extension,
                name = bundle_name,
            ),
        ],
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)
    linking_contexts = [output.linking_context for output in link_result.outputs]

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
                ctx.attr.frameworks,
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
            apple_platform_infos = targets.providers(cc_toolchain_forwarder, ApplePlatformInfo),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = ctx.attr.frameworks,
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
            framework_bundle_infos = targets.providers(ctx.attr.frameworks, AppleBundleInfo),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(resource_deps, AppleResourceValidationInfo),
            rule_label = label,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(debug_dependencies, AppleDsymBundleInfo),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(debug_dependencies, AppleLinkmapInfo),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            embeddable_providers = targets.providers(ctx.attr.frameworks, AppleEmbeddableInfo),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
            frameworks = [archive_for_embedding],
            signed_frameworks = depset(signed_frameworks),
        ),
        bundling_tasks.framework_provider(
            actions = actions,
            binary_artifact = binary_artifact,
            cc_configured_features = cc_configured_features,
            cc_linking_contexts = linking_contexts,
            cc_toolchain = cc_toolchain_forwarder.values()[0][cc_common.CcToolchainInfo],
            rule_label = label,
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
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
            top_level_infoplists = top_level_infoplists,
            top_level_resources = top_level_resources,
            version = ctx.attr.version,
            version_keys_required = False,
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
            swift_dylibs_providers = targets.providers(ctx.attr.frameworks, AppleSwiftDylibsInfo),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundling_tasks = pending_bundling_tasks,
        cc_configured_features = cc_configured_features,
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

    return [
        DefaultInfo(files = bundler_result.output_files),
        new_appleframeworkbundleinfo(),
        new_macosframeworkbundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers + link_result.providers

def _macos_extension_impl(ctx):
    """Implementation of macos_extension."""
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
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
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
    debug_dependencies = ctx.attr.additional_contents.keys() + ctx.attr.frameworks
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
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

    archive = outputs.archive(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        predeclared_outputs = predeclared_outputs,
    )

    bundle_location = ""
    embedded_bundles_args = {}
    if rule_descriptor.product_type == apple_product_type.app_extension:
        bundle_location = location_enum.plugin
        embedded_bundles_args["plugins"] = [archive]
    elif rule_descriptor.product_type == apple_product_type.extensionkit_extension:
        bundle_location = location_enum.extension
        embedded_bundles_args["extensions"] = [archive]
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
    pending_bundling_tasks = [
        bundling_tasks.app_intents_metadata_bundle(
            actions = actions,
            additional_contents_app_intents_providers = targets.providers(
                [
                    target
                    for target in ctx.attr.additional_contents.keys()
                    if MacosApplicationBundleInfo not in target
                ],
                AppIntentsBundleInfo,
            ),
            app_intents_providers = targets.providers(
                ctx.split_attr.deps,
                AppIntentsInfo,
                first_split_only = True,
            ),
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_id = bundle_id,
            cc_toolchain_providers = targets.providers(
                ctx.split_attr._cc_toolchain_forwarder,
                cc_common.CcToolchainInfo,
            ),
            embedded_bundle_app_intents_providers = targets.providers(
                ctx.attr.frameworks,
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
            apple_platform_infos = targets.providers(cc_toolchain_forwarder, ApplePlatformInfo),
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
            framework_bundle_infos = targets.providers(ctx.attr.frameworks, AppleBundleInfo),
            platform_prerequisites = platform_prerequisites,
            product_type = rule_descriptor.product_type,
            resource_validation_infos = targets.providers(resource_deps, AppleResourceValidationInfo),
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
        bundling_tasks.codesigning_dossier(
            actions = actions,
            additional_contents_dossier_providers = {
                target[AppleEmbeddedCodesigningDossierInfo]: relative_path
                for target, relative_path in ctx.attr.additional_contents.items()
                if AppleEmbeddedCodesigningDossierInfo in target
            },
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
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(debug_dependencies, AppleDsymBundleInfo),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(debug_dependencies, AppleLinkmapInfo),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            embeddable_providers = targets.providers(ctx.attr.frameworks, AppleEmbeddableInfo),
            embedded_framework_providers = targets.providers(
                resource_deps,
                AppleEmbeddedFrameworkBundleInfo,
            ),
            **embedded_bundles_args
        ),
        bundling_tasks.macos_additional_contents(
            additional_contents = ctx.attr.additional_contents,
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
                targets.providers(resource_deps, AppleResourceInfo) +
                extra_resource_providers
            ),
            resource_providers_to_avoid = targets.providers(
                ctx.attr.frameworks,
                AppleResourceInfo,
            ),
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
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
            swift_dylibs_providers = targets.providers(ctx.attr.frameworks, AppleSwiftDylibsInfo),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if provisioning_profile:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                extension = "provisionprofile",
                location = location_enum.content,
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
        new_macosextensionbundleinfo(),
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

def _macos_xpc_service_impl(ctx):
    """Implementation of macos_xpc_service."""
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.xpc_service,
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
        device_families = rule_descriptor.allowed_device_families,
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

    archive = outputs.archive(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        predeclared_outputs = predeclared_outputs,
    )

    pending_bundling_tasks = [
        bundling_tasks.apple_bundle_info(
            actions = actions,
            apple_platform_infos = targets.providers(cc_toolchain_forwarder, ApplePlatformInfo),
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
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
        bundling_tasks.codesigning_dossier(
            actions = actions,
            additional_contents_dossier_providers = {
                target[AppleEmbeddedCodesigningDossierInfo]: relative_path
                for target, relative_path in ctx.attr.additional_contents.items()
                if AppleEmbeddedCodesigningDossierInfo in target
            },
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_location = location_enum.xpc_service,
            bundle_name = bundle_name,
            entitlements = entitlements,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            predeclared_outputs = predeclared_outputs,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        ),
        bundling_tasks.debug_symbols(
            actions = actions,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            dsym_bundle_providers = targets.providers(
                ctx.attr.additional_contents.keys(),
                AppleDsymBundleInfo,
            ),
            dsym_outputs = debug_outputs.dsym_outputs,
            linkmap_info_providers = targets.providers(
                ctx.attr.additional_contents.keys(),
                AppleLinkmapInfo,
            ),
            linkmaps = debug_outputs.linkmaps,
            platform_prerequisites = platform_prerequisites,
        ),
        bundling_tasks.embedded_bundles(
            build_settings = apple_xplat_toolchain_info.build_settings,
            xpc_services = [archive],
        ),
        bundling_tasks.macos_additional_contents(
            additional_contents = ctx.attr.additional_contents,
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
            rule_descriptor = rule_descriptor,
            rule_label = label,
            runfiles_providers = targets.providers(resource_deps, AppleRunfilesInfo),
            top_level_infoplists = top_level_infoplists,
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
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if provisioning_profile:
        pending_bundling_tasks.append(
            bundling_tasks.provisioning_profile(
                actions = actions,
                extension = "provisionprofile",
                location = location_enum.content,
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
        new_macosxpcservicebundleinfo(),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers

def _macos_command_line_application_impl(ctx):
    """Implementation of the macos_command_line_application rule."""
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.tool,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = None,  # macos_command_line_application doesn't support this override.
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    bundle_id = ""
    if ctx.attr.bundle_id or ctx.attr.shared_capabilities:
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
    infoplists = ctx.files.infoplists
    label = ctx.label
    launchdplists = ctx.files.launchdplists
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    version = ctx.attr.version

    extra_link_inputs = []
    extra_linkopts = []

    has_embedded_infoplist = bool(bundle_id or infoplists or version)
    if has_embedded_infoplist:
        merged_infoplist = intermediates.file(
            actions = actions,
            target_name = label.name,
            output_discriminator = None,
            file_name = "Info.plist",
        )

        resource_actions.merge_root_infoplists(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            include_executable_name = False,
            input_plists = infoplists,
            mac_exec_group = mac_exec_group,
            output_pkginfo = None,
            output_plist = merged_infoplist,
            platform_prerequisites = platform_prerequisites,
            resource_locales = None,
            rule_descriptor = rule_descriptor,
            rule_label = label,
            version = version,
            xplat_exec_group = xplat_exec_group,
        )

        extra_link_inputs.append(merged_infoplist)
        extra_linkopts.append(
            "-Wl,-sectcreate,{segment},{section},{file}".format(
                segment = "__TEXT",
                section = "__info_plist",
                file = merged_infoplist.path,
            ),
        )

    if launchdplists:
        merged_launchdplist = intermediates.file(
            actions = actions,
            target_name = label.name,
            output_discriminator = None,
            file_name = "Launchd.plist",
        )

        resource_actions.merge_resource_infoplists(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_name_with_extension = bundle_name + bundle_extension,
            input_files = launchdplists,
            mac_exec_group = mac_exec_group,
            output_plist = merged_launchdplist,
            platform_prerequisites = platform_prerequisites,
            rule_label = label,
            xplat_exec_group = xplat_exec_group,
        )

        extra_link_inputs.append(merged_launchdplist)
        extra_linkopts.append(
            "-Wl,-sectcreate,{segment},{section},{file}".format(
                segment = "__TEXT",
                section = "__launchd_plist",
                file = merged_launchdplist.path,
            ),
        )

    entitlements = None
    if bundle_id:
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
    elif ctx.attr.secure_features:
        fail("secure_features require a bundle ID to be set to apply required entitlements.")
    else:
        secure_features_support.validate_secure_features_support(
            cc_configured_features = cc_configured_features,
            cc_toolchain_forwarder = cc_toolchain_forwarder,
            rule_label = label,
            secure_features = ctx.attr.secure_features,
            supports_entitlements = True,
            xcode_version_config = platform_prerequisites.xcode_version_config,
        )

    disable_legacy_signing = "disable_legacy_signing" in cc_configured_features.enabled_features
    force_adhoc_signing = (
        not apple_xplat_toolchain_info.build_settings.force_codesigningtool_on_mac and
        not provisioning_profile
    )

    # Unprovisioned, unentitled standalone macOS binaries without an embedded __TEXT,__info_plist
    # section are ad-hoc signed directly during linking rather than in a follow-up SignBinary
    # action. Unprovisioned binaries with an embedded Info.plist or entitlements still run
    # SignBinary via adhoc_sign so CodeDirectory special slot -1 (Info.plist) and entitlements are
    # bound deterministically on xplat even when signing_certificate_name is set globally.
    use_linker_signing = (
        not disable_legacy_signing and
        force_adhoc_signing and
        not entitlements and
        not has_embedded_infoplist
    )
    skip_sign_binary = disable_legacy_signing or use_linker_signing

    # Link per-architecture binaries with basename `paths.basename(label.name)` (rather than
    # `<name>_bin`) so both link-time ad-hoc signing and post-link stripping (`llvm-strip`/`strip`,
    # which re-sign using the output basename) preserve `label.name` as the CodeDirectory
    # identifier.
    binary_basename = paths.basename(label.name)
    link_variables_extension = {}
    if use_linker_signing:
        extra_linkopts.append("-Wl,-adhoc_codesign")

    link_result = linking_support.register_binary_linking_action(
        ctx,
        binary_basename = binary_basename,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        entitlements = entitlements,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_link_inputs = extra_link_inputs,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
        variables_extension = link_variables_extension,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)
    linking_contexts = [output.linking_context for output in link_result.outputs]

    debug_outputs_bundling_task = bundling_tasks.debug_symbols(
        actions = actions,
        binary_basename = binary_basename,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        dsym_outputs = debug_outputs.dsym_outputs,
        linkmaps = debug_outputs.linkmaps,
        platform_prerequisites = platform_prerequisites,
    )
    codesigning_dossier_bundling_task = bundling_tasks.codesigning_dossier(
        actions = actions,
        allow_combined_zip_output = False,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_location = location_enum.binary,
        bundle_name = bundle_name,
        entitlements = entitlements,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )
    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundle_post_process_and_sign = False,
        bundling_tasks = [debug_outputs_bundling_task, codesigning_dossier_bundling_task],
        cc_configured_features = cc_configured_features,
        entitlements = None,  # Signing with entitlements in a separate action.
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )
    output_file = actions.declare_file(label.name)
    if not skip_sign_binary:
        codesigning_support.sign_binary_action(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            entitlements = entitlements,
            force_adhoc_signing = force_adhoc_signing,
            input_binary = binary_artifact,
            mac_exec_group = mac_exec_group,
            output_binary = output_file,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            xplat_exec_group = xplat_exec_group,
        )
    else:
        # Copy the binary rather than using actions.symlink: downstream consumers (such as bundles
        # embedding this executable) do not always resolve symlinks, and a symlink inside a bundle
        # will not suffice.
        args = actions.args()
        args.add(binary_artifact)
        args.add(output_file)
        actions.run_shell(
            inputs = [binary_artifact],
            outputs = [output_file],
            command = "cp -f \"$1\" \"$2\"",
            arguments = [args],
            env = shared_environment.default_env,
            mnemonic = "CopyBinary",
            progress_message = "Copying binary",
        )

    runfiles = []
    if clang_rt_dylibs.should_package_clang_runtime(cc_configured_features = cc_configured_features):
        runfiles = clang_rt_dylibs.get_from_toolchains(
            targets.providers(cc_toolchain_forwarder, cc_common.CcToolchainInfo),
        )

    dsyms = outputs.dsyms(
        bundler_result = bundler_result,
    )

    return [
        new_applebinaryinfo(
            archs = sorted([
                x[ApplePlatformInfo].target_arch
                for x in cc_toolchain_forwarder.values()
            ]),
            binary = output_file,
            bundle_id = bundle_id,
            platform_type = platform_prerequisites.platform_type,
            product_type = rule_descriptor.product_type,
            target_environment = platform_prerequisites.target_environment,
        ),
        DefaultInfo(
            executable = output_file,
            files = depset(transitive = [
                depset([output_file]),
                bundler_result.output_files,
            ]),
            runfiles = ctx.runfiles(
                files = runfiles,
                transitive_files = dsyms,
            ),
        ),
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

def _macos_dylib_impl(ctx):
    """Implementation of the macos_dylib rule."""
    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = apple_product_type.dylib,
    )

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = None,  # macos_dylib doesn't support this override.
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
        extra_requested_features = ["link_dylib"],
    )
    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        device_families = rule_descriptor.allowed_device_families,
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    predeclared_outputs = ctx.outputs
    provisioning_profile = ctx.file.provisioning_profile
    secure_features = ctx.attr.secure_features

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        rule_label = label,
        secure_features = secure_features,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    extra_link_inputs = []
    extra_linkopts = []

    disable_legacy_signing = "disable_legacy_signing" in cc_configured_features.enabled_features
    use_linker_signing = (
        not disable_legacy_signing and
        not apple_xplat_toolchain_info.build_settings.force_codesigningtool_on_mac and
        not provisioning_profile
    )
    skip_sign_binary = disable_legacy_signing or use_linker_signing

    # Link per-architecture dylibs with basename `paths.basename(label.name)` (rather than
    # `<name>_bin`) so both link-time ad-hoc signing and post-link stripping (`llvm-strip`/`strip`,
    # which re-sign using the output basename) preserve `label.name` as the CodeDirectory
    # identifier.
    binary_basename = paths.basename(label.name)
    link_variables_extension = {}
    if use_linker_signing:
        # Unprovisioned standalone macOS dylibs have no entitlements and are ad-hoc signed directly
        # during linking rather than in a follow-up SignBinary action, avoiding redundant Mac
        # codesign runs when signing_certificate_name is set globally.
        extra_linkopts.append("-Wl,-adhoc_codesign")

    link_result = linking_support.register_binary_linking_action(
        ctx,
        binary_basename = binary_basename,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        # dylibs do not need entitlements, as the entitlements are instead declared by the
        # executable that loads the dylib.
        entitlements = None,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_link_inputs = extra_link_inputs,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
        variables_extension = link_variables_extension,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)

    debug_outputs_bundling_task = bundling_tasks.debug_symbols(
        actions = actions,
        binary_basename = binary_basename,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        dsym_outputs = debug_outputs.dsym_outputs,
        linkmaps = debug_outputs.linkmaps,
        platform_prerequisites = platform_prerequisites,
    )
    codesigning_dossier_bundling_task = bundling_tasks.codesigning_dossier(
        actions = actions,
        allow_combined_zip_output = False,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        # When a dylib is embedded in another bundle, it must go into a "Frameworks" directory, and
        # it must be signed with the parent bundle's provisioning profile. However, we do want to
        # allow for signing the dylib when it is the sole output of a build; bundle_location = None
        # allows for the dossier to be generated but not propagated to the parent bundle.
        bundle_location = None,
        bundle_name = bundle_name,
        # dylibs do not need entitlements, as the entitlements are instead declared by the
        # executable that loads the dylib.
        entitlements = None,
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )

    bundler_result = apple_bundler.process(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        bundle_post_process_and_sign = False,
        bundling_tasks = [debug_outputs_bundling_task, codesigning_dossier_bundling_task],
        cc_configured_features = cc_configured_features,
        entitlements = None,  # Signing with entitlements in a separate action.
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
    )
    output_file = actions.declare_file(label.name + ".dylib")
    if not skip_sign_binary:
        codesigning_support.sign_binary_action(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            entitlements = None,
            input_binary = binary_artifact,
            mac_exec_group = mac_exec_group,
            output_binary = output_file,
            platform_prerequisites = platform_prerequisites,
            provisioning_profile = provisioning_profile,
            rule_descriptor = rule_descriptor,
            xplat_exec_group = xplat_exec_group,
        )
    else:
        # Copy the dylib rather than using actions.symlink: downstream consumers (such as bundles
        # embedding this dylib) do not always resolve symlinks, and a symlink inside a bundle will
        # not suffice.
        args = actions.args()
        args.add(binary_artifact)
        args.add(output_file)
        actions.run_shell(
            inputs = [binary_artifact],
            outputs = [output_file],
            command = "cp -f \"$1\" \"$2\"",
            arguments = [args],
            env = shared_environment.default_env,
            mnemonic = "CopyDylib",
            progress_message = "Copying dylib",
        )

    runfiles = [output_file]
    if clang_rt_dylibs.should_package_clang_runtime(
        cc_configured_features = cc_configured_features,
    ):
        runfiles.extend(
            clang_rt_dylibs.get_from_toolchains(
                targets.providers(cc_toolchain_forwarder, cc_common.CcToolchainInfo),
            ),
        )

    return [
        new_applebinaryinfo(
            archs = sorted([
                x[ApplePlatformInfo].target_arch
                for x in cc_toolchain_forwarder.values()
            ]),
            binary = output_file,
            bundle_id = None,
            platform_type = platform_prerequisites.platform_type,
            product_type = rule_descriptor.product_type,
            target_environment = platform_prerequisites.target_environment,
        ),
        DefaultInfo(
            files = depset(transitive = [
                depset([output_file]),
                bundler_result.output_files,
            ]),
            runfiles = ctx.runfiles(files = runfiles),
        ),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ] + bundler_result.providers + link_result.providers

macos_application = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles a macOS Application.",
    implementation = _macos_application_impl,
    is_executable = True,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(),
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
            allowed_families = rule_attrs.defaults.allowed_families.macos,
            is_mandatory = False,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.ipa_post_processor_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            profile_extension = ".provisionprofile",
        ),
        {
            "additional_contents": attr.label_keyed_string_dict(
                allow_files = True,
                doc = """
Files that should be copied into specific subdirectories of the Contents folder in the bundle. The
keys of this dictionary are labels pointing to single files, filegroups, or targets; the
corresponding value is the name of the subdirectory of Contents where they should be placed.

The relative directory structure of filegroup contents is preserved when they are copied into the
desired Contents subdirectory.
""",
            ),
            "extensions": attr.label_list(
                providers = [
                    [AppleBundleInfo, MacosExtensionBundleInfo],
                ],
                doc = "A list of macOS extensions to include in the final application bundle.",
            ),
            "xpc_services": attr.label_list(
                providers = [
                    [AppleBundleInfo, MacosXPCServiceBundleInfo],
                ],
                doc = "A list of macOS XPC Services to include in the final application bundle.",
            ),
            "frameworks": attr.label_list(
                aspects = [framework_provider_aspect],
                providers = [
                    [AppleBundleInfo, MacosFrameworkBundleInfo],
                ],
                doc = "A list of macOS framework bundles to include in the final application bundle.",
            ),
            "_runner_template": attr.label(
                cfg = "exec",
                allow_single_file = True,
                default = Label("@build_bazel_rules_apple//apple/internal/templates:macos_template"),
            ),
        },
    ],
)

macos_bundle = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles a macOS Loadable Bundle.",
    implementation = _macos_bundle_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(),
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
            allowed_families = rule_attrs.defaults.allowed_families.macos,
            is_mandatory = False,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.ipa_post_processor_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
            profile_extension = ".provisionprofile",
        ),
        {
            "additional_contents": attr.label_keyed_string_dict(
                allow_files = True,
                doc = """
Files that should be copied into specific subdirectories of the Contents folder in the bundle. The
keys of this dictionary are labels pointing to single files, filegroups, or targets; the
corresponding value is the name of the subdirectory of Contents where they should be placed.

The relative directory structure of filegroup contents is preserved when they are copied into the
desired Contents subdirectory.
""",
            ),
            "bundle_extension": attr.string(
                doc = """
The extension, without a leading dot, that will be used to name the bundle. If this attribute is not
set, then the extension will be `.bundle`.
""",
            ),
            "bundle_loader": attr.label(
                doc = """
The target representing the executable that will be loading this bundle. Undefined symbols from the
bundle are checked against this execuable during linking as if it were one of the dynamic libraries
the bundle was linked with.
""",
                providers = [AppleExecutableBinaryInfo],
            ),
        },
    ],
)

macos_framework = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles a macOS dynamic framework.",
    implementation = _macos_framework_impl,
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
            allowed_families = rule_attrs.defaults.allowed_families.macos,
            is_mandatory = False,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.ipa_post_processor_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
            profile_extension = ".provisionprofile",
            supports_capabilities = False,
        ),
        {
            "frameworks": attr.label_list(
                providers = [
                    [AppleBundleInfo, MacosFrameworkBundleInfo],
                ],
                doc = "A list of macOS framework bundles to include in the final framework bundle.",
            ),
        },
    ],
)

macos_extension = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles a macOS Application Extension.",
    implementation = _macos_extension_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.app_icon_attrs(),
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
            allowed_families = rule_attrs.defaults.allowed_families.macos,
            is_mandatory = False,
        ),
        rule_attrs.extensionkit_attrs(),
        rule_attrs.infoplist_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            default_bundle_id_suffix = bundle_id_suffix_default.bundle_name,
            profile_extension = ".provisionprofile",
        ),
        {
            "additional_contents": attr.label_keyed_string_dict(
                allow_files = True,
                doc = """
Files that should be copied into specific subdirectories of the Contents folder in the bundle. The
keys of this dictionary are labels pointing to single files, filegroups, or targets; the
corresponding value is the name of the subdirectory of Contents where they should be placed.

The relative directory structure of filegroup contents is preserved when they are copied into the
desired Contents subdirectory.
""",
            ),
            "frameworks": attr.label_list(
                providers = [
                    [AppleBundleInfo, MacosFrameworkBundleInfo],
                ],
                doc = "A list of macOS framework bundles that this target depends on.",
            ),
        },
    ],
)

macos_xpc_service = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds and bundles a macOS XPC Service.",
    implementation = _macos_xpc_service_impl,
    predeclared_outputs = {"archive": "%{name}.zip"},
    attrs = [
        apple_support.platform_constraint_attrs(),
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
            allowed_families = rule_attrs.defaults.allowed_families.macos,
            is_mandatory = False,
        ),
        rule_attrs.infoplist_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            profile_extension = ".provisionprofile",
        ),
        {
            "additional_contents": attr.label_keyed_string_dict(
                allow_files = True,
                doc = """
Files that should be copied into specific subdirectories of the Contents folder in the bundle. The
keys of this dictionary are labels pointing to single files, filegroups, or targets; the
corresponding value is the name of the subdirectory of Contents where they should be placed.

The relative directory structure of filegroup contents is preserved when they are copied into the
desired Contents subdirectory.
""",
            ),
        },
    ],
)

macos_command_line_application = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds a macOS Command Line Application binary.",
    implementation = _macos_command_line_application_impl,
    is_executable = True,
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_bundling_rule = False,
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_tool_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        rule_attrs.signing_attrs(
            profile_extension = ".provisionprofile",
        ),
        {
            "infoplists": attr.label_list(
                allow_files = [".plist"],
                doc = """
A list of .plist files that will be merged to form the Info.plist that represents the application
and is embedded into the binary. Please see
[Info.plist Handling](https://github.com/bazelbuild/rules_apple/blob/master/doc/common_info.md#infoplist-handling)
for what is supported.
""",
            ),
            "launchdplists": attr.label_list(
                allow_files = [".plist"],
                doc = """
A list of system wide and per-user daemon/agent configuration files, as specified by the launch
plist manual that can be found via `man launchd.plist`. These are XML files that can be loaded into
launchd with launchctl, and are required of command line applications that are intended to be used
as launch daemons and agents on macOS. All `launchd.plist`s referenced by this attribute will be
merged into a single plist and written directly into the `__TEXT`,`__launchd_plist` section of the
linked binary.
""",
            ),
            "version": attr.label(
                providers = [[AppleBundleVersionInfo]],
                doc = """
An `apple_bundle_version` target that represents the version for this target. See
[`apple_bundle_version`](https://github.com/bazelbuild/rules_apple/blob/master/doc/rules-general.md?cl=head#apple_bundle_version).
""",
            ),
        },
    ],
)

macos_dylib = rule_factory.create_apple_rule(
    cfg = transition_support.apple_rule_transition,
    doc = "Builds a macOS dynamic library.",
    implementation = _macos_dylib_impl,
    attrs = [
        apple_support.platform_constraint_attrs(),
        rule_attrs.binary_linking_attrs(
            deps_cfg = transition_support.apple_platform_split_transition,
            extra_deps_aspects = [
                apple_resource_aspect,
                framework_provider_aspect,
            ],
            is_bundling_rule = False,
            is_test_supporting_rule = False,
        ),
        rule_attrs.common_tool_attrs(),
        rule_attrs.platform_attrs(
            add_environment_plist = True,
            platform_type = "macos",
        ),
        {
            "provisioning_profile": attr.label(
                allow_single_file = [".provisionprofile"],
                doc = """
The provisioning profile (`.provisionprofile` file) to use when creating the bundle. This value is
optional for simulator builds as the simulator doesn't fully enforce entitlements, but is
required for device builds.
""",
            ),
            "secure_features": attr.string_list(
                doc = """
A list of strings representing Apple Enhanced Security crosstool features that should be enabled for
this target. Including `"apple.enable_enhanced_security"` is required when building for `arm64e`.
""",
            ),
        },
    ],
)
