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

"""Validation and scoping helpers for App Intents skills bundles."""

load("@bazel_skylib//lib:paths.bzl", "paths")

visibility([
    "@build_bazel_rules_apple//apple/internal/...",
    "@build_bazel_rules_apple//test/...",
])

_MIN_XCODE_VERSION = apple_common.dotted_version("27.3")

_UNSUPPORTED_PLATFORMS = (
    "tvos",
    "watchos",
)

_SKILLS_PLATFORM_GATING_DOCS = ""
_SKILLS_XCODE_GATING_DOCS = ""

def _validate_skill_file(*, basename, is_directory, label, short_path):
    """Validates a candidate `SKILL.md` file and extracts its skill directory name.

    Args:
        basename: The file basename (e.g., `f.basename`).
        is_directory: Whether the artifact is a directory (TreeArtifact).
        label: The label of the declaring `apple_skills_bundle` target.
        short_path: The repository-relative short path (e.g., `f.short_path`).

    Returns:
        A struct with `name` (String or None) and `error` (String or None).
    """
    if is_directory:
        return struct(
            error = (
                "Error in {label}: apple_skills_bundle does not accept directory artifacts " +
                "('{short_path}'). Provide individual '<skill-name>/SKILL.md' files instead."
            ).format(
                label = label,
                short_path = short_path,
            ),
            name = None,
        )

    if basename != "SKILL.md":
        return struct(
            error = (
                "Error in {label}: Expected a file named 'SKILL.md', but got '{short_path}'."
            ).format(
                label = label,
                short_path = short_path,
            ),
            name = None,
        )

    parts = short_path.split("/")
    if parts[0] == ".." and len(parts) <= 3:
        return struct(
            error = (
                "Error in {label}: Skill file '{short_path}' must be placed inside a " +
                "'<skill-name>/SKILL.md' directory, not directly at a repository root."
            ).format(
                label = label,
                short_path = short_path,
            ),
            name = None,
        )

    parent_dir = paths.dirname(short_path)
    skill_name = paths.basename(parent_dir)
    if skill_name in ("", ".", ".."):
        return struct(
            error = (
                "Error in {label}: Skill file '{short_path}' must be placed inside a " +
                "'<skill-name>/SKILL.md' directory."
            ).format(
                label = label,
                short_path = short_path,
            ),
            name = None,
        )

    if skill_name.lower() == "skills":
        return struct(
            error = (
                "Error in {label}: Skill file '{short_path}' cannot use the reserved parent " +
                "directory name '{skill_name}'. Place it under '<skill-name>/SKILL.md' " +
                "(for example, 'Skills/<skill-name>/SKILL.md')."
            ).format(
                label = label,
                short_path = short_path,
                skill_name = skill_name,
            ),
            name = None,
        )

    return struct(
        error = None,
        name = skill_name,
    )

def _dedup_and_validate_skills(*, label, skills):
    """Deduplicates identical `SKILL.md` files and rejects case-insensitive skill name collisions.

    Args:
        label: The label of the target performing validation (used in error messages).
        skills: A list of skill structs with `name`, `file` (with `short_path`), and `owner`.

    Returns:
        A struct with `skills` (sorted deduplicated list or None) and `error` (String or None).
    """
    sorted_skills = sorted(
        skills,
        key = lambda s: (s.name.lower(), s.file.short_path, s.owner),
    )
    seen_by_lower_name = {}
    deduped = []

    for skill in sorted_skills:
        key = skill.name.lower()
        existing = seen_by_lower_name.get(key)
        if existing != None:
            if existing.file.short_path == skill.file.short_path:
                continue
            return struct(
                error = """\
Error: Duplicate App Intents skill name (case-insensitive) in {label}:
- '{name1}' ({path1}) from {owner1}
- '{name2}' ({path2}) from {owner2}

Each skill in a bundle must have a unique case-insensitive directory name.\
""".format(
                    label = label,
                    name1 = existing.name,
                    name2 = skill.name,
                    owner1 = existing.owner,
                    owner2 = skill.owner,
                    path1 = existing.file.short_path,
                    path2 = skill.file.short_path,
                ),
                skills = None,
            )
        seen_by_lower_name[key] = skill
        deduped.append(skill)

    return struct(
        error = None,
        skills = deduped,
    )

def _collect_reachable_metadata_bundle_inputs(
        *,
        main_metadata_bundle_input,
        static_metadata_bundle_inputs):
    """Collects metadata bundle inputs reachable from the main module via direct hinted deps.

    Assumes `static_metadata_bundle_inputs` is in postorder (dependencies before dependents), as
    produced by `_find_exclusively_owned_metadata_bundle_inputs` after `avoid_owners` filtering.
    Performs a single O(N) reverse-postorder walk over `direct_app_intents_modules`.

    Args:
        main_metadata_bundle_input: The sole exclusively owned main metadata bundle input struct.
        static_metadata_bundle_inputs: Postorder list of exclusively owned static metadata bundle
            input structs.

    Returns:
        A list containing `main_metadata_bundle_input` followed by all reachable static metadata
        bundle input structs.
    """
    reachable = [main_metadata_bundle_input]
    needed_modules = set(main_metadata_bundle_input.direct_app_intents_modules)

    for static_input in reversed(static_metadata_bundle_inputs):
        if static_input.module_name in needed_modules:
            reachable.append(static_input)
            for dep_module in static_input.direct_app_intents_modules:
                needed_modules.add(dep_module)

    return reachable

def _validate_platform_for_skills(*, label, own_skills, platform_type):
    """Rejects non-empty skills bundles on unsupported Apple platforms (watchOS and tvOS).

    Args:
        label: The label of the bundling target.
        own_skills: List of deduplicated skill structs owned by this bundle.
        platform_type: The target Apple platform type string (e.g., `"ios"`, `"watchos"`).

    Returns:
        An error message string if unsupported, or `None` if valid.
    """
    if own_skills and platform_type in _UNSUPPORTED_PLATFORMS:
        skill_names = ", ".join(sorted([s.name for s in own_skills]))
        return ("""\
Error: App Intents skills bundles are not supported on {platform_type} (found {count} skill(s) in \
{label}: {skill_names}).

App Intents skills are supported on iOS, macOS, and visionOS. If this library is shared with \
{platform_type}, use select() on apple_skills_bundle to omit skills on unsupported platforms.\
""".format(
            count = len(own_skills),
            label = label,
            platform_type = platform_type,
            skill_names = skill_names,
        ) + _SKILLS_PLATFORM_GATING_DOCS)
    return None

def _validate_cross_bundle_skills(*, embedded_owned_skills, label, own_skills):
    """Verifies that skill names are unique across a bundle and its embedded bundles.

    Diamond-embedded frameworks exposing the exact same `(name.lower(), bundle_label, short_path)`
    entry through multiple paths are deduplicated without error. Different bundles exposing the
    same case-insensitive skill name (even from the same source `SKILL.md` file) fail loudly.

    Args:
        embedded_owned_skills: List of structs `(bundle_label, name, short_path)` from embedded
            bundles and non-`.app` macOS `additional_contents`.
        label: The label of the current bundling target.
        own_skills: List of deduplicated skill structs owned directly by the current bundle.

    Returns:
        An error message string if a cross-bundle collision is found, or `None` if valid.
    """
    own_entries = [
        struct(
            bundle_label = str(label),
            name = skill.name,
            short_path = skill.file.short_path,
        )
        for skill in own_skills
    ]
    all_entries = sorted(
        own_entries + embedded_owned_skills,
        key = lambda e: (e.name.lower(), e.bundle_label, e.short_path),
    )

    seen_by_lower_name = {}
    for entry in all_entries:
        key = entry.name.lower()
        existing = seen_by_lower_name.get(key)
        if existing != None:
            if (existing.bundle_label == entry.bundle_label and
                existing.short_path == entry.short_path):
                continue
            return """\
Error: Duplicate App Intents skill name (case-insensitive) found across bundles in {label}:
- '{name1}' ({path1}) owned by {bundle1}
- '{name2}' ({path2}) owned by {bundle2}

Each skill name must be unique across an application and its embedded frameworks and extensions.\
""".format(
                bundle1 = existing.bundle_label,
                bundle2 = entry.bundle_label,
                label = label,
                name1 = existing.name,
                name2 = entry.name,
                path1 = existing.short_path,
                path2 = entry.short_path,
            )
        seen_by_lower_name[key] = entry

    return None

def _validate_xcode_version_for_skills(*, label, own_skills, xcode_version_config):
    """Validates that the configured Xcode version is 27.3 or later when compiling skills.

    Args:
        label: The label of the bundling target.
        own_skills: List of deduplicated skill structs owned by this bundle.
        xcode_version_config: The `XcodeVersionInfo` provider from `platform_prerequisites`.

    Returns:
        An error message string if the Xcode version is below 27.3, or `None` if valid.
    """
    if not own_skills:
        return None
    xcode_version = xcode_version_config.xcode_version()
    if not xcode_version or xcode_version < _MIN_XCODE_VERSION:
        return (
            "Error: Target {label} requires Xcode 27.3 or later to compile App Intents skills " +
            "bundles, but Xcode {xcode_version} is currently configured.\n\n" +
            "Use `xcode_version_at_least` from " +
            "@build_bazel_apple_support//xcode:xcode_version_at_least.bzl to guard " +
            "`apple_skills_bundle` targets or references until Xcode 27.3+ is required for all " +
            "builds."
        ).format(
            label = label,
            xcode_version = xcode_version,
        ) + _SKILLS_XCODE_GATING_DOCS
    return None

skills_bundle_support = struct(
    MIN_XCODE_VERSION = _MIN_XCODE_VERSION,
    UNSUPPORTED_PLATFORMS = _UNSUPPORTED_PLATFORMS,
    collect_reachable_metadata_bundle_inputs = _collect_reachable_metadata_bundle_inputs,
    dedup_and_validate_skills = _dedup_and_validate_skills,
    validate_cross_bundle_skills = _validate_cross_bundle_skills,
    validate_platform_for_skills = _validate_platform_for_skills,
    validate_skill_file = _validate_skill_file,
    validate_xcode_version_for_skills = _validate_xcode_version_for_skills,
)
