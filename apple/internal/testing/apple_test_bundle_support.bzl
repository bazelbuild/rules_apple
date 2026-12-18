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

"""Helper methods for implementing the test bundles."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:types.bzl",
    "types",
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
    "bundling_support",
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
    "@build_bazel_rules_apple//apple/internal:linking_support.bzl",
    "linking_support",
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
    "AppleExecutableBinaryInfo",
    "AppleFrameworkImportInfo",
    "AppleLinkmapInfo",
    "AppleResourceInfo",
    "AppleRunfilesInfo",
    "AppleSwiftDylibsInfo",
    "AppleTestInfo",
    "AppleUnloadedFrameworkInfo",
    "new_appleextraoutputsinfo",
    "new_applerunfilesinfo",
    "new_appletestinfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:required_minimum_os.bzl",
    "required_minimum_os",
)
load(
    "@build_bazel_rules_apple//apple/internal:resources.bzl",
    "resources",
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
    "@build_bazel_rules_apple//apple/internal/providers:embeddable_info.bzl",
    "AppleEmbeddableInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embedded_framework_bundle_info.bzl",
    "AppleEmbeddedFrameworkBundleInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/toolchains:apple_toolchains.bzl",
    "apple_toolchain_utils",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:targets.bzl",
    "targets",
)
load(
    "@build_bazel_rules_swift//swift:providers.bzl",
    "SwiftInfo",
)
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

visibility("@build_bazel_rules_apple//apple/...")

# Default test bundle ID for tests that don't have a test host or were not given
# a bundle ID.
_DEFAULT_TEST_BUNDLE_ID = "com.bazelbuild.rulesapple.Tests"

# Suffix given by the test assembler to identify test bundles; these should be stripped from user-
# visible error messaging.
_TEST_BUNDLE_NAME_SUFFIX = ".__internal__.__test_bundle"

# Attributes that `apple_test_info_aspect` propagates along and reads `AppleTestInfo` from.
_APPLE_TEST_INFO_ASPECT_ATTRS = [
    # keep sorted
    "deps",
    "implementation_deps",
]

def _collect_files(rule_attr, attr_names):
    """Collects files from given attr_names (when present) into a depset."""
    transitive_files = []

    for attr_name in attr_names:
        attr_val = getattr(rule_attr, attr_name, None)
        if not attr_val:
            continue
        attr_val_as_list = attr_val if types.is_list(attr_val) else [attr_val]
        transitive_files.extend([f.files for f in attr_val_as_list])

    return depset(transitive = transitive_files)

def _runfiles_parent_dir(ctx, resource):
    """Calculates the bundle parent directory for an apple_runfiles_data file on physical devices."""
    if resource.short_path.startswith("../"):
        rel_path = resource.short_path[3:]
        dirname = paths.dirname(rel_path)
        if dirname:
            return paths.join("runfiles", dirname)
        return "runfiles"

    workspace_name = (
        resource.owner.workspace_name if (resource.owner and resource.owner.workspace_name) else ctx.workspace_name
    )
    dirname = paths.dirname(resource.short_path)
    if dirname:
        return paths.join("runfiles", workspace_name, dirname)
    return paths.join("runfiles", workspace_name)

def _is_swift_target(target):
    """Returns whether a target directly exports a Swift module."""
    if SwiftInfo not in target:
        return False

    # Containing a SwiftInfo provider is insufficient to determine whether a target exports Swift -
    # need check whether it contains at least one Swift direct module.
    for module in target[SwiftInfo].direct_modules:
        if module.swift != None:
            return True

    return False

def _apple_test_info_aspect_impl(target, ctx):
    """See `test_info_aspect` for full documentation."""
    includes = []
    module_maps = []
    swift_modules = []

    # Not all deps (i.e. source files) will have an AppleTestInfo provider. If the
    # dep doesn't, just filter it out.
    test_infos = [
        x[AppleTestInfo]
        for attr_name in _APPLE_TEST_INFO_ASPECT_ATTRS
        for x in getattr(ctx.rule.attr, attr_name, [])
        if AppleTestInfo in x
    ]

    # Collect transitive information from deps.
    for test_info in test_infos:
        includes.append(test_info.includes)
        module_maps.append(test_info.module_maps)
        swift_modules.append(test_info.swift_modules)

    if apple_common.Objc in target:
        objc_provider = target[apple_common.Objc]
        includes.append(objc_provider.strict_include)

    if CcInfo in target:
        cc_info = target[CcInfo]
        includes.append(cc_info.compilation_context.includes)
        includes.append(cc_info.compilation_context.quote_includes)
        includes.append(cc_info.compilation_context.system_includes)

    if _is_swift_target(target):
        all_modules = target[SwiftInfo].transitive_modules.to_list()

        module_swiftmodules = [
            module.swift.swiftmodule
            for module in all_modules
            if module.swift
        ]
        swift_modules.append(depset(module_swiftmodules))

        module_module_maps = [
            module.clang.module_map
            for module in all_modules
            if module.clang and type(module.clang.module_map) == "File"
        ]
        module_maps.append(depset(module_module_maps))

    # Collect sources from the current target. Note that we do not propagate
    # sources transitively as we intentionally only show test sources from the
    # test's first-level of dependencies instead of all transitive dependencies.
    #
    # Group the transitively exported headers into `sources` since we have no
    # need to differentiate between internal headers and transitively exported
    # headers.
    non_arc_sources = _collect_files(ctx.rule.attr, ["non_arc_srcs"])
    sources = _collect_files(ctx.rule.attr, ["srcs", "hdrs", "textual_hdrs"])

    return [new_appletestinfo(
        includes = depset(transitive = includes),
        module_maps = depset(transitive = module_maps),
        non_arc_sources = non_arc_sources,
        sources = sources,
        swift_modules = depset(transitive = swift_modules),
    )]

apple_test_info_aspect = aspect(
    attr_aspects = _APPLE_TEST_INFO_ASPECT_ATTRS,
    doc = """
This aspect walks the dependency graph through the `deps` and `implementation_deps` attributes and
collects sources, transitive includes, transitive module maps, and transitive Swift modules.

This aspect propagates an `AppleTestInfo` provider.
""",
    implementation = _apple_test_info_aspect_impl,
)

def _apple_test_info_provider(deps, test_bundle, test_host):
    """Returns an AppleTestInfo provider by collecting the relevant data from dependencies."""
    dep_labels = []
    swift_infos = []

    transitive_includes = []
    transitive_module_maps = []
    transitive_non_arc_sources = []
    transitive_sources = []
    transitive_swift_modules = []

    for dep in deps:
        dep_labels.append(str(dep.label))

        if SwiftInfo in dep:
            swift_infos.append(dep[SwiftInfo])

        test_info = dep[AppleTestInfo]

        transitive_includes.append(test_info.includes)
        transitive_module_maps.append(test_info.module_maps)
        transitive_non_arc_sources.append(test_info.non_arc_sources)
        transitive_sources.append(test_info.sources)
        transitive_swift_modules.append(test_info.swift_modules)

    # Set module_name only for test targets with a single Swift dependency that
    # contains a single Swift module. This is not used if there are multiple
    # Swift dependencies/modules, as it will not be possible to reduce them into
    # a single Swift module and picking an arbitrary one is fragile.
    module_name = None
    if len(swift_infos) == 1:
        module_names = [x.name for x in swift_infos[0].direct_modules if x.swift]
        if len(module_names) == 1:
            module_name = module_names[0]

    return new_appletestinfo(
        deps = depset(dep_labels),
        includes = depset(transitive = transitive_includes),
        module_maps = depset(transitive = transitive_module_maps),
        module_name = module_name,
        non_arc_sources = depset(transitive = transitive_non_arc_sources),
        sources = depset(transitive = transitive_sources),
        swift_modules = depset(transitive = transitive_swift_modules),
        test_bundle = test_bundle,
        test_host = test_host,
    )

def _computed_test_bundle_id(test_host_bundle_id):
    """Compute a test bundle ID from the test host, or a default if not given."""

    if test_host_bundle_id:
        bundle_id = test_host_bundle_id + "Tests"
    else:
        bundle_id = _DEFAULT_TEST_BUNDLE_ID

    return bundle_id

def _test_host_bundle_id(test_host):
    """Return the bundle ID for the given test host, or None if none was given."""
    if not test_host:
        return None
    test_host_bundle_info = test_host[AppleBundleInfo]
    return test_host_bundle_info.bundle_id

def _validate_test_host_shared_attributes(*, label, platform_prerequisites, test_host):
    """Validates attributes between the test host and test bundle that should be the same."""
    if not test_host:
        return

    test_attribute_mismatch_message = """The test at {test_label} does not support the exact same \
{rule_attribute_name} as its test host at {test_host_label}. These must match for correctness.

- {test_label_name} declares "{rule_attribute_name}" of {test_rule_attribute}

- {test_host_label_name} declares "{rule_attribute_name}" of {test_host_rule_attribute}

Please assign "{rule_attribute_name}" a value of {test_host_rule_attribute} on the BUILD target \
{test_label_name} to match the test host {test_host_label_name}.
"""

    test_host_bundle_info = test_host[AppleBundleInfo]
    test_bundle_label_no_internal = str(label).rsplit(_TEST_BUNDLE_NAME_SUFFIX)[0]
    test_bundle_label_name_no_internal = label.name.rsplit(_TEST_BUNDLE_NAME_SUFFIX)[0]

    if platform_prerequisites.device_families != test_host_bundle_info.device_families:
        fail("\nERROR: " + test_attribute_mismatch_message.format(
            rule_attribute_name = "families",
            test_rule_attribute = platform_prerequisites.device_families,
            test_host_rule_attribute = test_host_bundle_info.device_families,
            test_label = test_bundle_label_no_internal,
            test_label_name = test_bundle_label_name_no_internal,
            test_host_label = str(test_host.label),
            test_host_label_name = test_host.label.name,
        ))

def _apple_test_bundle_impl(*, ctx, product_type):
    """Implementation for bundling XCTest bundles."""

    required_minimum_os.validate(
        cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder,
        minimum_os_version = ctx.attr.minimum_os_version,
        platform_type = ctx.attr.platform_type,
        rule_label = ctx.label,
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )
    for framework in getattr(ctx.attr, "frameworks", []):
        if AppleUnloadedFrameworkInfo in framework:
            test_bundle_label_no_internal = str(ctx.label).rsplit(_TEST_BUNDLE_NAME_SUFFIX)[0]
            fail("""
Error: Target {label} embeds framework {framework_label} in `frameworks`, but {framework_label} sets \
`requires_manual_loading = True`.

Frameworks with `requires_manual_loading = True` skip standalone bundling and may only be passed \
to `ios_application.unloaded_frameworks`.
""".format(
                framework_label = str(framework.label),
                label = test_bundle_label_no_internal,
            ))
    test_host = ctx.attr.test_host
    test_host_bundle_id = _test_host_bundle_id(test_host)

    rule_descriptor = rule_support.rule_descriptor(
        platform_type = ctx.attr.platform_type,
        product_type = product_type,
    )
    bundle_name, bundle_extension = bundling_support.bundle_full_name(
        custom_bundle_name = ctx.attr.bundle_name,
        label_name = ctx.label.name,
        rule_descriptor = rule_descriptor,
    )
    if ctx.attr.base_bundle_id or ctx.attr.bundle_id:
        bundle_id = bundling_support.bundle_full_id(
            base_bundle_id = ctx.attr.base_bundle_id,
            bundle_id = ctx.attr.bundle_id,
            bundle_id_suffix = ctx.attr.bundle_id_suffix,
            bundle_name = bundle_name,
            suffix_default = ctx.attr._bundle_id_suffix_default,
        )
    else:
        bundle_id = _computed_test_bundle_id(test_host_bundle_id)

    if bundle_id == test_host_bundle_id:
        fail("The test bundle's identifier of '" + bundle_id + "' can't be the " +
             "same as the test host's bundle identifier. Please change one of " +
             "them.")

    actions = ctx.actions
    apple_mac_toolchain_info = apple_toolchain_utils.get_mac_toolchain(ctx)
    mac_exec_group = apple_toolchain_utils.get_mac_exec_group()
    apple_xplat_toolchain_info = apple_toolchain_utils.get_xplat_toolchain(ctx)
    xplat_exec_group = apple_toolchain_utils.get_xplat_exec_group()

    cc_toolchain_forwarder = ctx.split_attr._cc_toolchain_forwarder
    label = ctx.label
    platform_prerequisites = platform_support.platform_prerequisites(
        apple_platform_info = platform_support.apple_platform_info_from_rule_ctx(ctx),
        config_vars = ctx.var,
        cpp_fragment = ctx.fragments.cpp,
        # iOS test bundles set `families` as a mandatory attr, other Apple OS test bundles do not
        # have a `families` rule attr.
        device_families = getattr(ctx.attr, "families", rule_descriptor.allowed_device_families),
        explicit_minimum_os = ctx.attr.minimum_os_version,
        uses_swift = swift_support.uses_swift(ctx.attr.deps),
        xcode_version_config = ctx.attr._xcode_config[XcodeVersionInfo],
    )

    # Request `link_bundle` for loadable executable bundles (like `macos_bundle`).
    extra_requested_features = ["link_bundle"]

    cc_configured_features = features_support.cc_configured_features(
        ctx = ctx,
        extra_requested_features = extra_requested_features,
    )

    _validate_test_host_shared_attributes(
        label = label,
        platform_prerequisites = platform_prerequisites,
        test_host = test_host,
    )

    # Check that the requested secure features are supported and enabled for the toolchain.
    secure_features_support.validate_secure_features_support(
        cc_configured_features = cc_configured_features,
        cc_toolchain_forwarder = cc_toolchain_forwarder,
        rule_label = label,
        secure_features = ctx.attr.secure_features,
        xcode_version_config = platform_prerequisites.xcode_version_config,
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
        res_attrs = ["resources"],
        rule_label = ctx.label,
    )

    # For unit tests, only pass the test host as the bundle's loader if it propagates
    # `AppleExecutableBinary`, meaning that it's a binary that *we* built. (For UI tests, the test
    # host is never passed as the bundle loader, because the host application is loaded
    # out-of-process.)
    if (
        rule_descriptor.product_type == apple_product_type.unit_test_bundle and
        test_host and AppleExecutableBinaryInfo in test_host
    ):
        bundle_loader = test_host
    else:
        bundle_loader = None

    extra_linkopts = [
        "-framework",
        "XCTest",
    ]

    link_result = linking_support.register_binary_linking_action(
        ctx,
        avoid_deps = getattr(ctx.attr, "frameworks", []),
        bundle_loader = bundle_loader,
        bundle_name = bundle_name,
        cc_configured_features = cc_configured_features,
        cc_toolchains = cc_toolchain_forwarder,
        # Unit/UI tests do not use entitlements.
        entitlements = None,
        exported_symbols_lists = ctx.files.exported_symbols_lists,
        extra_linkopts = extra_linkopts,
        platform_prerequisites = platform_prerequisites,
        rule_descriptor = rule_descriptor,
        stamp = ctx.attr.stamp,
    )
    binary_artifact = link_result.binary
    debug_outputs = linking_support.debug_outputs_by_architecture(link_result.outputs)

    if hasattr(ctx.attr, "additional_contents"):
        debug_dependencies = ctx.attr.additional_contents.keys()
    else:
        debug_dependencies = []
    if test_host:
        debug_dependencies.append(test_host)

    if hasattr(ctx.attr, "frameworks"):
        targets_to_avoid = list(ctx.attr.frameworks)
    else:
        targets_to_avoid = []
    if bundle_loader:
        targets_to_avoid.append(bundle_loader)

    apple_runfiles_deps = []
    for dep in ctx.attr.deps + getattr(ctx.attr, "frameworks", []):
        if AppleRunfilesInfo in dep and dep not in apple_runfiles_deps:
            apple_runfiles_deps.append(dep)

    if test_host and AppleRunfilesInfo in test_host and test_host not in apple_runfiles_deps:
        apple_runfiles_deps.append(test_host)

    extra_resource_providers = []
    if (
        platform_prerequisites.platform_type != "macos" and
        platform_prerequisites.platform.is_device and
        apple_runfiles_deps
    ):
        runfiles_files = depset(
            transitive = [dep[AppleRunfilesInfo].runfiles.files for dep in apple_runfiles_deps],
        ).to_list()
        if runfiles_files:
            extra_resource_providers.append(
                resources.bucketize_typed(
                    bucket_type = "unprocessed",
                    expect_files = True,
                    owner = str(label),
                    parent_dir_param = lambda *args, **kwargs: _runfiles_parent_dir(
                        ctx,
                        kwargs.get("resource") if "resource" in kwargs else args[0],
                    ),
                    resources = runfiles_files,
                ),
            )

    resource_providers = (
        targets.providers(resource_deps, AppleResourceInfo) +
        extra_resource_providers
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
            coverage_enabled = ctx.configuration.coverage_enabled,
            covered_binaries_targets = (
                getattr(ctx.attr, "frameworks", []) + ([test_host] if test_host else [])
            ),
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
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_name = bundle_name,
            entitlements = None,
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
            bundle_embedded_bundles = True,
            embeddable_providers = targets.providers(
                getattr(ctx.attr, "frameworks", []),
                AppleEmbeddableInfo,
            ),
            embedded_framework_providers = targets.providers(
                targets.target_set(
                    getattr(ctx.attr, "deps", []),
                    getattr(ctx.attr, "resources", []),
                ),
                AppleEmbeddedFrameworkBundleInfo,
            ),
        ),
        bundling_tasks.framework_import(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            cc_configured_features = cc_configured_features,
            framework_import_providers = targets.providers(
                ctx.attr.deps,
                AppleFrameworkImportInfo,
            ),
            framework_import_providers_to_avoid = targets.providers(
                targets_to_avoid,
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
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_extension = bundle_extension,
            bundle_id = bundle_id,
            bundle_name = bundle_name,
            environment_plist = ctx.file._environment_plist,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            resource_locales = ctx.attr.resource_locales,
            resource_providers = resource_providers,
            resource_providers_to_avoid = targets.providers(targets_to_avoid, AppleResourceInfo),
            rule_descriptor = rule_descriptor,
            rule_label = label,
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
            bundle_dylibs = True,
            label_name = label.name,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            swift_dylibs_providers = targets.providers(
                getattr(ctx.attr, "frameworks", []),
                AppleSwiftDylibsInfo,
            ),
            xplat_exec_group = xplat_exec_group,
        ),
    ]

    if platform_prerequisites.platform_type == "macos":
        pending_bundling_tasks.append(
            bundling_tasks.macos_additional_contents(
                additional_contents = ctx.attr.additional_contents,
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
        mac_exec_group = mac_exec_group,
        platform_prerequisites = platform_prerequisites,
        predeclared_outputs = predeclared_outputs,
        process_and_sign_template = apple_mac_toolchain_info.process_and_sign_template,
        provisioning_profile = provisioning_profile,
        rule_descriptor = rule_descriptor,
        rule_label = label,
        xplat_exec_group = xplat_exec_group,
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

    # The Apple bundler outputs has all the extra outputs like dSYM files that we want to
    # propagate, but
    # it also includes the archive artifact. This collects all the files that should be output from
    # the rule (except the archive) so that they're propagated and can be returned by the test
    # target.
    filtered_outputs = [
        x
        for x in bundler_result.output_files.to_list()
        if x != archive
    ]

    providers = bundler_result.providers
    output_files = bundler_result.output_files

    # Symlink the test bundle archive to the output attribute. This is used when having a test such
    # as `ios_unit_test(name = "Foo")` to declare a `:Foo.zip` target.
    actions.symlink(
        target_file = ctx.outputs.archive,
        output = ctx.outputs.test_bundle_output,
    )

    if apple_xplat_toolchain_info.build_settings.use_tree_artifacts_outputs:
        test_runner_bundle_output = archive
    else:
        test_runner_bundle_output = ctx.outputs.test_bundle_output

    # Append the AppleTestBundleInfo provider with pointers to the test and host bundles.
    test_host_archive = None
    if test_host:
        test_host_archive = test_host[AppleBundleInfo].archive

    apple_runfiles = ctx.runfiles(
        transitive_files = dsyms,
    ).merge_all([dep[AppleRunfilesInfo].runfiles for dep in apple_runfiles_deps])

    providers.extend([
        _apple_test_info_provider(
            deps = ctx.attr.deps,
            test_bundle = test_runner_bundle_output,
            test_host = test_host_archive,
        ),
        coverage_common.instrumented_files_info(
            ctx,
            dependency_attributes = ["deps", "test_host"],
        ),
        new_appleextraoutputsinfo(files = depset(filtered_outputs)),
        DefaultInfo(
            files = output_files,
            runfiles = apple_runfiles,
        ),
        new_applerunfilesinfo(
            runfiles = apple_runfiles,
        ),
        OutputGroupInfo(
            **outputs.merge_output_groups(
                link_result.output_groups,
                bundler_result.output_groups,
            )
        ),
    ])

    return providers

apple_test_bundle_support = struct(
    apple_test_bundle_impl = _apple_test_bundle_impl,
)
