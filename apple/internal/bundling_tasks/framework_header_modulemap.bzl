# Copyright 2021 The Bazel Authors. All rights reserved.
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

"""Bundling Task implementation for bundling header and modulemaps for external-facing frameworks."""

load(
    "@build_bazel_rules_apple//apple/internal:clang_modulemap_support.bzl",
    "clang_modulemap_support",
)
load(
    "@build_bazel_rules_apple//apple/internal:intermediates.bzl",
    "intermediates",
)
load(
    "@build_bazel_rules_apple//apple/internal:location_enum.bzl",
    "location_enum",
)

visibility("@build_bazel_rules_apple//apple/...")

def _framework_header_modulemap_bundling_task_impl(
        *,
        actions,
        bundle_name,
        framework_deps_names,
        framework_modulemap,
        hdrs,
        is_legacy_static_framework,
        label_name,
        output_discriminator,
        sdk_dylibs,
        sdk_frameworks):
    """Implementation for the sdk framework headers and modulemaps bundling task."""

    # Place Headers/ and Modules/ in `location_enum.content`, which resolves to `Versions/A/` for
    # macOS frameworks (so bundletool can create top-level `Headers`/`Modules -> Versions/Current/*`
    # symlinks) and to the bundle root for non-macOS frameworks.
    bundle_files = []

    header_files, umbrella_header_filename = clang_modulemap_support.process_headers(
        actions = actions,
        is_legacy_static_framework = is_legacy_static_framework,
        label_name = label_name,
        module_name = bundle_name,
        output_discriminator = output_discriminator,
        public_hdrs = hdrs,
    )
    if header_files:
        bundle_files.append(
            (location_enum.content, "Headers", depset(header_files)),
        )

    # Create a module map if there is a need for one (that is, if there are headers or if there are
    # dylibs/frameworks that the target depends on).
    if any([framework_deps_names, sdk_dylibs, sdk_frameworks, umbrella_header_filename]):
        modulemap_file = intermediates.file(
            actions = actions,
            target_name = label_name,
            output_discriminator = output_discriminator,
            file_name = "module.modulemap",
        )
        modulemap_content = clang_modulemap_support.modulemap_header_interface_contents(
            framework_deps_names = framework_deps_names,
            framework_modulemap = framework_modulemap,
            module_name = bundle_name,
            sdk_dylibs = sorted(sdk_dylibs.to_list() if sdk_dylibs else []),
            sdk_frameworks = sorted(sdk_frameworks.to_list() if sdk_frameworks else []),
            umbrella_header_filename = umbrella_header_filename,
        )
        actions.write(
            output = modulemap_file,
            content = modulemap_content,
        )

        bundle_files.append((location_enum.content, "Modules", depset([modulemap_file])))

    return struct(
        bundle_files = bundle_files,
    )

def framework_header_modulemap_bundling_task(
        *,
        actions,
        bundle_name,
        framework_deps_names = [],
        framework_modulemap = True,
        is_legacy_static_framework = False,
        hdrs,
        label_name,
        output_discriminator = None,
        sdk_dylibs = [],
        sdk_frameworks = []):
    """Constructor for the framework headers and modulemaps bundling task.

    This bundling task bundles the headers and modulemaps for sdk frameworks.

    Args:
      actions: The actions provider from `ctx.actions`.
      bundle_name: The name of the output bundle.
      framework_deps_names: A sequence of strings representing framework names that are expected to
          be declared as dependencies of the framework, if any.
      framework_modulemap: Boolean to indicate if the generated modulemap should be for a
          framework instead of a library or a generic module. Defaults to `True`.
      hdrs: The list of headers to bundle.
      is_legacy_static_framework: Boolean to indicate if the target is a legacy static framework,
          i.e. one that was made for Cocoapods rather than Xcode 16+. Defaults to 'False'.
      label_name: Name of the target being built.
      output_discriminator: A string to differentiate between different target intermediate files
          or `None`.
      sdk_dylibs: A list of dynamic libraries referenced by this framework.
      sdk_frameworks: A list of frameworks referenced by this framework.

    Returns:
      A bundling task that returns the bundle location of the sdk framework header and modulemap
      artifacts.
    """
    return lambda *args, **kwargs: _framework_header_modulemap_bundling_task_impl(
        actions = actions,
        bundle_name = bundle_name,
        framework_deps_names = framework_deps_names,
        framework_modulemap = framework_modulemap,
        is_legacy_static_framework = is_legacy_static_framework,
        hdrs = hdrs,
        label_name = label_name,
        output_discriminator = output_discriminator,
        sdk_dylibs = sdk_dylibs,
        sdk_frameworks = sdk_frameworks,
        *args,
        **kwargs
    )
