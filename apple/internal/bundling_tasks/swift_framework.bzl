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

"""Bundling Task implementation for Swift frameworks with third party interfaces."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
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
load(
    "@build_bazel_rules_apple//apple/internal:swift_info_support.bzl",
    "swift_info_support",
)

visibility("@build_bazel_rules_apple//apple/...")

def _swift_framework_bundling_task_impl(
        *,
        actions,
        avoid_swift_infos,
        bundle_name,
        framework_deps_names,
        framework_modulemap,
        generated_headers,
        is_legacy_static_framework,
        label_name,
        output_discriminator,
        swift_infos):
    """Implementation for the Swift framework processing bundling task."""

    if len(swift_infos) == 0:
        fail("""
Internal error: Expected to find a SwiftInfo before entering this bundling task. Please file an \
issue with a reproducible error case.
""")

    avoid_modules = swift_info_support.modules_from_avoid_deps(
        avoid_swift_infos = avoid_swift_infos,
    )

    # Place Headers/ and Modules/ in `location_enum.content`, which resolves to `Versions/A/` for
    # macOS frameworks (so bundletool can create top-level `Headers`/`Modules -> Versions/Current/*`
    # symlinks) and to the bundle root for non-macOS frameworks.
    bundle_files = []
    package_swiftinterfaces = []
    expected_module_name = bundle_name
    found_generated_header = None
    found_module_name = None
    modules_parent = paths.join("Modules", "{}.swiftmodule".format(expected_module_name))

    public_hdrs_found = []

    for arch, swiftinfo in swift_infos.items():
        swift_module = swift_info_support.swift_include_info(
            avoid_modules = avoid_modules,
            found_module_name = found_module_name,
            transitive_modules = swiftinfo.transitive_modules,
        )

        generated_header_name = ""
        if generated_headers.get(arch, default = None):
            generated_header_name = generated_headers[arch].generated_header_name

        if (not found_generated_header and not public_hdrs_found) and swift_module.clang:
            if swift_module.clang.compilation_context.direct_public_headers:
                for header in swift_module.clang.compilation_context.direct_public_headers:
                    if header.basename == generated_header_name:
                        found_generated_header = header
                    else:
                        public_hdrs_found.append(header)

        found_module_name = swift_module.name

        bundle_interface = swift_info_support.declare_swiftinterface(
            actions = actions,
            arch = arch,
            label_name = label_name,
            output_discriminator = output_discriminator,
            swiftinterface = swift_module.swift.swiftinterface,
        )
        bundle_files.append((location_enum.content, modules_parent, depset([bundle_interface])))

        if getattr(swift_module.swift, "package_swiftinterface", None):
            package_interface = swift_info_support.declare_package_swiftinterface(
                actions = actions,
                arch = arch,
                bundle_name = expected_module_name,
                framework_modulemap = framework_modulemap,
                label_name = label_name,
                output_discriminator = output_discriminator,
                package_swiftinterface = swift_module.swift.package_swiftinterface,
            )
            package_swiftinterfaces.append(package_interface)

        bundle_doc = swift_info_support.declare_swiftdoc(
            actions = actions,
            arch = arch,
            label_name = label_name,
            output_discriminator = output_discriminator,
            swiftdoc = swift_module.swift.swiftdoc,
        )
        bundle_files.append((location_enum.content, modules_parent, depset([bundle_doc])))

    # Deduplicate the headers found via a depset that we create and then throw away.
    public_hdrs = depset(public_hdrs_found).to_list()

    swift_info_support.verify_found_module_name(
        bundle_name = expected_module_name,
        found_module_name = found_module_name,
    )

    swift_generated_header = None
    if found_generated_header:
        swift_generated_header = swift_info_support.declare_generated_header(
            actions = actions,
            generated_header = found_generated_header,
            is_clang_submodule = bool(public_hdrs),
            label_name = label_name,
            output_discriminator = output_discriminator,
            module_name = expected_module_name,
        )

    umbrella_header_filename = None
    if public_hdrs:
        umbrella_referenced_headers = list(public_hdrs)
        if swift_generated_header:
            umbrella_referenced_headers.append(swift_generated_header)

        header_files, umbrella_header_filename = clang_modulemap_support.process_headers(
            actions = actions,
            is_legacy_static_framework = is_legacy_static_framework,
            label_name = label_name,
            module_name = expected_module_name,
            output_discriminator = output_discriminator,
            public_hdrs = umbrella_referenced_headers,
        )
        if header_files:
            bundle_files.append(
                (location_enum.content, "Headers", depset(header_files)),
            )
    elif swift_generated_header:
        bundle_files.append(
            (location_enum.content, "Headers", depset([swift_generated_header])),
        )

    if public_hdrs or swift_generated_header:
        # Generate the clang module map and arrange headers appropriately.
        modulemap_file = intermediates.file(
            actions = actions,
            target_name = label_name,
            output_discriminator = output_discriminator,
            file_name = "module.modulemap",
        )

        modulemap_content = ""
        if public_hdrs:
            modulemap_content += clang_modulemap_support.modulemap_header_interface_contents(
                framework_deps_names = framework_deps_names,
                framework_modulemap = framework_modulemap,
                module_name = expected_module_name,
                sdk_dylibs = [],
                sdk_frameworks = [],
                umbrella_header_filename = umbrella_header_filename,
            )
            modulemap_content += "\n"
        if swift_generated_header:
            # When combined with headers, the generated Swift header is treated as a submodule as in
            # SE-0403 per https://github.com/swiftlang/swift-evolution/blob/main/proposals/0403-swiftpm-mixed-language-targets.md#module-maps
            #
            # Note that even if we're building for a framework, the submodule has to be declared as
            # a "module" rather than a "framework module" per testing against Xcode 14.x-16.0.
            # Otherwise, when referencing the mixed module framework in Objective-C, the compiler
            # cannot find any of the interface declarations.
            is_submodule = bool(public_hdrs)
            modulemap_content += clang_modulemap_support.modulemap_swift_contents(
                framework_deps_names = framework_deps_names,
                framework_modulemap = False if is_submodule else framework_modulemap,
                generated_header = swift_generated_header,
                is_submodule = is_submodule,
                module_name = expected_module_name,
            )

        actions.write(
            output = modulemap_file,
            content = modulemap_content,
        )

        bundle_files.append((location_enum.content, "Modules", depset([modulemap_file])))

    output_groups = {}
    if package_swiftinterfaces:
        output_groups["package_swiftinterfaces"] = depset(package_swiftinterfaces)

    return struct(
        bundle_files = bundle_files,
        output_groups = output_groups,
    )

def swift_framework_bundling_task(
        *,
        actions,
        avoid_swift_infos = [],
        bundle_name,
        framework_deps_names = [],
        framework_modulemap = True,
        generated_headers = {},
        is_legacy_static_framework = False,
        label_name,
        output_discriminator = None,
        swift_infos):
    """Constructor for the Swift framework processing bundling task.

    This bundling task collects and bundles the necessary files to construct a Swift based static
    framework.

    Args:
        actions: The actions provider from `ctx.actions`.
        avoid_swift_infos: A list of `SwiftInfo` providers from library targets with modules to
            avoid, if specified. Optional.
        bundle_name: The name of the output bundle.
        framework_deps_names: A sequence of strings representing framework names that are expected
            to be declared as dependencies of the framework, if any.
        framework_modulemap: Boolean to indicate if the generated modulemap should be for a
            framework instead of a library or a generic module. Defaults to `True`.
        generated_headers: A dictionary with architectures as keys and the SwiftGeneratedHeaderInfo
            provider containing the required generated header artifacts for that architecture as
            values.
        is_legacy_static_framework: Boolean to indicate if the target is a legacy static framework.
            Defaults to 'False'.
        label_name: Name of the target being built.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`. Optional.
        swift_infos: A dictionary with architectures as keys and the SwiftInfo provider containing
            the required artifacts for that architecture as values.

    Returns:
        A bundling task that returns the bundle location of the supporting Swift artifacts needed
        in a
        Swift based sdk framework.
    """

    return lambda *args, **kwargs: _swift_framework_bundling_task_impl(
        actions = actions,
        avoid_swift_infos = avoid_swift_infos,
        bundle_name = bundle_name,
        framework_deps_names = framework_deps_names,
        framework_modulemap = framework_modulemap,
        generated_headers = generated_headers,
        is_legacy_static_framework = is_legacy_static_framework,
        label_name = label_name,
        output_discriminator = output_discriminator,
        swift_infos = swift_infos,
        *args,
        **kwargs
    )
