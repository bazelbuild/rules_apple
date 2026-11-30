# Copyright 2026 The Bazel Authors. All rights reserved.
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

"""App Intents skills bundle compilation actions."""

load("@bazel_skylib//lib:paths.bzl", "paths")
load("@build_bazel_apple_support//lib:apple_support.bzl", "apple_support")
load("@build_bazel_rules_apple//apple/internal:intermediates.bzl", "intermediates")
load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)

visibility("@build_bazel_rules_apple//apple/internal/...")

def generate_skills_bundle(
        *,
        actions,
        apple_mac_toolchain_info,
        label,
        mac_exec_group,
        output_discriminator = None,
        platform_prerequisites,
        skills):
    """Stages validated `SKILL.md` files and compiles them into `Skills.skillsc`.

    Args:
        actions: The actions provider from `ctx.actions`.
        apple_mac_toolchain_info: `struct` of tools from the shared Apple Mac toolchain.
        label: Label for the current bundling target (`ctx.label`).
        mac_exec_group: A String. The exec_group for actions using the mac toolchain.
        output_discriminator: An optional string to differentiate intermediate files for multi-slice
            bundles, or `None`.
        platform_prerequisites: Struct containing information on the platform being targeted.
        skills: Non-empty, deduplicated list of skill structs `(name, file, owner)`.

    Returns:
        A File referencing the compiled `Skills.skillsc` binary plist artifact.
    """
    staged_files = []
    for skill in skills:
        # Stage each leaf SKILL.md via zero-action symlink inside real Skills/<name>/ directories.
        # Symlinking the <name> directory itself causes appintentsskillsprocessor to silently emit
        # an empty Skills.skillsc file.
        staged_file = intermediates.file(
            actions = actions,
            target_name = label.name,
            output_discriminator = output_discriminator,
            file_name = paths.join(
                "skills_staging",
                "Skills.skillsbundle",
                "Skills",
                skill.name,
                "SKILL.md",
            ),
        )
        actions.symlink(
            output = staged_file,
            target_file = skill.file,
        )
        staged_files.append(staged_file)

    # Derive ".../skills_staging/Skills.skillsbundle" from the staged leaf path:
    # .../skills_staging/Skills.skillsbundle/Skills/<skill.name>/SKILL.md
    staged_bundle_dir = paths.dirname(paths.dirname(paths.dirname(staged_files[0].path)))

    # Declare Skills.skillsc outside the Metadata.appintents TreeArtifact prefix to avoid action
    # output prefix overlap with appintentsmetadataprocessor's Metadata.appintents TreeArtifact.
    out_skillsc = intermediates.file(
        actions = actions,
        target_name = label.name,
        output_discriminator = output_discriminator,
        file_name = paths.join("skills_compiled", "Skills.skillsc"),
    )

    args = actions.args()
    args.add("passthrough-commands")
    args.add("appintentsskillsprocessor")
    args.add("--skillsbundle", staged_bundle_dir)
    args.add("--output", out_skillsc.dirname)

    apple_support.run(
        actions = actions,
        apple_platform_info = platform_prerequisites.apple_platform_info,
        arguments = [args],
        env = shared_environment.default_env,
        executable = apple_mac_toolchain_info.xctoolrunner_alternative,
        exec_group = mac_exec_group,
        inputs = depset(staged_files),
        mnemonic = "AppIntentsSkillsProcessor",
        outputs = [out_skillsc],
        progress_message = "Processing App Intents skills bundle for {}".format(label),
        xcode_config = platform_prerequisites.xcode_version_config,
        xcode_path_resolve_level = apple_support.xcode_path_resolve_level.none,
    )

    return out_skillsc
