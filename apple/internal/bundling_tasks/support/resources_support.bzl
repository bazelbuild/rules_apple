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

"""Support code for resource processing.

All methods in this file follow this convention:
  - The argument signature is a combination of; actions, apple_mac_toolchain_info, bundle_id, files,
    output_discriminator, parent_dir, platform_prerequisites, product_type, and/or rule_label. Only
    the arguments required for each resource action should be referenced directly by keyword in the
    argument signature and implementation. Arguments should not be referenced through kwargs. The
    presence of kwargs is only necessary to ignore unused keywords.
  - They all return a struct with the following optional fields:
      - files: A list of tuples with the following structure:
          - Apple bundler location: The location type in the archive where these files should be
            placed.
          - Parent directory: The structured path on where the files should be placed, within the
            Apple bundler location.
          - Files: Depset of files to be placed in the location described, under the name described
            by their basenames.
      - infoplists: A list of files representing plist files that will be merged to compose the main
        bundle's Info.plist.
"""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@build_bazel_rules_apple//apple:utils.bzl",
    "group_files_by_directory",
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
    "@build_bazel_rules_apple//apple/internal:resource_actions.bzl",
    "resource_actions",
)

visibility("@build_bazel_rules_apple//apple/internal/...")

_ASSET_CATALOG_OUTPUT_NAME = "Assets.car"
_BUNDLE_INFOPLIST_NAME = "Info.plist"

def _file_identity(file):
    """Returns a configuration-independent, zero-`File` identity tuple for `file`.

    Uses `file.owner` directly (an interned `Label` or `None`) rather than `str(file.owner)` and
    holds no `File` references so Bazel preserves action pruning across discarded configurations
    while still distinguishing source vs. generated files and distinct same-package producers.
    """
    return (file.is_source, file.is_directory, file.owner, file.short_path)

def _datamodel_output_name(model_path):
    """Returns the compiled `.momd` or `.mom` output name for a CoreData model path."""
    if model_path.endswith(".xcdatamodeld"):
        return paths.replace_extension(paths.basename(model_path), ".momd")
    return paths.replace_extension(paths.basename(model_path), ".mom")

def _mappingmodel_output_name(model_path):
    """Returns the compiled `.cdm` output name for a CoreData mapping model path."""
    return paths.replace_extension(paths.basename(model_path), ".cdm")

def _texture_atlas_output_name(atlas_path):
    """Returns the compiled `.atlasc` output name for a texture atlas directory path."""
    return paths.replace_extension(paths.basename(atlas_path), ".atlasc")

def _storyboard_output_name(file):
    """Returns the compiled `.storyboardc` output name for a `.storyboard` file."""
    return paths.replace_extension(file.basename, ".storyboardc")

def _mergeable_strings_table_name(file):
    """Returns the merged `.strings` output table name for a `.mergeable.strings` file."""
    return file.basename.removesuffix(".mergeable.strings") + ".strings"

def _group_datamodel_files(datamodel_files):
    """Groups datamodel files into `datamodel_groups` and `mappingmodel_groups` dicts."""
    standalone_datamodels = []
    grouped_datamodels = []
    mappingmodels = []

    # Split the datamodels into whether they are inside an xcdatamodeld bundle or not.
    for datamodel in datamodel_files:
        datamodel_short_path = datamodel.short_path
        if ".xcmappingmodel/" in datamodel_short_path:
            mappingmodels.append(datamodel)
        elif ".xcdatamodeld/" in datamodel_short_path:
            grouped_datamodels.append(datamodel)
        else:
            standalone_datamodels.append(datamodel)

    # Create a map of highest-level datamodel bundle to the files it contains. Datamodels can be
    # present within standalone .xcdatamodel/ folders or in a versioned bundle, in which many
    # .xcdatamodel/ are contained inside an .xcdatamodeld/ bundle. .xcdatamodeld/ bundles are
    # processed altogether, while .xcdatamodel/ bundles are processed by themselves.
    datamodel_groups = group_files_by_directory(
        grouped_datamodels,
        ["xcdatamodeld"],
        attr = "datamodels",
    )
    datamodel_groups.update(group_files_by_directory(
        standalone_datamodels,
        ["xcdatamodel"],
        attr = "datamodels",
    ))
    mappingmodel_groups = group_files_by_directory(
        mappingmodels,
        ["xcmappingmodel"],
        attr = "resources",
    )
    return struct(
        datamodel_groups = datamodel_groups,
        mappingmodel_groups = mappingmodel_groups,
    )

def _group_texture_atlas_files(atlas_files):
    """Groups texture atlas files by their enclosing `.atlas` directory path."""
    return group_files_by_directory(
        atlas_files,
        ["atlas"],
        attr = "texture_atlas",
    )

def _group_mergeable_strings_by_table(mergeable_files):
    """Groups `.mergeable.strings` files by output `.strings` table name."""
    mergeable_tables = {}
    for mergeable_file in mergeable_files:
        table_name = _mergeable_strings_table_name(mergeable_file)
        mergeable_tables.setdefault(table_name, []).append(mergeable_file)
    return mergeable_tables

def _as_file_list(files):
    """Normalizes a `depset` or iterable of files to a `list` without copying existing lists."""
    if type(files) == "depset":
        return files.to_list()
    if type(files) == "list":
        return files
    return list(files)

def _build_per_file_output_units(*, files, include_directory_basename, parent_dir, swift_module):
    """Builds one output unit per file for per-file resource buckets."""
    parent_key = parent_dir or ""
    return [
        struct(
            destination_path = (
                paths.join(parent_key, f.basename) if (include_directory_basename or not f.is_directory) else parent_key
            ),
            file = f,
            files = [f],
            is_directory = f.is_directory,
            output_name = f.basename,
            parent_dir = parent_dir,
            swift_module = swift_module,
        )
        for f in _as_file_list(files)
    ]

def _per_file_output_units(*, parent_dir, swift_module, files):
    """Returns one output unit per file for per-file resource buckets."""
    return _build_per_file_output_units(
        files = files,
        include_directory_basename = True,
        parent_dir = parent_dir,
        swift_module = swift_module,
    )

def _unprocessed_output_units(*, parent_dir, swift_module, files):
    """Returns one output unit per file for `unprocessed` resources.

    Unlike compiled `.momd` directories in `processed`, `apple_bundler` unpacks `unprocessed`
    directory TreeArtifacts directly into `parent_dir` without appending `file.basename`.
    """
    return _build_per_file_output_units(
        files = files,
        include_directory_basename = False,
        parent_dir = parent_dir,
        swift_module = swift_module,
    )

def _xib_output_units(*, parent_dir, swift_module, files):
    """Returns one compiled `.nib` output unit per `.xib` file."""
    parent_key = parent_dir or ""
    units = []
    for f in _as_file_list(files):
        stem = paths.replace_extension(f.basename, "")
        output_name = resource_actions.xib_output_name(f)
        units.append(struct(
            destination_path = paths.join(parent_key, output_name),
            file = f,
            files = [f],
            is_directory = True,
            output_name = output_name,
            parent_dir = parent_dir,
            stem = stem,
            swift_module = swift_module,
        ))
    return units

def _storyboard_output_units(*, parent_dir, swift_module, files):
    """Returns one compiled `.storyboardc` output unit per `.storyboard` file."""
    parent_key = parent_dir or ""
    units = []
    for f in _as_file_list(files):
        stem = paths.replace_extension(f.basename, "")
        output_name = _storyboard_output_name(f)
        units.append(struct(
            destination_path = paths.join(parent_key, output_name),
            file = f,
            files = [f],
            is_directory = True,
            output_name = output_name,
            parent_dir = parent_dir,
            stem = stem,
            swift_module = swift_module,
        ))
    return units

def _datamodel_output_units(*, parent_dir, swift_module, files):
    """Returns compiled `.momd`, `.mom`, and `.cdm` output units for datamodel files."""
    parent_key = parent_dir or ""
    grouped = _group_datamodel_files(_as_file_list(files))
    units = []
    for model_path, group_files in grouped.datamodel_groups.items():
        kind = "momd" if model_path.endswith(".xcdatamodeld") else "mom"
        output_name = _datamodel_output_name(model_path)
        units.append(struct(
            destination_path = paths.join(parent_key, output_name),
            files = group_files.to_list(),
            is_directory = kind == "momd",
            kind = kind,
            output_name = output_name,
            parent_dir = parent_dir,
            swift_module = swift_module,
        ))
    for model_path, group_files in grouped.mappingmodel_groups.items():
        output_name = _mappingmodel_output_name(model_path)
        units.append(struct(
            destination_path = paths.join(parent_key, output_name),
            files = group_files.to_list(),
            is_directory = False,
            kind = "cdm",
            output_name = output_name,
            parent_dir = parent_dir,
            swift_module = swift_module,
        ))
    return units

def _texture_atlas_output_units(*, parent_dir, swift_module, files):
    """Returns compiled `.atlasc` output units for texture atlas files."""
    parent_key = parent_dir or ""
    units = []
    for atlas_path, group_files in _group_texture_atlas_files(_as_file_list(files)).items():
        output_name = _texture_atlas_output_name(atlas_path)
        units.append(struct(
            destination_path = paths.join(parent_key, output_name),
            files = group_files.to_list(),
            is_directory = True,
            output_name = output_name,
            parent_dir = parent_dir,
            swift_module = swift_module,
        ))
    return units

def _infoplist_output_units(*, parent_dir, swift_module, files):
    """Returns the merged `Info.plist` output unit for an `infoplists` bucket tuple."""
    parent_key = parent_dir or ""
    return [struct(
        destination_path = paths.join(parent_key, _BUNDLE_INFOPLIST_NAME),
        files = _as_file_list(files),
        is_directory = False,
        is_root = not parent_dir,
        output_name = _BUNDLE_INFOPLIST_NAME,
        parent_dir = parent_dir,
        swift_module = swift_module,
    )]

def _asset_catalog_output_units(*, parent_dir, swift_module, files):
    """Returns the compiled `Assets.car` output unit for an `asset_catalogs` bucket tuple."""
    parent_key = parent_dir or ""
    return [struct(
        destination_path = paths.join(parent_key, _ASSET_CATALOG_OUTPUT_NAME),
        files = _as_file_list(files),
        is_directory = False,
        output_name = _ASSET_CATALOG_OUTPUT_NAME,
        parent_dir = parent_dir,
        swift_module = swift_module,
    )]

def _mergeable_strings_output_units(*, parent_dir, swift_module, files):
    """Returns per-table `.strings` output units for `.mergeable.strings` files."""
    file_list = _as_file_list(files)
    if not parent_dir:
        return [struct(
            destination_path = "",
            files = file_list,
            is_directory = False,
            lproj_dir = "",
            output_name = "",
            owning_dir = "",
            parent_dir = parent_dir,
            swift_module = swift_module,
            table_name = "",
            ungrouped = True,
        )]
    components = parent_dir.split("/")
    lproj_dir = components[-1]
    owning_dir = "/".join(components[:-1])
    units = []
    for table_name, table_files in _group_mergeable_strings_by_table(file_list).items():
        units.append(struct(
            destination_path = paths.join(owning_dir, lproj_dir, table_name),
            files = table_files,
            is_directory = False,
            lproj_dir = lproj_dir,
            output_name = table_name,
            owning_dir = owning_dir,
            parent_dir = parent_dir,
            swift_module = swift_module,
            table_name = table_name,
            ungrouped = False,
        ))
    return units

def _compile_datamodels(
        *,
        actions,
        datamodel_groups,
        label_name,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        xctoolrunner,
        swift_module,
        target_module_name = None):
    "Compiles datamodels into mom files."
    output_files = []
    module_name = swift_module or target_module_name or label_name
    processed_origins = {}
    for datamodel_path, files in datamodel_groups.items():
        output_name = _datamodel_output_name(datamodel_path)
        output_rel_path = paths.join("datamodels", parent_dir or "", output_name)

        if datamodel_path.endswith(".xcdatamodeld"):
            output_file = intermediates.directory(
                actions = actions,
                target_name = label_name,
                output_discriminator = output_discriminator,
                dir_name = output_rel_path,
            )
        else:
            output_file = intermediates.file(
                actions = actions,
                target_name = label_name,
                output_discriminator = output_discriminator,
                file_name = output_rel_path,
            )

        input_files = files.to_list()
        processed_origins[_file_identity(output_file)] = tuple([
            _file_identity(f)
            for f in input_files
        ])
        resource_actions.compile_datamodels(
            actions = actions,
            datamodel_path = datamodel_path,
            input_files = input_files,
            mac_exec_group = mac_exec_group,
            module_name = module_name,
            output_file = output_file,
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = xctoolrunner,
        )
        output_files.append(
            (location_enum.resource, parent_dir, depset(direct = [output_file])),
        )

    return struct(
        files = output_files,
        processed_origins = processed_origins,
    )

def _compile_mappingmodels(
        *,
        actions,
        label_name,
        mappingmodel_groups,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        xctoolrunner):
    """Compiles mapping models into cdm files."""
    output_files = []
    processed_origins = {}
    for mappingmodel_path, files in mappingmodel_groups.items():
        compiled_model_name = _mappingmodel_output_name(mappingmodel_path)
        output_file = intermediates.file(
            actions = actions,
            target_name = label_name,
            output_discriminator = output_discriminator,
            file_name = paths.join(parent_dir or "", compiled_model_name),
        )

        input_files = files.to_list()
        processed_origins[_file_identity(output_file)] = tuple([
            _file_identity(f)
            for f in input_files
        ])
        resource_actions.compile_mappingmodel(
            actions = actions,
            input_files = input_files,
            mappingmodel_path = mappingmodel_path,
            mac_exec_group = mac_exec_group,
            output_file = output_file,
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = xctoolrunner,
        )

        output_files.append(
            (location_enum.resource, parent_dir, depset(direct = [output_file])),
        )

    return struct(
        files = output_files,
        processed_origins = processed_origins,
    )

def _asset_catalogs(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        bundle_id,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        primary_icon_name,
        product_type,
        rule_label,
        **_kwargs):
    """Processes asset catalog files."""

    asset_files = files.to_list()

    # Only merge the resulting plist for the top level bundle. For resource
    # bundles, skip generating the plist.
    assets_plist = None
    infoplists = []
    if not parent_dir:
        assets_plist_path = paths.join(parent_dir or "", "xcassets-info.plist")
        assets_plist = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = assets_plist_path,
        )
        infoplists.append(assets_plist)

    assets_dir = intermediates.directory(
        actions = actions,
        target_name = rule_label.name,
        output_discriminator = output_discriminator,
        dir_name = paths.join(parent_dir or "", "xcassets"),
    )

    resource_actions.compile_asset_catalog(
        actions = actions,
        asset_files = asset_files,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_id = bundle_id,
        mac_exec_group = mac_exec_group,
        output_dir = assets_dir,
        output_plist = assets_plist,
        platform_prerequisites = platform_prerequisites,
        primary_icon_name = primary_icon_name,
        product_type = product_type,
        xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
    )

    return struct(
        files = [(location_enum.resource, parent_dir, depset(direct = [assets_dir]))],
        infoplists = infoplists,
    )

def _datamodels(
        *,
        actions,
        apple_mac_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        swift_module,
        target_module_name = None,
        **_kwargs):
    "Processes datamodel related files."
    grouped = _group_datamodel_files(files.to_list())
    processed_origins = {}

    compiled_data_outputs = _compile_datamodels(
        actions = actions,
        datamodel_groups = grouped.datamodel_groups,
        label_name = rule_label.name,
        mac_exec_group = mac_exec_group,
        output_discriminator = output_discriminator,
        parent_dir = parent_dir,
        platform_prerequisites = platform_prerequisites,
        xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
        swift_module = swift_module,
        target_module_name = target_module_name,
    )
    processed_origins.update(compiled_data_outputs.processed_origins)

    compiled_mapping_outputs = _compile_mappingmodels(
        actions = actions,
        label_name = rule_label.name,
        mac_exec_group = mac_exec_group,
        output_discriminator = output_discriminator,
        parent_dir = parent_dir,
        mappingmodel_groups = grouped.mappingmodel_groups,
        platform_prerequisites = platform_prerequisites,
        xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
    )
    processed_origins.update(compiled_mapping_outputs.processed_origins)

    return struct(
        files = compiled_data_outputs.files + compiled_mapping_outputs.files,
        processed_origins = processed_origins,
    )

def _infoplists(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        xplat_exec_group,
        **_kwargs):
    """Processes infoplists.

    If parent_dir is not empty, the files will be treated as resource bundle infoplists and are
    merged into one. If parent_dir is empty (or None), the files are be treated as root level
    infoplist and returned to be processed along with other root plists (e.g. asset catalog
    processing returns a plist that needs to be merged into the root).

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: `struct` of mac tools from the shared Apple toolchain.
        apple_xplat_toolchain_info: `struct` of xplat tools from the shared Apple toolchain.
        files: The infoplist files to process.
        mac_exec_group: The exec group associated with apple_mac_toolchain.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        parent_dir: The path under which the merged Info.plist should be placed for resource bundles.
        platform_prerequisites: Struct containing information on the platform being targeted.
        rule_label: The label of the target being analyzed.
        xplat_exec_group: The exec group associated with apple_xplat_toolchain.
        **_kwargs: Extra parameters forwarded to this support macro.

    Returns:
        A struct containing a `files` field with tuples as described in apple_bundler.bzl, and an
        `infoplists` field with the plists that need to be merged for the root Info.plist
    """
    if parent_dir:
        input_files = files.to_list()
        processed_origins = {}
        out_plist = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = paths.join(parent_dir, _BUNDLE_INFOPLIST_NAME),
        )
        processed_origins[_file_identity(out_plist)] = tuple([
            _file_identity(f)
            for f in input_files
        ])
        resource_actions.merge_resource_infoplists(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            bundle_name_with_extension = paths.basename(parent_dir),
            input_files = input_files,
            mac_exec_group = mac_exec_group,
            output_plist = out_plist,
            platform_prerequisites = platform_prerequisites,
            rule_label = rule_label,
            xplat_exec_group = xplat_exec_group,
        )
        return struct(
            files = [
                (location_enum.resource, parent_dir, depset(direct = [out_plist])),
            ],
            processed_origins = processed_origins,
        )
    else:
        return struct(files = [], infoplists = files.to_list())

def _mlmodels(
        *,
        actions,
        apple_mac_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        **_kwargs):
    """Processes mlmodel files."""

    mlmodel_bundles = []
    infoplists = []
    for file in files.to_list():
        basename = file.basename

        output_bundle = intermediates.directory(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            dir_name = paths.join(parent_dir or "", paths.replace_extension(basename, ".mlmodelc")),
        )
        output_plist = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = paths.join(parent_dir or "", paths.replace_extension(basename, ".plist")),
        )

        resource_actions.compile_mlmodel(
            actions = actions,
            input_file = file,
            mac_exec_group = mac_exec_group,
            output_bundle = output_bundle,
            output_plist = output_plist,
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
        )

        mlmodel_bundles.append(
            (
                location_enum.resource,
                paths.join(parent_dir or "", output_bundle.basename),
                depset(direct = [output_bundle]),
            ),
        )
        infoplists.append(output_plist)

    return struct(
        files = mlmodel_bundles,
        infoplists = infoplists,
    )

def _plists_and_strings(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        xplat_exec_group,
        **_kwargs):
    """Processes plists and string files.

    If compilation mode is `opt`, the plist and strings files are compiled into binary via
    `plisttool` to make them smaller. Otherwise, they are bundled verbatim without intermediate
    copies (non-opt strings validation runs separately in a single batched per-bundle
    `ValidateStrings` validation action).

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: `struct` of mac tools from the shared Apple toolchain.
        apple_xplat_toolchain_info: `struct` of xplat tools from the shared Apple toolchain.
        files: The plist or string files to process.
        mac_exec_group: The exec group associated with apple_mac_toolchain.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        parent_dir: The path under which the files should be placed.
        platform_prerequisites: Struct containing information on the platform being targeted.
        rule_label: The label of the target being analyzed.
        xplat_exec_group: The exec group associated with apple_xplat_toolchain.
        **_kwargs: Extra parameters forwarded to this support macro.

    Returns:
        A struct containing a `files` field with tuples as described in apple_bundler.bzl.
    """
    is_opt = platform_prerequisites.config_vars["COMPILATION_MODE"] == "opt"
    if not is_opt:
        return _noop(
            parent_dir = parent_dir,
            files = files,
        )

    plist_files = []
    processed_origins = {}
    for file in files.to_list():
        plist_file = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = paths.join(parent_dir or "", file.basename),
        )
        processed_origins[_file_identity(plist_file)] = (_file_identity(file),)
        resource_actions.compile_plist(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            input_file = file,
            mac_exec_group = mac_exec_group,
            output_file = plist_file,
            platform_prerequisites = platform_prerequisites,
            rule_label = rule_label,
            xplat_exec_group = xplat_exec_group,
        )
        plist_files.append(plist_file)

    return struct(
        files = [
            (location_enum.resource, parent_dir, depset(direct = plist_files)),
        ],
        processed_origins = processed_origins,
    )

def _pngs(
        *,
        actions,
        files,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        **_kwargs):
    """Register PNG processing actions.

    The PNG files will be copied using `pngcopy` to make them smaller.

    Args:
        actions: The actions provider from `ctx.actions`.
        files: The PNG files to process.
        output_discriminator: A string to differentiate between different target intermediate files
            or `None`.
        parent_dir: The path under which the images should be placed.
        platform_prerequisites: Struct containing information on the platform being targeted.
        rule_label: The label of the target being analyzed.
        **_kwargs: Extra parameters forwarded to this support macro.

    Returns:
        A struct containing a `files` field with tuples as described in apple_bundler.bzl.
    """
    png_files = []
    processed_origins = {}
    for file in files.to_list():
        png_path = paths.join(parent_dir or "", file.basename)
        png_file = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = png_path,
        )
        processed_origins[_file_identity(png_file)] = (_file_identity(file),)
        resource_actions.copy_png(
            actions = actions,
            input_file = file,
            output_file = png_file,
            platform_prerequisites = platform_prerequisites,
        )
        png_files.append(png_file)

    return struct(
        files = [
            (location_enum.resource, parent_dir, depset(direct = png_files)),
        ],
        processed_origins = processed_origins,
    )

def _storyboards(
        *,
        actions,
        apple_mac_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        swift_module,
        target_module_name = None,
        **_kwargs):
    """Processes storyboard files."""
    swift_module = swift_module or target_module_name or rule_label.name

    # First, compile all the storyboard files and collect the output folders.
    compiled_storyboardcs = []
    for storyboard in files.to_list():
        storyboardc_path = paths.join(
            # We append something at the end of the name to avoid having X.lproj names in the path.
            # It seems like ibtool will output with different paths depending on whether it is part
            # of a localization bundle. By appending something at the end, we avoid having X.lproj
            # directory names in ibtool's arguments. This is not the case from the storyboard
            # linking action, so we do not change the path there.
            (parent_dir or "") + "_storyboardc",
            _storyboard_output_name(storyboard),
        )
        storyboardc_dir = intermediates.directory(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            dir_name = storyboardc_path,
        )
        resource_actions.compile_storyboard(
            actions = actions,
            input_file = storyboard,
            mac_exec_group = mac_exec_group,
            output_dir = storyboardc_dir,
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
            swift_module = swift_module,
        )
        compiled_storyboardcs.append(storyboardc_dir)

    # Then link all the output folders into one folder, which will then be the
    # folder to be bundled.
    linked_storyboard_dir = intermediates.directory(
        actions = actions,
        target_name = rule_label.name,
        output_discriminator = output_discriminator,
        dir_name = paths.join("storyboards", parent_dir or "", swift_module or ""),
    )
    resource_actions.link_storyboards(
        actions = actions,
        mac_exec_group = mac_exec_group,
        output_dir = linked_storyboard_dir,
        platform_prerequisites = platform_prerequisites,
        xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
        storyboardc_dirs = compiled_storyboardcs,
    )
    return struct(
        files = [
            (location_enum.resource, parent_dir, depset(direct = [linked_storyboard_dir])),
        ],
    )

def _texture_atlases(
        *,
        actions,
        files,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        **_kwargs):
    """Processes texture atlas files."""
    atlases_groups = _group_texture_atlas_files(files.to_list())

    atlasc_files = []
    for atlas_path, files in atlases_groups.items():
        atlasc_path = paths.join(
            parent_dir or "",
            _texture_atlas_output_name(atlas_path),
        )
        atlasc_dir = intermediates.directory(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            dir_name = atlasc_path,
        )
        resource_actions.compile_texture_atlas(
            actions = actions,
            input_files = files,
            input_path = atlas_path,
            output_dir = atlasc_dir,
            platform_prerequisites = platform_prerequisites,
        )
        atlasc_files.append(atlasc_dir)

    return struct(
        files = [
            (location_enum.resource, parent_dir, depset(direct = atlasc_files)),
        ],
    )

def _xibs(
        *,
        actions,
        apple_mac_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        swift_module,
        target_module_name = None,
        **_kwargs):
    """Processes Xib files."""
    swift_module = swift_module or target_module_name or rule_label.name
    nib_files = []
    for file in files.to_list():
        basename = paths.replace_extension(file.basename, "")
        out_path = paths.join("nibs", parent_dir or "", basename)
        out_dir = intermediates.directory(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            dir_name = out_path,
        )
        resource_actions.compile_xib(
            actions = actions,
            mac_exec_group = mac_exec_group,
            input_file = file,
            output_dir = out_dir,
            platform_prerequisites = platform_prerequisites,
            xctoolrunner = apple_mac_toolchain_info.xctoolrunner_alternative,
            swift_module = swift_module,
        )
        nib_files.append(out_dir)

    return struct(files = [(location_enum.resource, parent_dir, depset(direct = nib_files))])

def _noop(
        *,
        parent_dir,
        files,
        **_kwargs):
    """Registers files to be bundled as is."""
    processed_origins = {}
    for file in files.to_list():
        identity = _file_identity(file)
        processed_origins[identity] = (identity,)
    return struct(
        files = [(location_enum.resource, parent_dir, files)],
        processed_origins = processed_origins,
    )

def _mergeable_strings(
        *,
        actions,
        apple_mac_toolchain_info,
        apple_xplat_toolchain_info,
        files,
        mac_exec_group,
        output_discriminator,
        parent_dir,
        platform_prerequisites,
        rule_label,
        xplat_exec_group,
        **_kwargs):
    """Merges mergeable strings into a single file."""
    merged = []

    # Group the mergeable strings files by table name.
    # ["a/baz.mergeable.strings", "a/qux.mergeable.strings"] ->
    # {"baz.strings": ["a/baz.mergeable.strings"],
    #  "qux.strings": ["a/qux.mergeable.strings"]}
    mergeable_tables = _group_mergeable_strings_by_table(files.to_list())

    for table_name, table_files in mergeable_tables.items():
        merged_strings_file = intermediates.file(
            actions = actions,
            target_name = rule_label.name,
            output_discriminator = output_discriminator,
            file_name = paths.join("merged_strings", parent_dir or "", table_name),
        )
        plisttool_control = struct(
            binary = True,
            output = merged_strings_file.path,
            plists = [f.path for f in table_files],
            skip_substitutions = True,
            target = str(rule_label),
        )

        resource_actions.plisttool_action(
            actions = actions,
            apple_mac_toolchain_info = apple_mac_toolchain_info,
            apple_xplat_toolchain_info = apple_xplat_toolchain_info,
            control = plisttool_control,
            inputs = table_files,
            mac_exec_group = mac_exec_group,
            mnemonic = "MergeStrings",
            outputs = [merged_strings_file],
            platform_prerequisites = platform_prerequisites,
            xplat_exec_group = xplat_exec_group,
        )

        merged.append((location_enum.resource, parent_dir, depset([merged_strings_file])))

    return struct(files = merged)

# Central registry of `AppleResourceInfo` buckets processed by `resources_bundling_task`.
#
# Each entry defines:
#   - `cacheable`: Whether the resource aspect may pre-compile files in this bucket ahead of
#     bundling (`CACHEABLE_PROVIDER_FIELD_TO_ACTION` in `apple/internal/resources.bzl`).
#   - `output_units`: Function `(*, parent_dir, swift_module, files)` accepting a `depset` or `list`
#     of files and describing the compiled bundle output units (each with a `list` in `unit.files`)
#     and destination paths produced for a bucket tuple.
#   - `process`: Processor function registered during bundling.
#   - `requires_swift_module`: Whether `process` requires the `swift_module` keyword argument.
#
# Insertion order is significant: derived dispatch tables preserve this order.
_RESOURCE_BUCKETS = {
    "asset_catalogs": struct(
        cacheable = False,
        output_units = _asset_catalog_output_units,
        process = _asset_catalogs,
        requires_swift_module = False,
    ),
    "datamodels": struct(
        cacheable = True,
        output_units = _datamodel_output_units,
        process = _datamodels,
        requires_swift_module = True,
    ),
    "infoplists": struct(
        cacheable = True,
        output_units = _infoplist_output_units,
        process = _infoplists,
        requires_swift_module = False,
    ),
    "mergeable_strings": struct(
        cacheable = False,
        output_units = _mergeable_strings_output_units,
        process = _mergeable_strings,
        requires_swift_module = False,
    ),
    "plists": struct(
        cacheable = True,
        output_units = _per_file_output_units,
        process = _plists_and_strings,
        requires_swift_module = False,
    ),
    "pngs": struct(
        cacheable = True,
        output_units = _per_file_output_units,
        process = _pngs,
        requires_swift_module = False,
    ),
    "processed": struct(
        cacheable = False,
        output_units = _per_file_output_units,
        process = _noop,
        requires_swift_module = False,
    ),
    "storyboards": struct(
        cacheable = False,
        output_units = _storyboard_output_units,
        process = _storyboards,
        requires_swift_module = True,
    ),
    "strings": struct(
        cacheable = True,
        output_units = _per_file_output_units,
        process = _plists_and_strings,
        requires_swift_module = False,
    ),
    "texture_atlases": struct(
        cacheable = False,
        output_units = _texture_atlas_output_units,
        process = _texture_atlases,
        requires_swift_module = False,
    ),
    "unprocessed": struct(
        cacheable = False,
        output_units = _unprocessed_output_units,
        process = _noop,
        requires_swift_module = False,
    ),
    "xibs": struct(
        cacheable = False,
        output_units = _xib_output_units,
        process = _xibs,
        requires_swift_module = True,
    ),
}

resources_support = struct(
    asset_catalog_output_name = _ASSET_CATALOG_OUTPUT_NAME,
    asset_catalogs = _asset_catalogs,
    buckets = _RESOURCE_BUCKETS,
    bundle_infoplist_name = _BUNDLE_INFOPLIST_NAME,
    datamodel_output_name = _datamodel_output_name,
    datamodels = _datamodels,
    file_identity = _file_identity,
    group_datamodel_files = _group_datamodel_files,
    group_mergeable_strings_by_table = _group_mergeable_strings_by_table,
    group_texture_atlas_files = _group_texture_atlas_files,
    infoplists = _infoplists,
    mappingmodel_output_name = _mappingmodel_output_name,
    mergeable_strings = _mergeable_strings,
    mlmodels = _mlmodels,
    noop = _noop,
    plists_and_strings = _plists_and_strings,
    pngs = _pngs,
    storyboard_output_name = _storyboard_output_name,
    storyboards = _storyboards,
    texture_atlas_output_name = _texture_atlas_output_name,
    texture_atlases = _texture_atlases,
    xibs = _xibs,
)
