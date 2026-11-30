# Copyright 2023 The Bazel Authors. All rights reserved.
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

"""Partial implementation for processing AppIntents metadata bundle."""

load("@bazel_skylib//lib:partial.bzl", "partial")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("//apple/internal:outputs.bzl", "outputs")
load("//apple/internal:processor.bzl", "processor")
load("//apple/internal:skills_bundle_support.bzl", "skills_bundle_support")
load(
    "//apple/internal/providers:app_intents_info.bzl",
    "AppIntentsBundleInfo",
    "AppIntentsInfo",
)
load(
    "//apple/internal/resource_actions:app_intents.bzl",
    "generate_app_intents_metadata_bundle",
    "generate_app_intents_nl_training_assets",
)
load("//apple/internal/resource_actions:skills_bundle.bzl", "generate_skills_bundle")

_APP_INTENTS_HINT_TARGET = "@build_bazel_rules_apple//apple/hints:app_intents_hint"
_SHARED_LIBRARY_APP_INTENTS_HINT_TARGET = "@build_bazel_rules_apple//apple/hints:shared_library_app_intents_hint"

def _app_intents_nl_training_partial_impl(
        *,
        actions,
        bundle_id,
        label,
        mac_exec_group,
        metadata_bundle,
        nl_training_tool,
        partial_outputs,
        platform_prerequisites):
    """Implementation of the App Shortcuts Flexible Matching partial.

    It consumes the training inputs explicitly exported by resource processing.
    """
    infoplist = outputs.infoplist(
        actions = actions,
        label_name = label.name,
        output_discriminator = None,
    )
    lproj_dirs = {}
    lproj_files = []
    resource_trees = []
    for partial_output in partial_outputs:
        training_resources = getattr(partial_output, "app_intents_resources", None)
        if training_resources:
            for lproj_dir in training_resources.lproj_dirs:
                lproj_dirs[lproj_dir] = None
            lproj_files.extend(training_resources.lproj_files)
            resource_trees.extend(training_resources.resource_trees)

    assets = generate_app_intents_nl_training_assets(
        actions = actions,
        apple_fragment = platform_prerequisites.apple_fragment,
        bundle_id = bundle_id,
        infoplist = infoplist,
        label = label,
        lproj_dirs = lproj_dirs.keys(),
        lproj_files = lproj_files,
        mac_exec_group = mac_exec_group,
        metadata_bundle = metadata_bundle,
        nl_training_tool = nl_training_tool,
        resource_trees = resource_trees,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    return struct(
        bundle_files = [(processor.location.resource, None, depset(direct = [assets]))],
    )

def _find_exclusively_owned_metadata_bundle_inputs(*, app_intents_infos, framework_owners, label):
    """Returns shared inputs in dependency order, followed by the host's single main input."""
    all_inputs = depset(
        transitive = [info.metadata_bundle_inputs for info in app_intents_infos],
        order = "postorder",
    )
    inputs_by_owner = {}
    for entry in all_inputs.to_list():
        if entry.owner in framework_owners:
            continue

        # A target reached through both app_intents and deps can carry shared metadata or
        # direct module dependencies from its hint. Keep that entry in dependency order.
        if entry.owner in inputs_by_owner:
            if not (entry.is_static_metadata or entry.direct_app_intents_modules):
                continue
            inputs_by_owner.pop(entry.owner)
        inputs_by_owner[entry.owner] = entry
    main_inputs = []
    static_inputs = []
    for entry in inputs_by_owner.values():
        if entry.is_static_metadata:
            static_inputs.append(entry)
        else:
            main_inputs.append(entry)

    if not main_inputs and not static_inputs:
        fail("""
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but only found {number_of_inputs} targets defining App Intents owned by \
frameworks.

App Intents bundles were defined by the following framework-referenced targets:
- {bundle_owners}

Please ensure that one "swift_library" target is marked as providing App Intents metadata \
exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target}.
""".format(
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            bundle_owners = "\n- ".join(framework_owners),
            label = str(label),
            number_of_inputs = len(framework_owners),
        ))

    if not main_inputs:
        fail("""
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but only found {number_of_inputs} targets defining App Intents owned by \
shared libraries.

Shared library App Intents were defined by the following targets:
- {shared_library_metadata_owners}

Please ensure that one "swift_library" target is marked as providing App Intents metadata \
exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target} to indicate that it is the main target for App Intents.

Add shared libraries marked with {shared_library_app_intents_hint_target} to that target's "deps".
Reference these libraries directly without using AppIntentsPackage APIs.
""".format(
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            shared_library_metadata_owners = "\n- ".join([entry.owner for entry in static_inputs]),
            label = str(label),
            number_of_inputs = len(static_inputs),
            shared_library_app_intents_hint_target = _SHARED_LIBRARY_APP_INTENTS_HINT_TARGET,
        ))

    if len(main_inputs) != 1:
        fail("""
Error: Expected only one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but found {number_of_inputs} targets defining App Intents instead.

App Intents bundles were defined by the following targets:
- {bundle_owners}

Please ensure that only a single "swift_library" target is marked as providing App Intents \
metadata exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target}.

App Intents can also be shared via AppIntentsPackage APIs from a dynamic framework to apps, \
extensions and other frameworks in Xcode 16+. Please refer to the Apple App Intents documentation \
for more information: https://developer.apple.com/documentation/appintents/appintentspackage

Shared swift_library targets can provide App Intents without declaring an AppIntentsPackage.
Mark them with the "{shared_library_app_intents_hint_target}" aspect hint.
""".format(
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            bundle_owners = "\n- ".join([x.owner for x in main_inputs]),
            label = str(label),
            number_of_inputs = len(main_inputs),
            shared_library_app_intents_hint_target = _SHARED_LIBRARY_APP_INTENTS_HINT_TARGET,
        ))

    return static_inputs + main_inputs

def _app_intents_metadata_bundle_partial_impl(
        *,
        actions,
        bundle_id,
        mac_exec_group,
        cc_toolchains,
        additional_contents,
        app_intents,
        deps,
        embedded_bundles,
        frameworks,
        flexible_matching,
        label,
        nl_training_tool,
        platform_prerequisites,
        json_tool):
    """Implementation of the AppIntents metadata bundle partial."""

    # Mirroring Xcode 15+ behavior, the metadata tool only looks at the first split for a given arch
    # rather than every possible set of source files and inputs. Oddly, this only applies to the
    # swift source files and the swiftconstvalues files; the triples and other files do cover all
    # available archs.
    first_cc_toolchain_key = cc_toolchains.keys()[0]
    app_intents_infos = [
        target[AppIntentsInfo]
        for target in app_intents.get(first_cc_toolchain_key, [])
    ] + [
        target[AppIntentsInfo]
        for target in deps.get(first_cc_toolchain_key, [])
        if AppIntentsInfo in target
    ]
    embedded_metadata = depset(
        transitive = [
            target[AppIntentsBundleInfo].owned_metadata_bundles
            for target in embedded_bundles
            if AppIntentsBundleInfo in target
        ],
        order = "postorder",
    )
    metadata_bundle_inputs = _find_exclusively_owned_metadata_bundle_inputs(
        app_intents_infos = app_intents_infos,
        label = label,
        framework_owners = {
            entry.owner: True
            for framework in frameworks
            if AppIntentsBundleInfo in framework
            for entry in framework[AppIntentsBundleInfo].owned_metadata_bundles.to_list()
        },
    ) if app_intents_infos else []
    reachable_inputs = skills_bundle_support.collect_reachable_metadata_bundle_inputs(
        main_metadata_bundle_input = metadata_bundle_inputs[-1],
        static_metadata_bundle_inputs = metadata_bundle_inputs[:-1],
    ) if metadata_bundle_inputs else []
    result = skills_bundle_support.dedup_and_validate_skills(
        label = label,
        skills = depset(transitive = [entry.skills for entry in reachable_inputs]).to_list(),
    )
    if result.error:
        fail(result.error)
    own_skills = result.skills
    platform_error = skills_bundle_support.validate_platform_for_skills(
        label = label,
        own_skills = own_skills,
        platform_type = str(platform_prerequisites.platform_type),
    )
    if platform_error:
        fail(platform_error)

    embedded_skills = depset(transitive = [
        target[AppIntentsBundleInfo].owned_skills
        for target in embedded_bundles + additional_contents
        if AppIntentsBundleInfo in target
    ])
    collision = skills_bundle_support.validate_cross_bundle_skills(
        embedded_owned_skills = embedded_skills.to_list(),
        label = label,
        own_skills = own_skills,
    )
    if collision:
        fail(collision)
    if not app_intents_infos:
        if embedded_metadata or embedded_skills:
            return struct(providers = [AppIntentsBundleInfo(
                owned_metadata_bundles = embedded_metadata,
                owned_skills = embedded_skills,
            )])
        return struct()
    version_error = skills_bundle_support.validate_xcode_version_for_skills(
        label = label,
        own_skills = own_skills,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )
    if version_error:
        fail(version_error)

    target_triples = [
        cc_toolchain[cc_common.CcToolchainInfo].target_gnu_system_name
        for cc_toolchain in cc_toolchains.values()
    ]

    # Dependencies precede their consumers. Each module reads its direct static
    # dependencies; only the final module's bundle is packaged.
    metadata_outputs = []
    outputs_by_module = {}
    for entry in metadata_bundle_inputs:
        output = generate_app_intents_metadata_bundle(
            actions = actions,
            apple_fragment = platform_prerequisites.apple_fragment,
            bundle_id = bundle_id,
            constvalues_files = entry.swiftconstvalues_files,
            direct_app_intents_modules = [
                outputs_by_module[name]
                for name in entry.direct_app_intents_modules
                if name in outputs_by_module
            ],
            embedded_metadata_bundles = embedded_metadata,
            intents_module_name = entry.module_name,
            label = label,
            mac_exec_group = mac_exec_group,
            main_bundle_output = not entry.is_static_metadata,
            owner = entry.owner,
            platform_prerequisites = platform_prerequisites,
            source_files = entry.swift_source_files,
            target_triples = target_triples,
            xcode_version_config = platform_prerequisites.xcode_version_config,
            json_tool = json_tool,
        )
        metadata_outputs.append(output)
        outputs_by_module[entry.module_name] = output
    metadata_bundle_output = metadata_outputs[-1]

    bundle_location = processor.location.bundle
    if str(platform_prerequisites.platform_type) == "macos":
        bundle_location = processor.location.resource

    # appintentsnltrainingprocessor ships with Xcode 15 and later.
    deferred_partial = None
    xcode_version = platform_prerequisites.xcode_version_config.xcode_version()
    if (flexible_matching and bundle_id and
        xcode_version >= apple_common.dotted_version("15.0")):
        deferred_partial = partial.make(
            _app_intents_nl_training_partial_impl,
            actions = actions,
            bundle_id = bundle_id,
            label = label,
            mac_exec_group = mac_exec_group,
            metadata_bundle = metadata_bundle_output.bundle,
            nl_training_tool = nl_training_tool,
            platform_prerequisites = platform_prerequisites,
        )

    metadata_files = [metadata_bundle_output.bundle]
    if own_skills:
        metadata_files.append(generate_skills_bundle(
            actions = actions,
            label = label,
            mac_exec_group = mac_exec_group,
            platform_prerequisites = platform_prerequisites,
            skills = own_skills,
        ))
    return struct(
        providers = [AppIntentsBundleInfo(
            owned_metadata_bundles = depset(
                direct = metadata_outputs,
                transitive = [embedded_metadata],
                order = "postorder",
            ),
            owned_skills = depset(
                direct = [
                    struct(bundle_label = str(label), name = skill.name, short_path = skill.file.short_path)
                    for skill in own_skills
                ],
                transitive = [embedded_skills],
            ),
        )],
        bundle_files = [(
            bundle_location,
            "Metadata.appintents",
            depset(direct = metadata_files),
        )],
        deferred_partial = deferred_partial,
    )

def app_intents_metadata_bundle_partial(
        *,
        actions,
        bundle_id,
        mac_exec_group,
        cc_toolchains,
        additional_contents = [],
        app_intents = {},
        deps = {},
        embedded_bundles,
        frameworks = [],
        flexible_matching = False,
        label,
        nl_training_tool = None,
        platform_prerequisites,
        json_tool):
    """Constructor for the AppIntents metadata bundle processing partial.

    This partial generates the Metadata.appintents bundle required for AppIntents functionality.
    When `flexible_matching` is True, it also generates the App Shortcuts Flexible Matching assets
    after the other partials run, since those assets depend on the merged Info.plist and the
    localized resources.

    Args:
        actions: The actions provider from ctx.actions.
        bundle_id: The bundle ID of the target.
        mac_exec_group: The execution group for Mac tools.
        cc_toolchains: Dictionary of CcToolchainInfo and ApplePlatformInfo providers under a split
            transition to relay target platform information.
        additional_contents: Non-application macOS bundles to check for duplicate skill names.
        app_intents: Split app_intents attribute. Each target in the first split must provide AppIntentsInfo.
        deps: Split deps attribute to search for AppIntentsInfo from hinted dependencies.
        embedded_bundles: Targets whose App Intents metadata is available to this bundle.
        frameworks: Frameworks that already own metadata for dependencies of this bundle.
        flexible_matching: Whether to generate the App Shortcuts Flexible Matching assets.
        label: Label of the target being built.
        nl_training_tool: A `files_to_run` for the App Intents NL training tool. Required when
            `flexible_matching` is True.
        platform_prerequisites: Struct containing information on the platform being targeted.
        json_tool: A `files_to_run` wrapping Python's `json.tool` module
            (https://docs.python.org/3.5/library/json.html#module-json.tool) for deterministic
            JSON handling.
    Returns:
        A partial that generates the Metadata.appintents bundle.
    """
    return partial.make(
        _app_intents_metadata_bundle_partial_impl,
        actions = actions,
        bundle_id = bundle_id,
        cc_toolchains = cc_toolchains,
        additional_contents = additional_contents,
        app_intents = app_intents,
        deps = deps,
        embedded_bundles = embedded_bundles,
        frameworks = frameworks,
        flexible_matching = flexible_matching,
        label = label,
        mac_exec_group = mac_exec_group,
        nl_training_tool = nl_training_tool,
        platform_prerequisites = platform_prerequisites,
        json_tool = json_tool,
    )
