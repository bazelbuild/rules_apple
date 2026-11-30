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

"""Helper rules and analysis tests for `apple_skills_bundle` Starlark tests."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "asserts",
    "unittest",
)
load(
    "//apple/internal/providers:app_intents_info.bzl",
    "AppIntentsBundleInfo",
    "AppleSkillsBundleInfo",
)

visibility("//test/starlark_tests/...")

def _dummy_skill_directory_impl(ctx):
    out_dir = ctx.actions.declare_directory(ctx.attr.dir_name)
    ctx.actions.run_shell(
        command = "mkdir -p {}".format(out_dir.path),
        mnemonic = "DummySkillDirectory",
        outputs = [out_dir],
    )
    return [DefaultInfo(files = depset([out_dir]))]

dummy_skill_directory = rule(
    implementation = _dummy_skill_directory_impl,
    attrs = {
        "dir_name": attr.string(default = "dir-skill/SKILL.md"),
    },
    doc = "Test-only rule producing a TreeArtifact directory for testing directory rejection.",
)

def _dummy_app_intents_bundle_info_impl(ctx):
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(output = out, content = "stub\n")
    owned_skills = [
        struct(
            bundle_label = ctx.attr.bundle_label or str(ctx.label),
            name = skill_name,
            short_path = short_path,
        )
        for skill_name, short_path in ctx.attr.owned_skills.items()
    ]
    return [
        DefaultInfo(files = depset([out])),
        AppIntentsBundleInfo(
            owned_metadata_bundles = depset(),
            owned_skills = depset(owned_skills),
        ),
    ]

dummy_app_intents_bundle_info = rule(
    implementation = _dummy_app_intents_bundle_info_impl,
    attrs = {
        "bundle_label": attr.string(default = ""),
        "owned_skills": attr.string_dict(mandatory = True),
    },
    doc = "Test-only stub rule emitting AppIntentsBundleInfo.owned_skills for cross-bundle tests.",
)

def _apple_skills_bundle_info_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    actions = analysistest.target_actions(env)

    asserts.equals(env, 0, len(actions), "apple_skills_bundle must register zero actions")
    asserts.equals(
        env,
        0,
        len(target[DefaultInfo].files.to_list()),
        "apple_skills_bundle must not expose raw SKILL.md files in DefaultInfo.files",
    )
    asserts.true(env, AppleSkillsBundleInfo in target, "Expected AppleSkillsBundleInfo provider")

    package = target.label.package
    actual_skills = [
        "{}:{}".format(s.name, s.file.short_path)
        for s in target[AppleSkillsBundleInfo].skills.to_list()
    ]
    expected_skills = [
        "{}:{}".format(name, paths.join(package, rel_path))
        for name, rel_path in sorted(ctx.attr.expected_skills.items(), key = lambda kv: kv[0].lower())
    ]
    asserts.equals(env, expected_skills, actual_skills)
    return analysistest.end(env)

apple_skills_bundle_info_test = analysistest.make(
    _apple_skills_bundle_info_test_impl,
    attrs = {
        "expected_skills": attr.string_dict(
            default = {},
            doc = "Expected mapping of skill name to package-relative SKILL.md path.",
        ),
    },
)

def _skills_processor_action_test_impl(ctx):
    env = analysistest.begin(ctx)
    actions = analysistest.target_actions(env)

    processor_actions = [a for a in actions if a.mnemonic == "AppIntentsSkillsProcessor"]
    if len(processor_actions) != 1:
        unittest.fail(
            env,
            "Expected exactly 1 AppIntentsSkillsProcessor action, found {}".format(
                len(processor_actions),
            ),
        )
        return analysistest.end(env)

    action = processor_actions[0]
    outputs = action.outputs.to_list()
    asserts.equals(env, 1, len(outputs), "Expected single Skills.skillsc output")
    out_file = outputs[0]
    asserts.false(env, out_file.is_directory, "Skills.skillsc must be a regular file")
    asserts.true(
        env,
        out_file.short_path.endswith("skills_compiled/Skills.skillsc"),
        "Expected Skills.skillsc under skills_compiled/, got: {}".format(out_file.short_path),
    )
    asserts.false(
        env,
        "Metadata.appintents/" in out_file.short_path,
        "Skills.skillsc must not overlap Metadata.appintents TreeArtifact: {}".format(
            out_file.short_path,
        ),
    )

    argv_str = " ".join(action.argv)
    asserts.true(
        env,
        "/usr/bin/xcrun appintentsskillsprocessor --skillsbundle " in argv_str,
        "Unexpected argv: {}".format(argv_str),
    )
    asserts.true(
        env,
        "/skills_staging/Skills.skillsbundle --output " in argv_str,
        "Expected staged Skills.skillsbundle dir in argv: {}".format(argv_str),
    )
    asserts.true(
        env,
        argv_str.endswith("/skills_compiled"),
        "Expected skills_compiled output dir in argv: {}".format(argv_str),
    )

    # Verify every staged skill input is a non-directory leaf SKILL.md produced by a Symlink action.
    symlink_outputs = {}
    for a in actions:
        if a.mnemonic == "Symlink":
            for out in a.outputs.to_list():
                symlink_outputs[out] = True

    staged_inputs = [
        f
        for f in action.inputs.to_list()
        if "/skills_staging/Skills.skillsbundle/Skills/" in f.short_path
    ]
    for staged in staged_inputs:
        asserts.false(env, staged.is_directory, "Staged skill must be a leaf file, not directory")
        asserts.equals(env, "SKILL.md", staged.basename)
        asserts.true(
            env,
            staged in symlink_outputs,
            "Expected staged file {} to come from ctx.actions.symlink".format(staged.short_path),
        )

    staged_short_paths = [f.short_path for f in staged_inputs]
    actual_skill_names = sorted([
        paths.basename(paths.dirname(p))
        for p in staged_short_paths
    ])
    asserts.equals(
        env,
        sorted(ctx.attr.expected_skills),
        actual_skill_names,
        "Unexpected staged skill set: expected {}, got {}".format(
            sorted(ctx.attr.expected_skills),
            actual_skill_names,
        ),
    )
    for not_expected_skill in ctx.attr.not_expected_skills:
        asserts.false(
            env,
            not_expected_skill in actual_skill_names,
            "Did not expect staged skill '{}' in {}".format(not_expected_skill, actual_skill_names),
        )

    return analysistest.end(env)

skills_processor_action_test = analysistest.make(
    _skills_processor_action_test_impl,
    attrs = {
        "expected_skills": attr.string_list(default = []),
        "not_expected_skills": attr.string_list(default = []),
    },
    config_settings = {
        "//command_line_option:macos_cpus": "arm64",
    },
)

def _skills_xcode_version_flag_impl(ctx):
    version = ctx.attr._xcode_config[apple_common.XcodeVersionConfig].xcode_version()
    return [config_common.FeatureFlagInfo(value = "true" if version and version >= apple_common.dotted_version("27.3") else "false")]

skills_xcode_version_flag = rule(
    implementation = _skills_xcode_version_flag_impl,
    attrs = {
        "_xcode_config": attr.label(default = configuration_field(fragment = "apple", name = "xcode_config_label")),
    },
)
