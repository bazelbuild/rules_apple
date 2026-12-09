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

"""Implementation of the aspect that propagates AppIntentsInfo providers."""

load(
    "@apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@bazel_skylib//lib:collections.bzl",
    "collections",
)
load(
    "@rules_swift//swift:swift.bzl",
    "SwiftInfo",
)
load("//apple/internal:cc_info_support.bzl", "cc_info_support")
load(
    "//apple/internal/providers:app_intents_info.bzl",
    "AppIntentsHintInfo",
    "AppIntentsInfo",
    "AppleSkillsBundleInfo",
)

def _verify_app_intents_dependency(*, target):
    """Verifies that the target has a dependency on the AppIntents framework."""

    sdk_frameworks = cc_info_support.get_sdk_frameworks(deps = [target], include_weak = True)
    if "AppIntents" not in sdk_frameworks.to_list():
        fail(
            "Target '%s' does not depend on the AppIntents SDK framework. " % target.label +
            "Found the following SDK frameworks: %s" % sdk_frameworks.to_list(),
        )

def _find_valid_module_name(*, label, target):
    """Verifies that the target has a single module name and returns it.

    Args:
        label: The label of the target.
        target: The target to find the module name for.

    Returns:
        The module name of the target, if one can be found. If not, or if multiple were found, raise
        a user-actionable error.
    """
    module_names = collections.uniq([x.name for x in target[SwiftInfo].direct_modules if x.swift])
    if len(module_names) > 1:
        fail("""
Found the following module names in the swift_library target {label} defining App Intents: \
{intents_module_names}

App Intents must have only one module name for metadata generation to work correctly.
""".format(
            intents_module_names = ", ".join(module_names),
            label = str(label),
        ))
    elif len(module_names) == 0:
        fail("""
Could not find a module name for the swift_library target {label}. One is required for App Intents \
metadata generation.
""".format(
            label = str(label),
        ))
    return module_names[0]

def _generate_metadata_bundle_inputs(*, ctx, direct_app_intents_modules, is_static_metadata, module_name, target):
    """Helper to generate the metadata bundle inputs struct for the AppIntentsInfo provider.

    Args:
        ctx: The aspect context.
        direct_app_intents_modules: Names of direct Swift dependencies that define App Intents.
        is_static_metadata: Whether the module provides shared library metadata.
        module_name: The module name of the target.
        target: The target to generate the metadata bundle inputs for.

    Returns:
        A struct containing the metadata bundle inputs assuming that the inputs represent a direct
        dependency for the AppIntentsInfo provider.
    """
    swiftconstvalues_files = ()
    xcode_version_config = ctx.attr._xcode_config[apple_common.XcodeVersionConfig]
    if xcode_version_config.xcode_version() >= apple_common.dotted_version("15.0"):
        swiftconstvalues_files = tuple(target[OutputGroupInfo]["const_values"].to_list())

    srcs = getattr(ctx.rule.files, "srcs", [])
    if not srcs:
        srcs = [
            src
            for module in target[SwiftInfo].direct_modules
            if module.swift and module.compilation_context
            for src in module.compilation_context.direct_sources
        ]

    return struct(
        direct_app_intents_modules = tuple(direct_app_intents_modules),
        is_static_metadata = is_static_metadata,
        module_name = module_name,
        owner = str(target.label),
        skills = depset(transitive = [
            hint[AppleSkillsBundleInfo].skills
            for hint in ctx.rule.attr.aspect_hints
            if AppleSkillsBundleInfo in hint
        ]),
        swift_source_files = tuple([f for f in srcs if f.is_directory or f.extension == "swift"]),
        swiftconstvalues_files = swiftconstvalues_files,
    )

def _legacy_app_intents_aspect_impl(target, ctx):
    """Legacy implementation of the App Intents aspect to support `app_intents` bundle attrs."""

    if ctx.rule.kind != "swift_library":
        return []

    _verify_app_intents_dependency(target = target)
    module_name = _find_valid_module_name(label = ctx.label, target = target)

    return [
        AppIntentsInfo(
            metadata_bundle_inputs = depset(
                [_generate_metadata_bundle_inputs(
                    ctx = ctx,
                    direct_app_intents_modules = (),
                    is_static_metadata = False,
                    module_name = module_name,
                    target = target,
                )],
                order = "postorder",
            ),
        ),
    ]

legacy_app_intents_aspect = aspect(
    implementation = _legacy_app_intents_aspect_impl,
    attrs = apple_support.action_required_attrs(),
    doc = "Collects App Intents metadata dependencies from a single swift_library target.",
)

_APP_INTENTS_ASPECT_ATTRS = [
    # keep sorted
    "deps",
    "implementation_deps",
    "private_deps",
]

def _app_intents_hint_info(aspect_hints):
    """Returns the AppIntentsHintInfo if the target has an AppIntentsHintInfo provider."""
    app_intents_hint_target = None
    for hint in aspect_hints:
        if AppIntentsHintInfo in hint:
            if app_intents_hint_target:
                fail(("Conflicting App Intents hint info from aspect hints " +
                      "'{hint1}' and '{hint2}'. Only one is allowed.").format(
                    hint1 = str(app_intents_hint_target.label),
                    hint2 = str(hint.label),
                ))
            app_intents_hint_target = hint
    return app_intents_hint_target[AppIntentsHintInfo] if app_intents_hint_target else None

def _app_intents_aspect_impl(target, ctx):
    """Implementation of the App Intents aspect for transitive App Intents processing."""

    aspect_hints = getattr(ctx.rule.attr, "aspect_hints", [])
    has_skills = any([AppleSkillsBundleInfo in hint for hint in aspect_hints])
    if has_skills and SwiftInfo not in target:
        fail("Target {} uses apple_skills_bundle in aspect_hints but is not a Swift library target (missing SwiftInfo).".format(target.label))

    app_intents_hint_info = None
    if SwiftInfo in target:
        app_intents_hint_info = _app_intents_hint_info(aspect_hints)
        if has_skills and not app_intents_hint_info:
            fail(
                """Target {target} uses apple_skills_bundle but does not have an App Intents aspect hint.
Add one of the following labels to its aspect_hints.
""".format(target = target.label),
                Label("//apple/hints:app_intents_hint"),
                Label("//apple/hints:shared_library_app_intents_hint"),
                sep = "\n  ",
            )
        if app_intents_hint_info:
            _verify_app_intents_dependency(target = target)

    direct_app_intents_modules = []
    transitive_metadata_bundle_inputs = []

    for attr in _APP_INTENTS_ASPECT_ATTRS:
        deps = getattr(ctx.rule.attr, attr, None) or []
        if type(deps) == "Target":
            deps = [deps]
        for dep in deps:
            if AppIntentsInfo not in dep:
                continue
            dep_inputs = dep[AppIntentsInfo].metadata_bundle_inputs
            transitive_metadata_bundle_inputs.append(dep_inputs)
            if app_intents_hint_info and SwiftInfo in dep:
                direct_modules = {m.name: True for m in dep[SwiftInfo].direct_modules if m.swift}
                direct_app_intents_modules.extend([
                    entry.module_name
                    for entry in dep_inputs.to_list()
                    if entry.module_name in direct_modules
                ])

    if app_intents_hint_info:
        module_name = _find_valid_module_name(label = ctx.label, target = target)
        direct_metadata_bundle_input = _generate_metadata_bundle_inputs(
            ctx = ctx,
            direct_app_intents_modules = collections.uniq(direct_app_intents_modules),
            is_static_metadata = app_intents_hint_info.static_metadata,
            module_name = module_name,
            target = target,
        )
        return [AppIntentsInfo(
            metadata_bundle_inputs = depset(
                [direct_metadata_bundle_input],
                transitive = transitive_metadata_bundle_inputs,
                order = "postorder",
            ),
        )]

    if transitive_metadata_bundle_inputs:
        return [AppIntentsInfo(
            metadata_bundle_inputs = depset(
                transitive = transitive_metadata_bundle_inputs,
                order = "postorder",
            ),
        )]

    return []

app_intents_aspect = aspect(
    implementation = _app_intents_aspect_impl,
    attr_aspects = _APP_INTENTS_ASPECT_ATTRS,
    attrs = apple_support.action_required_attrs(),
    doc = "Collects App Intents metadata dependencies from hinted targets that provide SwiftInfo.",
)
