<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Rule for App Intents skills bundles.

<a id="apple_skills_bundle"></a>

## apple_skills_bundle

<pre>
load("@rules_apple//apple:apple_skills_bundle.bzl", "apple_skills_bundle")

apple_skills_bundle(<a href="#apple_skills_bundle-name">name</a>, <a href="#apple_skills_bundle-deps">deps</a>, <a href="#apple_skills_bundle-skills">skills</a>)
</pre>

Collects and validates App Intents `SKILL.md` files to be compiled into
`Metadata.appintents/Skills.skillsc` (requires Xcode 27.3+ on iOS, macOS, and visionOS).

Attach `apple_skills_bundle` alongside `app_intents_hint` or `shared_library_app_intents_hint`
in a Swift library's `aspect_hints`. A bundle includes skills from its main App Intents library
and shared App Intents libraries reachable through direct dependencies between hinted libraries.
Use `select()` to omit skills when building with Xcode versions older than 27.3.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="apple_skills_bundle-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="apple_skills_bundle-deps"></a>deps |  Other `apple_skills_bundle` targets whose skills should be composed into this target. Duplicate references to the same `SKILL.md` file are deduplicated; different files resolving to the same skill name (case-insensitive) fail at analysis time.   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="apple_skills_bundle-skills"></a>skills |  Individual `<skill-name>/SKILL.md` files to include in this skills bundle. Each skill's name is derived from its immediate parent directory name (for example, `meal-planning/SKILL.md` or `Skills.skillsbundle/Skills/meal-planning/SKILL.md` both register the skill `meal-planning`). Directory artifacts, non-`SKILL.md` files, repository-root `SKILL.md` files without a skill directory, and files placed directly under a `Skills/` directory without a `<skill-name>/` subdirectory are rejected.<br><br>Both `skills` and `deps` may be empty (for example, when conditionally excluding skills via `select()` on unsupported platforms such as watchOS or tvOS, or when guarding skills for Xcode 27.3+ with a build setting).   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |


