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

"""Bundling Task implementation for processing additional contents for macOS apps."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@build_bazel_rules_apple//apple:providers.bzl",
    "AppleBinaryInfo",
    "AppleBundleInfo",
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
    "@build_bazel_rules_apple//apple/internal/utils:bundle_paths.bzl",
    "bundle_paths",
)

visibility("@build_bazel_rules_apple//apple/...")

def _macos_additional_contents_bundling_task_impl(*, additional_contents):
    """Implementation for the additional contents processing bundling task."""

    if not additional_contents:
        return struct()

    bundle_files = []
    bundle_zips = []
    embedded_bundle_symlinks = []
    seen_embedded_symlinks = {}
    for target, subdirectory in additional_contents.items():
        if AppleBundleInfo in target:
            target_archive = target[AppleBundleInfo].archive
            if (target_archive.short_path.endswith(".zip") or
                target_archive.short_path.endswith(".ipa")):
                # Zipped archive case.
                bundle_zips.append(
                    (
                        location_enum.content,
                        subdirectory,
                        depset([target_archive]),
                    ),
                )
            else:
                # Tree artifact archive case.
                #
                # With tree artifacts, we need to set the parent_dir of the file to be the basename
                # of the file, as that basename is the full name of the bundle (app.framework, etc).
                bundle_files.append(
                    (
                        location_enum.content,
                        paths.join(subdirectory, target_archive.basename),
                        depset([target_archive]),
                    ),
                )
                if AppleEmbeddableInfo in target:
                    embeddable = target[AppleEmbeddableInfo]
                    framework_symlinks = getattr(
                        embeddable,
                        "framework_bundle_symlinks",
                        depset(),
                    ).to_list()
                    if framework_symlinks:
                        norm_subdir = paths.normalize(subdirectory)
                        if (norm_subdir.startswith("/") or
                            norm_subdir == ".." or
                            norm_subdir.startswith("../")):
                            fail(
                                ("Error: `additional_contents` subdirectory %r must be a " +
                                 "relative path inside Contents/.") % subdirectory,
                            )
                        subdir_prefix = "" if norm_subdir == "." else norm_subdir
                        for entry in framework_symlinks:
                            if entry.bundle_basename != target_archive.basename:
                                continue
                            link_source = paths.normalize(
                                paths.join(subdir_prefix, entry.bundle_basename, entry.link_source),
                            )
                            key = (
                                link_source,
                                entry.link_destination,
                                entry.overwrite_file_at_destination,
                            )
                            if key not in seen_embedded_symlinks:
                                seen_embedded_symlinks[key] = True
                                embedded_bundle_symlinks.append((
                                    location_enum.content,
                                    link_source,
                                    entry.link_destination,
                                    entry.overwrite_file_at_destination,
                                ))
        elif AppleBinaryInfo in target:
            bundle_files.append(
                (
                    location_enum.content,
                    subdirectory,
                    depset([target[AppleBinaryInfo].binary]),
                ),
            )
        else:
            for file in target.files.to_list():
                package_relative = bundle_paths.owner_relative_path(file)
                nested_path = paths.dirname(package_relative).rstrip("/")
                bundle_files.append(
                    (
                        location_enum.content,
                        paths.join(subdirectory, nested_path),
                        depset([file]),
                    ),
                )

    result_fields = {
        "bundle_files": bundle_files,
        "bundle_zips": bundle_zips,
    }
    if embedded_bundle_symlinks:
        result_fields["embedded_bundle_symlinks"] = embedded_bundle_symlinks
    return struct(**result_fields)

def macos_additional_contents_bundling_task(*, additional_contents):
    """Constructor for the macOS additional contents processing bundling task.

    This bundling task processes additional contents for macOS applications.

    Args:
        additional_contents: A dictionary of labels to strings representing files that should be
            copied into specific subdirectories of the `Contents` folder in the bundle.

    Returns:
        A bundling task that returns the bundle location of the additional contents bundle, if any
        were configured.
    """
    return lambda *args, **kwargs: _macos_additional_contents_bundling_task_impl(
        additional_contents = additional_contents,
        *args,
        **kwargs
    )
