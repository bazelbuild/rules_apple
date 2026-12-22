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

"""IBTool related actions."""

load(
    "@apple_support//lib:apple_support.bzl",
    "apple_support",
)
load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    ":ibtoold.bzl",
    "ibtoold",
)

def compile_storyboard(
        *,
        actions,
        mac_exec_group,
        input_file,
        output_dir,
        platform_prerequisites,
        swift_module,
        xctoolrunner):
    """Creates an action that compiles a storyboard.

    Args:
      actions: The actions provider from `ctx.actions`.
      input_file: The storyboard to compile.
      mac_exec_group: The execution group for Mac tools.
      output_dir: The directory where the compiled outputs should be placed.
      platform_prerequisites: Struct containing information on the platform being targeted.
      swift_module: The name of the Swift module to use when compiling the
        storyboard.
      xctoolrunner: A files_to_run for the wrapper around the "xcrun" tool.
    """

    sandboxed = ibtoold.can_run_sandboxed(
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    args = actions.args()
    args.add_all([
        "ibtool",
        "--compilation-directory",
        ibtoold.path_arg(output_dir.dirname, sandboxed = sandboxed),
        "--errors",
        "--warnings",
        "--notices",
        "--auto-activate-custom-fonts",
        "--output-format",
        "human-readable-text",
    ])

    min_os = platform_prerequisites.minimum_os
    families = platform_prerequisites.device_families

    # Standard ibtool options.
    args.add("--minimum-deployment-target", min_os)
    args.add_all(families, before_each = "--target-device")

    args.add_all([
        "--module",
        swift_module,
        ibtoold.path_arg(input_file.path, sandboxed = sandboxed),
    ])

    env, execution_requirements = ibtoold.action_env_and_execution_requirements(
        sandboxed = sandboxed,
    )

    apple_support.run(
        actions = actions,
        arguments = [args],
        apple_fragment = platform_prerequisites.apple_fragment,
        env = env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        execution_requirements = execution_requirements,
        inputs = [input_file],
        mnemonic = "StoryboardCompile",
        outputs = [output_dir],
        xcode_config = platform_prerequisites.xcode_version_config,
    )

def link_storyboards(
        *,
        actions,
        mac_exec_group,
        output_dir,
        platform_prerequisites,
        storyboardc_dirs,
        xctoolrunner):
    """Creates an action that links multiple compiled storyboards.

    Storyboards that reference each other must be linked, and this operation also
    copies them into a directory structure matching that which should appear in
    the final bundle.

    Args:
      actions: The actions provider from `ctx.actions`.
      mac_exec_group: The execution group for Mac tools.
      output_dir: The directory where the linked outputs should be placed.
      platform_prerequisites: Struct containing information on the platform being targeted.
      storyboardc_dirs: A list of `File`s that represent directories containing
        the compiled storyboards.
      xctoolrunner: A files_to_run for the wrapper for the "xcrun" tools.
    """

    min_os = platform_prerequisites.minimum_os
    families = platform_prerequisites.device_families

    sandboxed = ibtoold.can_run_sandboxed(
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    args = actions.args()
    args.add_all([
        "ibtool",
        "--link",
        ibtoold.path_arg(output_dir.path, sandboxed = sandboxed),
    ])

    # Standard ibtool options.
    args.add("--minimum-deployment-target", min_os)
    args.add_all(families, before_each = "--target-device")

    args.add_all(
        storyboardc_dirs,
        expand_directories = False,
        format_each = ibtoold.path_format(sandboxed = sandboxed),
    )

    env, execution_requirements = ibtoold.action_env_and_execution_requirements(
        sandboxed = sandboxed,
    )

    apple_support.run(
        actions = actions,
        arguments = [args],
        apple_fragment = platform_prerequisites.apple_fragment,
        env = env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        execution_requirements = execution_requirements,
        inputs = storyboardc_dirs,
        mnemonic = "StoryboardLink",
        outputs = [output_dir],
        xcode_config = platform_prerequisites.xcode_version_config,
    )

def compile_xib(
        *,
        actions,
        mac_exec_group,
        input_file,
        output_dir,
        platform_prerequisites,
        swift_module,
        xctoolrunner):
    """Creates an action that compiles a Xib file.

    Args:
      actions: The actions provider from `ctx.actions`.
      input_file: The Xib file to compile.
      mac_exec_group: The execution group for Mac tools.
      output_dir: The file reference for the output directory.
      platform_prerequisites: Struct containing information on the platform being targeted.
      swift_module: The name of the Swift module to use when compiling the
        Xib file.
      xctoolrunner: A files_to_run for the wrapper around the "xcrun" tool.
    """

    min_os = platform_prerequisites.minimum_os
    families = platform_prerequisites.device_families

    nib_name = paths.replace_extension(paths.basename(input_file.short_path), ".nib")

    sandboxed = ibtoold.can_run_sandboxed(
        xcode_version_config = platform_prerequisites.xcode_version_config,
    )

    args = actions.args()
    args.add_all([
        "ibtool",
        "--compile",
        ibtoold.path_arg(paths.join(output_dir.path, nib_name), sandboxed = sandboxed),
    ])

    # Standard ibtool options.
    args.add("--minimum-deployment-target", min_os)
    args.add_all(families, before_each = "--target-device")

    args.add_all([
        "--module",
        swift_module,
        ibtoold.path_arg(input_file.path, sandboxed = sandboxed),
    ])

    env, execution_requirements = ibtoold.action_env_and_execution_requirements(
        sandboxed = sandboxed,
    )

    apple_support.run(
        actions = actions,
        arguments = [args],
        apple_fragment = platform_prerequisites.apple_fragment,
        env = env,
        exec_group = mac_exec_group,
        executable = xctoolrunner,
        execution_requirements = execution_requirements,
        inputs = [input_file],
        mnemonic = "XibCompile",
        outputs = [output_dir],
        xcode_config = platform_prerequisites.xcode_version_config,
    )
