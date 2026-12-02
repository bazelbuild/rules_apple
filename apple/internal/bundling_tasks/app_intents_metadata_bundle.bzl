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

"""Bundling Task implementation for processing AppIntents metadata bundle."""

load(
    "@build_bazel_rules_apple//apple/internal:location_enum.bzl",
    "location_enum",
)
load(
    "@build_bazel_rules_apple//apple/internal:skills_bundle_support.bzl",
    "skills_bundle_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:app_intents_info.bzl",
    "AppIntentsBundleInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:app_intents.bzl",
    "generate_app_intents_metadata_bundle",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:skills_bundle.bzl",
    "generate_skills_bundle",
)

visibility("@build_bazel_rules_apple//apple/...")

_APP_INTENTS_HINT_TARGET = "@build_bazel_rules_apple//apple/hints:app_intents_hint"
_APP_INTENTS_HINT_DOCS = "See the aspect hint rule documentation for more information."
_SHARED_LIBRARY_APP_INTENTS_HINT_TARGET = "@build_bazel_rules_apple//apple/hints:shared_library_app_intents_hint"

def _find_exclusively_owned_metadata_bundle_inputs(
        *,
        app_intents_infos,
        label,
        metadata_bundles_to_avoid):
    """Find the expected metadata bundle owned by the current rule that isn't in targets to avoid.

    Args:
        app_intents_infos: A list of AppIntentsInfo providers.
        label: The label of the current rule.
        metadata_bundles_to_avoid: A list of metadata bundles that should be ignored, typically
            because they are owned by frameworks.
    Returns:
        A tuple of:

        *   A single "main" metadata bundle input that is exclusively owned by dependencies of the
            current rule if it exists.

        *   A list of all "static" metadata bundle inputs that were found on the current rule.

        If more than one exclusively owned "main" metadata bundle input was found, or if no
        exclusively owned metadata bundle input was found, a failure is reported to the user.
    """
    main_owned_metadata_bundle_inputs = []
    static_metadata_owned_bundle_inputs = []

    avoid_owners = [x.owner for x in metadata_bundles_to_avoid]

    # Use a transitive depset to remove incoming duplicates.
    metadata_bundle_inputs = depset(
        transitive = [
            app_intents_info.metadata_bundle_inputs
            for app_intents_info in app_intents_infos
        ],
        order = "postorder",
    )

    for metadata_bundle_input in metadata_bundle_inputs.to_list():
        owner = metadata_bundle_input.owner
        if owner in avoid_owners:
            continue
        if metadata_bundle_input.is_static_metadata:
            static_metadata_owned_bundle_inputs.append(metadata_bundle_input)
        else:
            main_owned_metadata_bundle_inputs.append(metadata_bundle_input)

    if (len(main_owned_metadata_bundle_inputs) == 0 and
        len(static_metadata_owned_bundle_inputs) == 0):
        fail("""
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but only found {number_of_inputs} targets defining App Intents owned by \
frameworks.

App Intents bundles were defined by the following framework-referenced targets:
- {bundle_owners}

Please ensure that one "swift_library" target is marked as providing App Intents metadata \
exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target}.

{app_intents_hint_docs}
""".format(
            app_intents_hint_docs = _APP_INTENTS_HINT_DOCS,
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            bundle_owners = "\n- ".join(avoid_owners),
            label = str(label),
            number_of_inputs = len(avoid_owners),
        ))

    if (len(main_owned_metadata_bundle_inputs) == 0 and
        len(static_metadata_owned_bundle_inputs) > 0):
        shared_library_metadata_owners = [x.owner for x in static_metadata_owned_bundle_inputs]
        fail("""
Error: Expected one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but only found {number_of_inputs} targets defining App Intents owned by \
shared libraries.

Shared library App Intents were defined by the following targets:
- {shared_library_metadata_owners}

Please ensure that one "swift_library" target is marked as providing App Intents metadata \
exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target} to indicate that it is the main target for App Intents.

That target should have direct references to all the other App Intents defined by shared libraries \
with {shared_library_app_intents_hint_target} that it depends on via "deps". No AppIntentsPackage \
APIs should be used for these references.

{app_intents_hint_docs}
""".format(
            app_intents_hint_docs = _APP_INTENTS_HINT_DOCS,
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            shared_library_metadata_owners = "\n- ".join(shared_library_metadata_owners),
            label = str(label),
            number_of_inputs = len(static_metadata_owned_bundle_inputs),
            shared_library_app_intents_hint_target = _SHARED_LIBRARY_APP_INTENTS_HINT_TARGET,
        ))

    if len(main_owned_metadata_bundle_inputs) != 1:
        fail("""
Error: Expected only one swift_library defining App Intents exclusive to the given top level Apple \
target at {label}, but found {number_of_inputs} targets defining App Intents instead.

App Intents bundles were defined by the following targets:
- {bundle_owners}

Please ensure that only a single "swift_library" target is marked as providing App Intents \
metadata exclusively to the given top level Apple target via the "aspect_hints" attribute with \
{app_intents_hint_target}.

App Intents can be shared via AppIntentsPackage APIs from a dynamic framework to apps, extensions \
and other frameworks in Xcode 16+. Please refer to the Apple App Intents documentation for more
information: https://developer.apple.com/documentation/appintents/appintentspackage

App Intents can also be shared by individual swift_library targets WITHOUT AppIntentsPackage APIs \
using the {shared_library_app_intents_hint_target} aspect hint.

{app_intents_hint_docs}
""".format(
            app_intents_hint_docs = _APP_INTENTS_HINT_DOCS,
            app_intents_hint_target = _APP_INTENTS_HINT_TARGET,
            bundle_owners = "\n- ".join([x.owner for x in main_owned_metadata_bundle_inputs]),
            label = str(label),
            number_of_inputs = len(main_owned_metadata_bundle_inputs),
            shared_library_app_intents_hint_target = _SHARED_LIBRARY_APP_INTENTS_HINT_TARGET,
        ))

    return main_owned_metadata_bundle_inputs[0], static_metadata_owned_bundle_inputs

def _validate_app_intents_conformances(
        *,
        actions,
        app_intents_infos,
        framework_app_intents_providers,
        label,
        main_metadata_bundle_input,
        static_metadata_bundle_inputs,
        swift_const_values_validation_tool,
        xplat_exec_group):
    """Validates the App Intents conformances via an executable validation action.

    Args:
        actions: The actions object from the rule context.
        app_intents_infos: List of AppIntentsInfo providers from dependencies.
        framework_app_intents_providers: A list of `AppIntentsBundleInfo` providers from framework
            targets that are dependencies of the current target.
        label: The label of the target being built.
        main_metadata_bundle_input: The MetadataBundleInput for the main application bundle.
        static_metadata_bundle_inputs: A list of MetadataBundleInputs for static library bundles.
        swift_const_values_validation_tool: The executable validation tool.
        xplat_exec_group: The execution group for cross-platform validation actions.

    Returns:
        The App Intents conformances validation output file.
    """
    avoid_owners = [
        p.owner
        for x in framework_app_intents_providers
        for p in x.owned_metadata_bundles.to_list()
    ]

    framework_typename_files = set()
    for info in app_intents_infos:
        for input in info.metadata_bundle_inputs.to_list():
            if input.owner in avoid_owners and getattr(input, "framework_typename_file", None):
                framework_typename_files.add(input.framework_typename_file)

    validation_output = actions.declare_file(
        "%s_app_intents_conformances_validation.txt" % label.name,
    )
    validation_args = actions.args()
    validation_args.add("check-conformances")
    validation_args.add("--required-conformance", "AppIntents.AppIntentsPackage")

    for input in static_metadata_bundle_inputs:
        for f in input.swiftconstvalues_files:
            validation_args.add("--static-module-swiftconstvalues", f)

    static_module_names = sorted(set([
        input.module_name
        for input in static_metadata_bundle_inputs
        if input.module_name
    ]))
    validation_args.add_all(static_module_names, before_each = "--static-module-name")

    for f in main_metadata_bundle_input.swiftconstvalues_files:
        validation_args.add("--main-module-swiftconstvalues", f)

    if main_metadata_bundle_input.module_name:
        validation_args.add("--main-module-name", main_metadata_bundle_input.module_name)

    for f in framework_typename_files:
        validation_args.add("--framework-typename-file", f)

    validation_args.add("--output", validation_output)

    inputs = (
        [f for input in static_metadata_bundle_inputs for f in input.swiftconstvalues_files] +
        main_metadata_bundle_input.swiftconstvalues_files +
        list(framework_typename_files)
    )

    actions.run(
        executable = swift_const_values_validation_tool,
        arguments = [validation_args],
        inputs = inputs,
        outputs = [validation_output],
        exec_group = xplat_exec_group,
        mnemonic = "AppIntentsConformanceValidation",
        progress_message = "Validating App Intents conformances for %s" % label,
    )

    return validation_output

def _app_intents_metadata_bundle_bundling_task_impl(
        *,
        actions,
        additional_contents_app_intents_providers,
        app_intents_providers,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_id,
        cc_toolchain_providers,
        embedded_bundle_app_intents_providers,
        framework_app_intents_providers,
        label,
        mac_exec_group,
        output_discriminator,
        platform_prerequisites,
        xplat_exec_group):
    """Implementation of the AppIntents metadata bundle bundling task."""

    owned_embedded_metadata_bundles = [
        x.owned_metadata_bundles
        for x in embedded_bundle_app_intents_providers
    ]
    embedded_owned_skills_depsets = [
        getattr(x, "owned_skills", depset())
        for x in embedded_bundle_app_intents_providers + additional_contents_app_intents_providers
    ]
    embedded_owned_skills = depset(transitive = embedded_owned_skills_depsets)

    if not app_intents_providers:
        # No `app_intents_providers` were set by the rule or any of its transitive deps; validate
        # cross-bundle skill uniqueness across embedded bundles and propagate providers if present.
        embedded_owned_skills_list = embedded_owned_skills.to_list()
        if embedded_owned_skills_list:
            cross_bundle_error = skills_bundle_support.validate_cross_bundle_skills(
                embedded_owned_skills = embedded_owned_skills_list,
                label = label,
                own_skills = [],
            )
            if cross_bundle_error:
                fail(cross_bundle_error)
        if owned_embedded_metadata_bundles or embedded_owned_skills_list:
            return struct(
                providers = [AppIntentsBundleInfo(
                    owned_metadata_bundles = depset(
                        transitive = owned_embedded_metadata_bundles,
                        order = "postorder",
                    ),
                    owned_skills = embedded_owned_skills,
                )],
            )
        return struct()

    # Remove deps found from dependent bundle deps before determining if we have the right number of
    # AppIntentsInfo providers. Reusing the concept of "owners" from resources, where the owner is
    # a String based on the label of the swift_library target that provided the metadata bundle.
    main_metadata_bundle_input, static_metadata_bundle_inputs = (
        _find_exclusively_owned_metadata_bundle_inputs(
            app_intents_infos = app_intents_providers,
            label = label,
            metadata_bundles_to_avoid = [
                p
                for x in framework_app_intents_providers
                for p in x.owned_metadata_bundles.to_list()
            ],
        )
    )

    reachable_inputs = skills_bundle_support.collect_reachable_metadata_bundle_inputs(
        main_metadata_bundle_input = main_metadata_bundle_input,
        static_metadata_bundle_inputs = static_metadata_bundle_inputs,
    )
    raw_own_skills = depset(
        transitive = [
            getattr(bundle_input, "skills", depset())
            for bundle_input in reachable_inputs
        ],
    ).to_list()

    # 1. Intra-bundle skill deduplication and case-insensitive collision check.
    dedup_result = skills_bundle_support.dedup_and_validate_skills(
        label = label,
        skills = raw_own_skills,
    )
    if dedup_result.error:
        fail(dedup_result.error)
    own_skills = dedup_result.skills

    # 2. Platform support check (watchOS and tvOS rejected BEFORE the Xcode version check).
    platform_error = skills_bundle_support.validate_platform_for_skills(
        label = label,
        own_skills = own_skills,
        platform_type = platform_prerequisites.platform_type,
    )
    if platform_error:
        fail(platform_error)

    # 3. Cross-bundle skill uniqueness check (including diamond-embedded framework dedup).
    embedded_owned_skills_list = embedded_owned_skills.to_list()
    if own_skills or embedded_owned_skills_list:
        cross_bundle_error = skills_bundle_support.validate_cross_bundle_skills(
            embedded_owned_skills = embedded_owned_skills_list,
            label = label,
            own_skills = own_skills,
        )
        if cross_bundle_error:
            fail(cross_bundle_error)

    # 4. Xcode 27.3+ version gate (skipped when own_skills is empty).
    xcode_error = skills_bundle_support.validate_xcode_version_for_skills(
        label = label,
        own_skills = own_skills,
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )
    if xcode_error:
        fail(xcode_error)

    validation_outputs = []
    if apple_xplat_toolchain_info.build_settings.validate_app_intents:
        validation_output = _validate_app_intents_conformances(
            actions = actions,
            app_intents_infos = app_intents_providers,
            framework_app_intents_providers = framework_app_intents_providers,
            label = label,
            main_metadata_bundle_input = main_metadata_bundle_input,
            static_metadata_bundle_inputs = static_metadata_bundle_inputs,
            swift_const_values_validation_tool = apple_xplat_toolchain_info.swift_const_values_validation_tool,
            xplat_exec_group = xplat_exec_group,
        )
        validation_outputs.append(validation_output)

    target_triples = [
        cc_toolchain.target_gnu_system_name
        for cc_toolchain in cc_toolchain_providers
    ]

    static_library_metadata_bundle_outputs = []
    for metadata_bundle_input in static_metadata_bundle_inputs:
        # Generate bundles for static libraries with the same bundle identifier as the main bundle.
        static_library_metadata_bundle_outputs.append(
            generate_app_intents_metadata_bundle(
                actions = actions,
                apple_mac_toolchain_info = apple_mac_toolchain_info,
                bundle_id = bundle_id,
                constvalues_files = metadata_bundle_input.swiftconstvalues_files,
                direct_app_intents_modules = [
                    x
                    for x in static_library_metadata_bundle_outputs
                    if x.module_name in metadata_bundle_input.direct_app_intents_modules
                ],
                embedded_metadata_bundles = owned_embedded_metadata_bundles,
                intents_module_name = metadata_bundle_input.module_name,
                label = label,
                mac_exec_group = mac_exec_group,
                main_bundle_output = False,
                owner = metadata_bundle_input.owner,
                platform_prerequisites = platform_prerequisites,
                source_files = metadata_bundle_input.swift_source_files,
                target_triples = target_triples,
            ),
        )

    # The sole exclusively owned metadata bundle input will always be our "main" metadata bundle.
    # This will also be the metadata bundle that other top level bundles will have to declare
    # dependencies on whether this is an extension or a framework per Xcode 16+ behavior.
    metadata_bundle_output = generate_app_intents_metadata_bundle(
        actions = actions,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        bundle_id = bundle_id,
        constvalues_files = main_metadata_bundle_input.swiftconstvalues_files,
        direct_app_intents_modules = [
            x
            for x in static_library_metadata_bundle_outputs
            if x.module_name in main_metadata_bundle_input.direct_app_intents_modules
        ],
        embedded_metadata_bundles = owned_embedded_metadata_bundles,
        intents_module_name = main_metadata_bundle_input.module_name,
        label = label,
        mac_exec_group = mac_exec_group,
        main_bundle_output = True,
        owner = main_metadata_bundle_input.owner,
        platform_prerequisites = platform_prerequisites,
        source_files = main_metadata_bundle_input.swift_source_files,
        target_triples = target_triples,
    )

    bundle_location = location_enum.bundle
    if platform_prerequisites.platform_type == "macos":
        bundle_location = location_enum.resource

    bundle_files = [(
        bundle_location,
        "Metadata.appintents",
        depset(direct = [metadata_bundle_output.bundle]),
    )]

    if own_skills:
        out_skillsc = generate_skills_bundle(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            label = label,
            mac_exec_group = mac_exec_group,
            output_discriminator = output_discriminator,
            platform_prerequisites = platform_prerequisites,
            skills = own_skills,
        )
        bundle_files.append((
            bundle_location,
            "Metadata.appintents",
            depset(direct = [out_skillsc]),
        ))

    own_skill_entries = [
        struct(
            bundle_label = str(label),
            name = skill.name,
            short_path = skill.file.short_path,
        )
        for skill in own_skills
    ]
    all_owned_skills = depset(
        direct = own_skill_entries,
        transitive = embedded_owned_skills_depsets,
    )

    providers = [AppIntentsBundleInfo(
        owned_metadata_bundles = depset(
            direct = static_library_metadata_bundle_outputs + [metadata_bundle_output],
            transitive = owned_embedded_metadata_bundles,
            order = "postorder",
        ),
        owned_skills = all_owned_skills,
    )]

    output_groups = {}
    if validation_outputs:
        output_groups["_validation"] = depset(validation_outputs)

    return struct(
        bundle_files = bundle_files,
        output_groups = output_groups,
        providers = providers,
    )

def app_intents_metadata_bundle_bundling_task(
        *,
        actions,
        additional_contents_app_intents_providers = [],
        app_intents_providers = [],
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_id,
        cc_toolchain_providers = [],
        embedded_bundle_app_intents_providers = [],
        framework_app_intents_providers = [],
        label,
        mac_exec_group,
        output_discriminator = None,
        platform_prerequisites,
        xplat_exec_group):
    """Constructor for the AppIntents metadata bundle processing bundling task.

    This bundling task generates the Metadata.appintents bundle required for AppIntents
    functionality, including compiled `Skills.skillsc` bundles when `apple_skills_bundle` aspect
    hints are attached.

    Args:
        actions: The actions provider from ctx.actions.
        additional_contents_app_intents_providers: A list of `AppIntentsBundleInfo` providers from
            non-application macOS `additional_contents` targets for cross-bundle skill collision
            checking.
        app_intents_providers: A list of `AppIntentsInfo` providers collected from targets under a
            split transition (typically the first split).
        apple_mac_toolchain_info: `struct` of tools from the shared Apple Mac toolchain.
        apple_xplat_toolchain_info: `struct` of tools from the shared Apple Xplat toolchain.
        bundle_id: The bundle ID to configure for this target.
        cc_toolchain_providers: List of `CcToolchainInfo` providers under a split transition to
            relay target platform information.
        embedded_bundle_app_intents_providers: A list of `AppIntentsBundleInfo` providers from
            targets that can propagate app intents metadata bundles.
        framework_app_intents_providers: A list of `AppIntentsBundleInfo` providers from framework
            targets that are dependencies of the current target. These will be a subset of
            `embedded_bundle_app_intents_providers`.
        label: Label of the target being built.
        mac_exec_group: A String. The exec_group for actions using the mac toolchain.
        output_discriminator: An optional string to differentiate intermediate files for multi-slice
            bundles, or `None`.
        platform_prerequisites: Struct containing information on the platform being targeted.
        xplat_exec_group: A String. The exec_group for actions using the xplat toolchain.
    Returns:
        A bundling task that generates the Metadata.appintents bundle.
    """
    return lambda *args, **kwargs: _app_intents_metadata_bundle_bundling_task_impl(
        actions = actions,
        additional_contents_app_intents_providers = additional_contents_app_intents_providers,
        app_intents_providers = app_intents_providers,
        apple_mac_toolchain_info = apple_mac_toolchain_info,
        apple_xplat_toolchain_info = apple_xplat_toolchain_info,
        bundle_id = bundle_id,
        cc_toolchain_providers = cc_toolchain_providers,
        embedded_bundle_app_intents_providers = embedded_bundle_app_intents_providers,
        framework_app_intents_providers = framework_app_intents_providers,
        label = label,
        mac_exec_group = mac_exec_group,
        output_discriminator = output_discriminator,
        platform_prerequisites = platform_prerequisites,
        xplat_exec_group = xplat_exec_group,
        *args,
        **kwargs
    )
