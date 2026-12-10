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

"""AppIntents intents related actions."""

load("@apple_support//lib:apple_support.bzl", "apple_support")
load("//apple/internal:intermediates.bzl", "intermediates")
load("//apple/internal:shared_environment.bzl", "shared_environment")

# Maps the strings passed in to the "families" attribute to the string represention used as an input
# for the App Intents Metadata Processor tool.
_PLATFORM_TYPE_TO_PLATFORM_FAMILY = {
    "ios": "iOS",
    "macos": "macOS",
    "tvos": "tvOS",
    "watchos": "watchOS",
    "visionos": "xrOS",
}

def _file_list_args(*, actions, files):
    """Returns `Args` that expand to the path of a file listing `files`, one per line.

    The file is for appintentsmetadataprocessor's `--*-list` flags. One flag per file can exceed
    ARG_MAX for large modules.
    """
    file_list_args = actions.args()
    file_list_args.add_all(files)
    file_list_args.set_param_file_format("multiline")
    file_list_args.use_param_file("%s", use_always = True)
    return file_list_args

def generate_app_intents_metadata_bundle(
        *,
        actions,
        mac_exec_group,
        apple_fragment,
        bundle_id,
        constvalues_files,
        direct_app_intents_modules,
        embedded_metadata_bundles,
        intents_module_name,
        label,
        main_bundle_output,
        owner,
        platform_prerequisites,
        source_files,
        target_triples,
        xcode_version_config,
        json_tool,
        sdk_tool_files = []):
    """Process and generate AppIntents metadata bundle (Metadata.appintents).

    Args:
        actions: The actions provider from `ctx.actions`.
        mac_exec_group: The execution group for Mac tools.
        apple_fragment: An Apple fragment (ctx.fragments.apple).
        bundle_id: The bundle ID of the target.
        constvalues_files: List of swiftconstvalues files generated from Swift source files
            implementing the AppIntents protocol.
        direct_app_intents_modules: Metadata outputs from direct static Swift module dependencies.
        embedded_metadata_bundles: Depset of metadata bundles provided by embedded targets.
        intents_module_name: Name of the Swift module whose intents are being processed.
        label: Label for the current target (`ctx.label`).
        main_bundle_output: Whether the resulting bundle is packaged in the top-level target.
        owner: Label of the Swift target that defines this module, as a string.
        platform_prerequisites: Struct containing information on the platform being targeted.
        source_files: List of Swift source files implementing the AppIntents protocol.
        target_triples: List of Apple target triples from `CcToolchainInfo` providers.
        xcode_version_config: The `apple_common.XcodeVersionConfig` provider from the current ctx.
        json_tool: A `files_to_run` wrapping Python's `json.tool` module
            (https://docs.python.org/3.5/library/json.html#module-json.tool) for deterministic
            JSON handling.
        sdk_tool_files: Files of Xcode's tools that the action runs, declared as its inputs.
    Returns:
        A metadata entry for AppIntentsBundleInfo.owned_metadata_bundles.
    """

    output = intermediates.directory(
        actions = actions,
        target_name = label.name,
        output_discriminator = None,
        dir_name = "Metadata.appintents" if main_bundle_output else "static/{}.appintents/Metadata.appintents".format(intents_module_name),
    )

    args = actions.args()
    args.add("xcrun")
    args.add("appintentsmetadataprocessor")

    # FB347041279: Though this is not required for --compile-time-extraction, which is the only
    # valid mode for extracting app intents metadata in Xcode 15.3, a string value is still
    # required by the appintentsmetadataprocessor.
    args.add("--binary-file", "/bazel_rules_apple/fakepath")

    args.add("--module-name", intents_module_name)
    args.add("--output", output.dirname)
    transitive_inputs = [depset(source_files)]
    args.add("--sdk-root", apple_support.path_placeholders.sdkroot())
    platform_type_string = str(platform_prerequisites.platform_type)
    platform_family = _PLATFORM_TYPE_TO_PLATFORM_FAMILY[platform_type_string]
    args.add("--platform-family", platform_family)
    args.add("--deployment-target", platform_prerequisites.minimum_os)
    args.add_all(target_triples, before_each = "--target-triple")
    transitive_inputs.append(depset(constvalues_files))
    transitive_inputs.append(depset(sdk_tool_files))
    args.add("--compile-time-extraction")

    # Read the build version from the fourth component of the Xcode version.
    xcode_version_split = str(xcode_version_config.xcode_version()).split(".")
    if len(xcode_version_split) < 4:
        fail("""\
Internal Error: Expected xcode_config to report the Xcode version with the build version as the \
fourth component of the full version string, but instead found {xcode_version_string}. Please file \
an issue with the Apple BUILD rules with repro steps.
""".format(
            xcode_version_string = str(xcode_version_config.xcode_version()),
        ))
    args.add("--xcode-version", xcode_version_split[3])
    if xcode_version_config.xcode_version() >= apple_common.dotted_version("16.1"):
        args.add("--bundle-identifier", bundle_id)

    metadata_file_lists = []
    if embedded_metadata_bundles and xcode_version_config.xcode_version() >= apple_common.dotted_version("16.0"):
        packaged_bundles = [entry for entry in embedded_metadata_bundles.to_list() if entry.should_include_in_bundle]
        if packaged_bundles:
            metadata_file_lists.append(("--metadata-file-list", packaged_bundles))
    if direct_app_intents_modules:
        metadata_file_lists.append(("--static-metadata-file-list", direct_app_intents_modules))

    dependency_metadata_args = []
    for flag, bundles in metadata_file_lists:
        bundle_files = [entry.bundle for entry in bundles]
        transitive_inputs.append(depset(bundle_files))
        dependency_metadata_args.extend([
            flag,
            _file_list_args(actions = actions, files = [
                bundle_file.path + "/extract.actionsdata"
                for bundle_file in bundle_files
            ]),
        ])

    json_tool_path = json_tool.executable.path

    apple_support.run_shell(
        actions = actions,
        apple_fragment = apple_fragment,
        arguments = [
            args,
        ] + dependency_metadata_args + [
            "--source-file-list",
            _file_list_args(actions = actions, files = source_files),
            "--swift-const-vals-list",
            _file_list_args(actions = actions, files = constvalues_files),
        ],
        env = shared_environment.default_env,
        command = '''\
set -euo pipefail

# sorts JSON file keys for deterministic output
sort_json_file() {{
    local original_file="$1"
    local temp_file="${{original_file}}.sorted"

    # Sort the JSON file keys
    "{json_tool_path}" --compact --sort-keys "$original_file" > "$temp_file"
    # Replace original with sorted version
    mv "$temp_file" "$original_file"
}}

# SDKROOT from DEVELOPER_DIR when Bazel doesn't set it.
SDKROOT="${{SDKROOT:-$DEVELOPER_DIR/Platforms/$APPLE_SDK_PLATFORM.platform/Developer/SDKs/$APPLE_SDK_PLATFORM.sdk}}"

exit_status=0
output=$($@ --sdk-root "$SDKROOT" --toolchain-dir "$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain" 2>&1) || exit_status=$?

# The Metadata.appintents/extract.actionsdata and version.json outputs are json
# files with non-deterministic keys order.
# Here we sort their keys to ensure that the output is deterministic.
# This should be removed once the issue is fixed (FB19585633).
actionsdata_file="{output_dir}/extract.actionsdata"
version_file="{output_dir}/version.json"

# Sort both JSON files to ensure deterministic output
sort_json_file "$version_file"
sort_json_file "$actionsdata_file"

# Set write permission to allow rewriting files
chmod +w "$version_file" "$actionsdata_file"

# Restore read-only permission
chmod -w "$version_file" "$actionsdata_file"

if [[ "$exit_status" -ne 0 ]]; then
  echo "$output" >&2
  exit $exit_status
elif [[ "$output" == *error:* ]]; then
  echo "$output" >&2
  exit 1
elif [[ "$output" == *"skipping writing output"* ]]; then
  echo "$output" >&2
  exit 1
fi
'''.format(
            output_dir = output.path,
            json_tool_path = json_tool_path,
        ),
        exec_group = mac_exec_group,
        inputs = depset(transitive = transitive_inputs),
        tools = [json_tool],
        outputs = [output],
        mnemonic = "AppIntentsMetadataProcessor",
        xcode_config = xcode_version_config,
    )

    return struct(
        bundle = output,
        module_name = intents_module_name,
        owner = owner,
        should_include_in_bundle = main_bundle_output,
    )

def generate_app_intents_nl_training_assets(
        *,
        actions,
        apple_fragment,
        bundle_id,
        infoplist,
        label,
        lproj_dirs,
        lproj_files,
        mac_exec_group,
        metadata_bundle,
        nl_training_tool,
        resource_trees,
        xcode_version_config,
        sdk_tool_files = []):
    """Generates the App Shortcuts Flexible Matching assets (`<locale>.lproj/nlu.appintents`).

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_fragment: An Apple fragment (ctx.fragments.apple).
        bundle_id: The bundle ID of the target.
        infoplist: The merged root Info.plist of the target.
        label: Label for the current target (`ctx.label`).
        lproj_dirs: Names of the `.lproj` directories in the bundle's resources.
        lproj_files: List of (lproj_dir, File) tuples for strings files the tool reads.
        mac_exec_group: The execution group for Mac tools.
        metadata_bundle: The Metadata.appintents directory for the target.
        nl_training_tool: A `files_to_run` for the App Intents NL training tool.
        resource_trees: List of (resource-relative parent directory, tree File) tuples that may
            contain localized strings. A parent of "." denotes the resources root.
        xcode_version_config: The `apple_common.XcodeVersionConfig` provider from the current ctx.
        sdk_tool_files: Files of Xcode's tools that the action runs, declared as its inputs.
    Returns:
        A directory with the assets, laid out relative to the bundle's resources directory.
    """
    output = intermediates.directory(
        actions = actions,
        target_name = label.name,
        output_discriminator = None,
        dir_name = "AppShortcutsFlexibleMatching",
    )

    args = actions.args()
    args.add("--bundle-id", bundle_id)
    args.add("--infoplist", infoplist)
    args.add("--metadata", metadata_bundle.path)
    args.add("--output", output.path)
    args.add_all(lproj_dirs, before_each = "--lproj")
    for lproj_dir, file in lproj_files:
        args.add("--lproj-file", lproj_dir)
        args.add(file)
    for parent_dir, tree in resource_trees:
        args.add("--resource-tree", parent_dir)
        args.add(tree.path)

    apple_support.run(
        actions = actions,
        apple_fragment = apple_fragment,
        arguments = [args],
        exec_group = mac_exec_group,
        executable = nl_training_tool,
        inputs = [infoplist, metadata_bundle] + [f for _, f in lproj_files] + [f for _, f in resource_trees] + sdk_tool_files,
        mnemonic = "AppIntentsNLTraining",
        outputs = [output],
        xcode_config = xcode_version_config,
    )

    return output
