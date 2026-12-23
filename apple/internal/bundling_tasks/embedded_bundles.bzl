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

"""Bundling Task implementation for processing embeddadable bundles."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@build_bazel_rules_apple//apple/internal:location_enum.bzl",
    "location_enum",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embeddable_info.bzl",
    "AppleEmbeddableInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embedded_framework_bundle_info.bzl",
    "AppleEmbeddedFrameworkBundleInfo",
)

visibility("@build_bazel_rules_apple//apple/...")

def _embedded_bundles_bundling_task_impl(
        *,
        build_settings,
        bundle_embedded_bundles,
        embeddable_providers,
        embedded_framework_providers,
        framework_bundle_name,
        propagate_bundle_symlinks,
        signed_frameworks,
        **input_bundles_by_type):
    """Implementation for the embedded bundles processing bundling task."""

    # Map of embedded bundle type to their final location in the top-level bundle.
    bundle_type_to_location = {
        "app_clips": location_enum.app_clip,
        "extensions": location_enum.extension,
        "frameworks": location_enum.framework,
        "plugins": location_enum.plugin,
        "watch_bundles": location_enum.watch,
        "xpc_services": location_enum.xpc_service,
    }

    transitive_bundles = dict()
    bundles_to_embed = []
    embeddedable_info_fields = {}

    tree_artifact_enabled = build_settings.use_tree_artifacts_outputs

    for bundle_type, bundle_location in bundle_type_to_location.items():
        for provider in embeddable_providers:
            if hasattr(provider, bundle_type):
                transitive_bundles.setdefault(
                    bundle_type,
                    [],
                ).append(getattr(provider, bundle_type))

        if bundle_type == "frameworks":
            for provider in embedded_framework_providers:
                if hasattr(provider, "frameworks") and provider.frameworks:
                    transitive_bundles.setdefault(
                        "frameworks",
                        [],
                    ).append(provider.frameworks)

        if bundle_embedded_bundles:
            # If this bundling task is configured to embed the transitive embeddable bundling tasks,
            # collect them into a list to be returned by this bundling task.
            if bundle_type in transitive_bundles:
                transitive_depset = depset(transitive = transitive_bundles.get(bundle_type, []))

                # With tree artifacts, we need to set the parent_dir of the file to be the basename
                # of the file, as that basename is the full name of the bundle (app.extension, etc).
                if tree_artifact_enabled:
                    for bundle in transitive_depset.to_list():
                        bundles_to_embed.append(
                            (bundle_location, bundle.basename, depset([bundle])),
                        )
                else:
                    bundles_to_embed.append((bundle_location, None, transitive_depset))

            # Clear the transitive list of bundles for this bundle type since they will be packaged
            # in the bundle processing this bundling task and do not need to be propagated.
            transitive_bundles[bundle_type] = []

        # Construct the AppleEmbeddableInfo provider field for the bundle type being processed.
        # At this step, we inject the bundles that are inputs to this bundling task, since that
        # propagates
        # the info for a higher level bundle to embed this bundle.
        if input_bundles_by_type.get(bundle_type) or transitive_bundles.get(bundle_type):
            embeddedable_info_fields[bundle_type] = depset(
                input_bundles_by_type.get(bundle_type, []),
                transitive = transitive_bundles.get(bundle_type, []),
            )

    # Construct the output files fields. If tree artifacts is enabled, propagate the bundles to
    # package into bundle_files. Otherwise, propagate through bundle_zips so that they can be
    # extracted.
    task_output_fields = {}
    if tree_artifact_enabled:
        task_output_fields["bundle_files"] = bundles_to_embed
    else:
        task_output_fields["bundle_zips"] = bundles_to_embed

    # Construct a transitive depset of signed paths, indicating files that we expect to have
    # already been code signed by past targets.
    transitive_signed_framework_depsets = []

    # See if any signed_frameworks have been propagated.
    for provider in embeddable_providers:
        if hasattr(provider, "signed_frameworks") and provider.signed_frameworks:
            transitive_signed_framework_depsets.append(provider.signed_frameworks)
    for provider in embedded_framework_providers:
        if hasattr(provider, "signed_frameworks") and provider.signed_frameworks:
            transitive_signed_framework_depsets.append(provider.signed_frameworks)

    if transitive_signed_framework_depsets:
        # Output the existing, propagated signed_frameworks as an output of this bundling task.
        #
        # NOTE: We avoid passing this target's additional depset of signed_frameworks to the code
        # signing phase to avoid suggesting to this target's code signing phase that files that
        # will be code signed in this target have already been code signed.
        task_output_fields["signed_frameworks"] = depset(
            transitive = transitive_signed_framework_depsets,
        )

        # Propagate the full set of signed frameworks upstream as the provider output.
        embeddedable_info_fields["signed_frameworks"] = depset(
            transitive = [signed_frameworks] + transitive_signed_framework_depsets,
        )
    else:
        # If no transitive signed frameworks were found, pass signed_frameworks.
        embeddedable_info_fields["signed_frameworks"] = signed_frameworks

    # Collect canonical `<bundle_name><bundle_extension>` names for embedded frameworks
    # unconditionally (independent of whether they were pre-signed).
    transitive_framework_bundle_name_depsets = []
    if not bundle_embedded_bundles:
        for provider in embeddable_providers:
            if hasattr(provider, "framework_bundle_names") and provider.framework_bundle_names:
                transitive_framework_bundle_name_depsets.append(provider.framework_bundle_names)
        for provider in embedded_framework_providers:
            if hasattr(provider, "framework_bundle_names") and provider.framework_bundle_names:
                transitive_framework_bundle_name_depsets.append(provider.framework_bundle_names)
    direct_framework_bundle_names = [framework_bundle_name] if framework_bundle_name else []
    if direct_framework_bundle_names or transitive_framework_bundle_name_depsets:
        embeddedable_info_fields["framework_bundle_names"] = depset(
            direct_framework_bundle_names,
            transitive = transitive_framework_bundle_name_depsets,
        )

    # Collect transitive framework bundle symlinks (such as macOS versioned framework symlinks)
    # so tree-artifact top-level bundles can include embedded framework symlinks in their dossiers.
    transitive_framework_symlink_depsets = []
    for provider in embeddable_providers:
        if hasattr(provider, "framework_bundle_symlinks") and provider.framework_bundle_symlinks:
            transitive_framework_symlink_depsets.append(provider.framework_bundle_symlinks)
    for provider in embedded_framework_providers:
        if hasattr(provider, "framework_bundle_symlinks") and provider.framework_bundle_symlinks:
            transitive_framework_symlink_depsets.append(provider.framework_bundle_symlinks)

    if bundle_embedded_bundles:
        if tree_artifact_enabled and transitive_framework_symlink_depsets:
            embedded_bundle_symlinks = []
            seen_embedded_symlinks = {}
            for entry in depset(transitive = transitive_framework_symlink_depsets).to_list():
                link_source = paths.normalize(paths.join(entry.bundle_basename, entry.link_source))
                key = (
                    link_source,
                    entry.link_destination,
                    entry.overwrite_file_at_destination,
                )
                if key not in seen_embedded_symlinks:
                    seen_embedded_symlinks[key] = True
                    embedded_bundle_symlinks.append((
                        location_enum.framework,
                        link_source,
                        entry.link_destination,
                        entry.overwrite_file_at_destination,
                    ))
            if embedded_bundle_symlinks:
                task_output_fields["embedded_bundle_symlinks"] = embedded_bundle_symlinks
        transitive_framework_symlink_depsets = []

    if not bundle_embedded_bundles and propagate_bundle_symlinks and framework_bundle_name:
        def _build_deferred_providers(*, bundle_symlinks = []):
            direct_symlinks = [
                struct(
                    bundle_basename = framework_bundle_name,
                    link_source = s.link_source,
                    link_destination = s.link_destination,
                    overwrite_file_at_destination = s.overwrite_file_at_destination,
                )
                for s in bundle_symlinks
            ]
            all_framework_symlinks = depset(
                direct_symlinks,
                transitive = transitive_framework_symlink_depsets,
            )
            fields = dict(embeddedable_info_fields)
            fields["framework_bundle_symlinks"] = all_framework_symlinks
            return [
                AppleEmbeddableInfo(**fields),
                AppleEmbeddedFrameworkBundleInfo(
                    frameworks = fields.get("frameworks", depset()),
                    framework_bundle_names = fields.get("framework_bundle_names", depset()),
                    framework_bundle_symlinks = all_framework_symlinks,
                    signed_frameworks = fields.get("signed_frameworks", depset()),
                ),
            ]

        return struct(
            deferred_providers = _build_deferred_providers,
            **task_output_fields
        )

    if transitive_framework_symlink_depsets:
        embeddedable_info_fields["framework_bundle_symlinks"] = depset(
            transitive = transitive_framework_symlink_depsets,
        )

    output_providers = [AppleEmbeddableInfo(**embeddedable_info_fields)]
    if not bundle_embedded_bundles:
        output_providers.append(
            AppleEmbeddedFrameworkBundleInfo(
                frameworks = embeddedable_info_fields.get("frameworks", depset()),
                framework_bundle_names = embeddedable_info_fields.get(
                    "framework_bundle_names",
                    depset(),
                ),
                framework_bundle_symlinks = embeddedable_info_fields.get(
                    "framework_bundle_symlinks",
                    depset(),
                ),
                signed_frameworks = embeddedable_info_fields.get("signed_frameworks", depset()),
            ),
        )

    return struct(
        providers = output_providers,
        **task_output_fields
    )

def embedded_bundles_bundling_task(
        *,
        app_clips = [],
        build_settings,
        bundle_embedded_bundles = False,
        embeddable_providers = [],
        embedded_framework_providers = [],
        extensions = [],
        framework_bundle_name = None,
        frameworks = [],
        plugins = [],
        propagate_bundle_symlinks = False,
        signed_frameworks = depset(),
        watch_bundles = [],
        xpc_services = []):
    """Constructor for the embedded bundles processing bundling task.

    This bundling task is used to propagate and package embedded bundles into their respective
    locations
    inside top level bundling targets. Embeddable bundles are considered to be extensions (i.e.
    ExtensionKit extensions), frameworks, plugins (i.e. NSExtension extensions) and watchOS
    applications in the case of ios_application.

    Args:
        app_clips: List of plugin bundles that should be propagated downstream for a top level
            target to bundle inside `AppClips`.
        build_settings: A `dict`-like struct describing build settings.
        bundle_embedded_bundles: If True, this target will embed all transitive embeddable_bundles
            _only_ propagated through the providers given in embeddable_providers. If False, the
            embeddable bundles will be propagated downstream for a top level target to bundle them.
        embeddable_providers: The list of `AppleEmbeddableInfo` providers that propagate embeddable
            bundles to bundle or propagate.
        embedded_framework_providers: The list of `AppleEmbeddedFrameworkBundleInfo` providers that
            propagate embedded frameworks to bundle or propagate.
        extensions: List of ExtensionKit extension bundles that should be propagated downstream for
            a top level target to bundle inside `Extensions`.
        framework_bundle_name: Optional basename of this framework bundle (for example,
            `"Foo.framework"`) used to tag propagated `framework_bundle_symlinks` and populate
            `framework_bundle_names` on `AppleEmbeddableInfo` and
            `AppleEmbeddedFrameworkBundleInfo`.
        frameworks: List of framework bundles that should be propagated downstream for a top level
            target to bundle inside `Frameworks`.
        plugins: List of plugin bundles that should be propagated downstream for a top level
            target to bundle inside `PlugIns`.
        propagate_bundle_symlinks: If True (used by macOS frameworks with versioned symlinks),
            return a `deferred_providers` closure so this framework's own `bundle_symlinks` are
            tagged with `framework_bundle_name` and propagated via `framework_bundle_symlinks`.
        signed_frameworks: A depset of strings referencing frameworks that have already been
            codesigned.
        watch_bundles: List of watchOS application bundles that should be propagated downstream for
            a top level target to bundle inside `Watch`.
        xpc_services: List of macOS XPC Service bundles that should be propagated downstream for
            a top level target to bundle inside `XPCServices`.

    Returns:
          A bundling task that propagates and/or packages embeddable bundles.
    """
    return lambda *args, **kwargs: _embedded_bundles_bundling_task_impl(
        app_clips = app_clips,
        build_settings = build_settings,
        bundle_embedded_bundles = bundle_embedded_bundles,
        embeddable_providers = embeddable_providers,
        embedded_framework_providers = embedded_framework_providers,
        extensions = extensions,
        framework_bundle_name = framework_bundle_name,
        frameworks = frameworks,
        plugins = plugins,
        propagate_bundle_symlinks = propagate_bundle_symlinks,
        signed_frameworks = signed_frameworks,
        watch_bundles = watch_bundles,
        xpc_services = xpc_services,
        *args,
        **kwargs
    )
