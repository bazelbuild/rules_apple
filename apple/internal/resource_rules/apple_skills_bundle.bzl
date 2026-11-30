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

"""Implementation of the `apple_skills_bundle` rule."""

load(
    "@build_bazel_rules_apple//apple/internal:skills_bundle_support.bzl",
    "skills_bundle_support",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:app_intents_info.bzl",
    "AppleSkillsBundleInfo",
)

visibility("@build_bazel_rules_apple//apple/...")

_SKILLS_GATING_DOCS_LINK = ""

def _apple_skills_bundle_impl(ctx):
    """Validates and collects App Intents `SKILL.md` files without registering actions."""
    direct_skills = []
    owner = str(ctx.label)

    for target in ctx.attr.skills:
        for f in target[DefaultInfo].files.to_list():
            result = skills_bundle_support.validate_skill_file(
                basename = f.basename,
                is_directory = f.is_directory,
                label = ctx.label,
                short_path = f.short_path,
            )
            if result.error:
                fail(result.error)
            direct_skills.append(struct(
                file = f,
                name = result.name,
                owner = owner,
            ))

    all_skills = depset(
        direct = direct_skills,
        transitive = [
            dep[AppleSkillsBundleInfo].skills
            for dep in ctx.attr.deps
        ],
    ).to_list()

    dedup_result = skills_bundle_support.dedup_and_validate_skills(
        label = ctx.label,
        skills = all_skills,
    )
    if dedup_result.error:
        fail(dedup_result.error)

    return [
        AppleSkillsBundleInfo(
            skills = depset(dedup_result.skills),
        ),
    ]

apple_skills_bundle = rule(
    implementation = _apple_skills_bundle_impl,
    attrs = {
        "deps": attr.label_list(
            allow_empty = True,
            providers = [AppleSkillsBundleInfo],
            doc = """
Other `apple_skills_bundle` targets whose skills should be composed into this target. Duplicate
references to the same `SKILL.md` file are deduplicated; different files resolving to the same
skill name (case-insensitive) fail at analysis time.
""",
        ),
        "skills": attr.label_list(
            allow_empty = True,
            allow_files = ["SKILL.md"],
            doc = """
Individual `<skill-name>/SKILL.md` files to include in this skills bundle. Each skill's name is
derived from its immediate parent directory name (for example, `meal-planning/SKILL.md` or
`Skills.skillsbundle/Skills/meal-planning/SKILL.md` both register the skill `meal-planning`).
Directory artifacts, non-`SKILL.md` files, repository-root `SKILL.md` files without a skill
directory, and files placed directly under a `Skills/` directory without a `<skill-name>/`
subdirectory are rejected.

Both `skills` and `deps` may be empty (for example, when conditionally excluding skills via
`select()` on unsupported platforms such as watchOS or tvOS, or when guarding skills for Xcode
27.3+ with `xcode_version_at_least` from
`@build_bazel_apple_support//xcode:xcode_version_at_least.bzl`).""" + _SKILLS_GATING_DOCS_LINK,
        ),
    },
    provides = [AppleSkillsBundleInfo],
    doc = """
Collects and validates App Intents `SKILL.md` files to be compiled into
`Metadata.appintents/Skills.skillsc` (requires Xcode 27.3+ on iOS, macOS, and visionOS).

Attach `apple_skills_bundle` targets via `aspect_hints` on a `swift_library` target alongside
`app_intents_hint` or `shared_library_app_intents_hint`. Skills attached to a shared library are
included in a bundle when that library is reachable from the bundle's main App Intents module via
direct `deps` links between hinted Swift libraries.

When supporting builds with Xcode versions older than 27.3, use `xcode_version_at_least` from
`@build_bazel_apple_support//xcode:xcode_version_at_least.bzl` to conditionally include
`apple_skills_bundle` targets in `aspect_hints` (or conditionally populate `skills` and `deps`).""" + _SKILLS_GATING_DOCS_LINK,
)
