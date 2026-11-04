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

"""Datamodel related actions."""

load(
    "@apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "//apple/internal:shared_environment.bzl",
    "shared_environment",
)
load(
    "//apple/internal/utils:xctoolrunner.bzl",
    xctoolrunner_support = "xctoolrunner",
)

def compile_datamodels(
        *,
        actions,
        mac_exec_group,
        datamodel_path,
        input_files,
        module_name,
        output_file,
        platform_prerequisites,
        xctoolrunner,
        sdk_tool_files = []):
    """Creates an action that compiles datamodels.

    Args:
        actions: The actions provider from `ctx.actions`.
        datamodel_path: The path to the directory containing the datamodels.
        input_files: The list of files to process for the given datamodel.
        mac_exec_group: The execution group for Mac tools.
        module_name: The module name to use when compiling the datamodels.
        output_file: The file reference to the compiled datamodel.
        platform_prerequisites: Struct containing information on the platform being targeted.
        xctoolrunner: A files_to_run for the wrapper around the "xcrun" tool.
        sdk_tool_files: Files of Xcode's tools that the action runs, declared as its inputs.
    """
    platform = platform_prerequisites.platform
    platform_name = platform.name_in_plist.lower()
    deployment_target_option = "--%s-deployment-target" % platform_name

    args = [
        "momc",
        deployment_target_option,
        platform_prerequisites.minimum_os,
        "--module",
        module_name,
        xctoolrunner_support.prefixed_path(datamodel_path),
        xctoolrunner_support.prefixed_path(output_file.path),
    ]

    apple_support.run(
        actions = actions,
        apple_fragment = platform_prerequisites.apple_fragment,
        arguments = args,
        env = shared_environment.default_env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        inputs = input_files + sdk_tool_files,
        mnemonic = "MomCompile",
        outputs = [output_file],
        xcode_config = platform_prerequisites.xcode_version_config,
    )

def compile_mappingmodel(
        *,
        actions,
        mac_exec_group,
        input_files,
        mappingmodel_path,
        output_file,
        platform_prerequisites,
        xctoolrunner,
        sdk_tool_files = []):
    """Creates an action that compiles CoreData mapping models.

    Args:
        actions: The actions provider from `ctx.actions`.
        input_files: The list of files to process for the given mapping model.
        mac_exec_group: The execution group for Mac tools.
        mappingmodel_path: The path to the directory containing the mapping model.
        output_file: The file reference to the compiled mapping model.
        platform_prerequisites: Struct containing information on the platform being targeted.
        xctoolrunner: A files_to_run for the wrapper around the "xcrun" tool.
        sdk_tool_files: Files of Xcode's tools that the action runs, declared as its inputs.
    """
    args = actions.args()
    args.add("mapc")
    args.add(xctoolrunner_support.prefixed_path(mappingmodel_path))
    args.add(xctoolrunner_support.prefixed_path(output_file.path))

    apple_support.run(
        actions = actions,
        arguments = [args],
        apple_fragment = platform_prerequisites.apple_fragment,
        env = shared_environment.default_env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        inputs = input_files + sdk_tool_files,
        mnemonic = "MappingModelCompile",
        outputs = [output_file],
        xcode_config = platform_prerequisites.xcode_version_config,
    )

def _output_dir_path(output):
    """Returns the path of the directory that momc generates datamodel files into.

    This function is intended to be used as a `map_each` callback of `Args`.

    Args:
        output: A `File` that is either this directory or a datamodel file generated into it.

    Returns:
        The path of `output` if it is a directory, otherwise the path of its parent directory.
    """
    if output.is_directory:
        return output.path
    return output.dirname

def generate_datamodels(
        *,
        actions,
        mac_exec_group,
        datamodel_path,
        input_files,
        outputs,
        platform_prerequisites,
        xctoolrunner,
        swift_version = None):
    """Creates an action that generates CoreData model class files.

    Args:
        actions: The actions provider from `ctx.actions`.
        mac_exec_group: The execution group for Mac tools.
        datamodel_path: The path to the directory containing the datamodels.
        input_files: The list of files to process for the given datamodel.
        outputs: The list of generated datamodel files, which all have to be direct children of
            the same directory, or a list containing only the directory containing those files.
        platform_prerequisites: Struct containing information on the platform being targeted.
        xctoolrunner: A files_to_run for the wrapper around the "xcrun" tool.
        swift_version: (optional) Target Swift version for generated datamodel classes.
    """
    platform = platform_prerequisites.platform
    platform_name = platform.name_in_plist.lower()
    deployment_target_option = "--%s-deployment-target" % platform_name

    args = actions.args()
    args.add("momc")
    args.add("--action", "generate")
    args.add(deployment_target_option, platform_prerequisites.minimum_os)

    if swift_version:
        args.add("--swift-version", swift_version)

    args.add(xctoolrunner_support.prefixed_path(datamodel_path))
    args.add_all(
        [outputs[0]],
        expand_directories = False,
        format_each = xctoolrunner_support.prefixed_path("%s"),
        map_each = _output_dir_path,
    )

    args.add_all(
        "--xctoolrunner_assert_nonempty_dir",
        [outputs[0]],
        expand_directories = False,
        map_each = _output_dir_path,
    )

    apple_support.run(
        actions = actions,
        apple_fragment = platform_prerequisites.apple_fragment,
        arguments = [args],
        env = shared_environment.default_env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        inputs = input_files,
        mnemonic = "MomGenerate",
        outputs = outputs,
        xcode_config = platform_prerequisites.xcode_version_config,
    )
