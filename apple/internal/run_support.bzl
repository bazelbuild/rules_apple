# Copyright 2017 The Bazel Authors. All rights reserved.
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

"""Common definitions used to make runnable Apple bundling rules."""

load(
    "@build_bazel_rules_apple//apple/internal:outputs.bzl",
    "outputs",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _register_simulator_executable(
        *,
        actions,
        apple_xplat_toolchain_info,
        bundle_extension,
        bundle_name,
        create_runfiles,
        output,
        platform_prerequisites,
        predeclared_outputs,
        runner_template):
    """Registers an action that runs the bundled app in the iOS simulator.

    Args:
      actions: The actions provider from ctx.actions.
      apple_xplat_toolchain_info: An `AppleXPlatToolsToolchainInfo` provider.
      bundle_extension: Extension for the Apple bundle inside the archive.
      bundle_name: The name of the output bundle.
      create_runfiles: A lambda that captures the rule context and forwards arguments to
        `ctx.runfiles(...)`.
      output: The `File` representing where the executable should be generated.
      platform_prerequisites: Struct containing information on the platform being targeted.
      predeclared_outputs: Outputs declared by the owning context. Typically from `ctx.outputs`.
      runner_template: The iOS simulator runner template as a `File`.

    Returns:
      A `runfiles` object containing the bundled archive.
    """

    minimum_os = str(platform_prerequisites.minimum_os)
    platform_type = str(platform_prerequisites.platform_type)
    archive = outputs.archive(
        actions = actions,
        build_settings = apple_xplat_toolchain_info.build_settings,
        bundle_extension = bundle_extension,
        bundle_name = bundle_name,
        predeclared_outputs = predeclared_outputs,
    )

    actions.expand_template(
        output = output,
        is_executable = True,
        template = runner_template,
        substitutions = {
            "%app_name%": bundle_name,
            "%ipa_file%": archive.short_path,
            "%minimum_os%": minimum_os,
            "%platform_type%": platform_type,
            "%sim_device%": "",
            "%sim_os_version%": "",
        },
    )
    return create_runfiles(files = [archive])

def _register_macos_executable(
        *,
        actions,
        archive,
        bundle_name,
        output,
        runner_template):
    """Registers an action that runs the bundled macOS app.

    Args:
      actions: The actions provider from ctx.actions.
      archive: The archive we are registering
      bundle_name: The name of the output bundle.
      output: The `File` representing where the executable should be generated.
      runner_template: The macos runner template as a `File`.
    """

    actions.expand_template(
        output = output,
        is_executable = True,
        template = runner_template,
        substitutions = {
            "%app_name%": bundle_name,
            "%app_path%": archive.short_path,
        },
    )

# Define the loadable module that lists the exported symbols in this file.
run_support = struct(
    register_simulator_executable = _register_simulator_executable,
    register_macos_executable = _register_macos_executable,
)
