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
    "@rules_swift//swift:module_name.bzl",
    "derive_swift_module_name",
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
    if not module_names:
        module_names = [derive_swift_module_name(label)]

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

def _generate_metadata_bundle_inputs(*, ctx, module_name, target):
    """Helper to generate the metadata bundle inputs struct for the AppIntentsInfo provider.

    Args:
        ctx: The aspect context.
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

    return struct(
        module_name = module_name,
        owner = str(target.label),
        swift_source_files = tuple([f for f in ctx.rule.files.srcs if f.extension == "swift"]),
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
            metadata_bundle_inputs = depset([
                _generate_metadata_bundle_inputs(
                    ctx = ctx,
                    module_name = module_name,
                    target = target,
                ),
            ]),
        ),
    ]

legacy_app_intents_aspect = aspect(
    implementation = _legacy_app_intents_aspect_impl,
    attrs = apple_support.action_required_attrs(),
    doc = "Collects App Intents metadata dependencies from a single swift_library target.",
)

_APP_INTENTS_ATTR_ASPECTS = ["deps", "private_deps"]

def _has_app_intents_hint(aspect_hints):
    """Returns True if the target has an AppIntentsHintInfo provider."""
    for hint in aspect_hints:
        if AppIntentsHintInfo in hint:
            return True
    return False

def _app_intents_aspect_impl(target, ctx):
    """Implementation of the App Intents aspect for transitive App Intents processing."""

    # TODO(b/365825041): Allow for App Intents to be defined from any dependency in "deps", as long
    # as there is only one found (for now). This requires making sure that there's only one
    # AppIntentsInfo provider per top level bundling rule (app, its extensions, its frameworks) at
    # the top level bundling rule until we're ready to support multiple App Intents in a single
    # top level bundling rule.

    transitive_metadata_bundle_inputs = []

    for attr in _APP_INTENTS_ATTR_ASPECTS:
        for found_attr in getattr(ctx.rule.attr, attr, []):
            if AppIntentsInfo in found_attr:
                transitive_metadata_bundle_inputs.append(
                    found_attr[AppIntentsInfo].metadata_bundle_inputs,
                )

    if ctx.rule.kind == "swift_library" and _has_app_intents_hint(ctx.rule.attr.aspect_hints):
        _verify_app_intents_dependency(target = target)
        module_name = _find_valid_module_name(label = ctx.label, target = target)
        direct_metadata_bundle_input = _generate_metadata_bundle_inputs(
            ctx = ctx,
            module_name = module_name,
            target = target,
        )
        return [AppIntentsInfo(
            metadata_bundle_inputs = depset(
                [direct_metadata_bundle_input],
                transitive = transitive_metadata_bundle_inputs,
            ),
        )]

    if transitive_metadata_bundle_inputs:
        return [AppIntentsInfo(
            metadata_bundle_inputs = depset(
                transitive = transitive_metadata_bundle_inputs,
            ),
        )]

    return []

app_intents_aspect = aspect(
    implementation = _app_intents_aspect_impl,
    attr_aspects = _APP_INTENTS_ATTR_ASPECTS,
    attrs = apple_support.action_required_attrs(),
    doc = "Collects App Intents metadata dependencies from swift_library targets.",
)
