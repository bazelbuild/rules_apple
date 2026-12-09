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

"""`apple_skills_bundle` validation and bundling tests."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "asserts",
    "unittest",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//apple/internal:skills_bundle_support.bzl",
    "skills_bundle_support",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
    "analysis_target_actions_tree_artifacts_outputs_test",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:apple_verification_test.bzl",
    "apple_verification_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:skills_bundle_test_helpers.bzl",
    "apple_skills_bundle_info_test",
    "skills_processor_action_test",
)

visibility("private")

_FIXTURES_PKG = "//test/starlark_tests/targets_under_test/apple/skills_bundle"

def _xcode_version_none():
    return None

def _xcode_version_26_6():
    return apple_common.dotted_version("26.6")

def _xcode_version_27_2():
    return apple_common.dotted_version("27.2")

def _xcode_version_27_2_beta():
    return apple_common.dotted_version("27.2.0.27B52")

def _xcode_version_27_3():
    return apple_common.dotted_version("27.3")

def _xcode_version_27_3_beta():
    return apple_common.dotted_version("27.3.0.27C5035i")

def _xcode_version_28_0():
    return apple_common.dotted_version("28.0")

def _fake_skill(name, short_path, owner = "//pkg:skills"):
    return struct(
        file = struct(short_path = short_path),
        name = name,
        owner = owner,
    )

def _skills_bundle_support_unit_test_impl(ctx):
    env = unittest.begin(ctx)
    label = ctx.label

    # 1. validate_skill_file: valid layouts.
    for short_path, expected_name in [
        ("pkg/meal-planning/SKILL.md", "meal-planning"),
        ("meal-planning/SKILL.md", "meal-planning"),
        ("pkg/Skills.skillsbundle/Skills/shared-recipe/SKILL.md", "shared-recipe"),
        ("../ext_repo/meal-planning/SKILL.md", "meal-planning"),
        ("../ext_repo/Skills.skillsbundle/Skills/ext-skill/SKILL.md", "ext-skill"),
    ]:
        res = skills_bundle_support.validate_skill_file(
            basename = "SKILL.md",
            is_directory = False,
            label = label,
            short_path = short_path,
        )
        asserts.equals(env, None, res.error)
        asserts.equals(env, expected_name, res.name)

    # 2. validate_skill_file: invalid layouts.
    dir_res = skills_bundle_support.validate_skill_file(
        basename = "SKILL.md",
        is_directory = True,
        label = label,
        short_path = "pkg/dir-skill/SKILL.md",
    )
    asserts.true(env, dir_res.error != None and "directory" in dir_res.error)

    for bad_basename, bad_path in [
        ("my_SKILL.md", "pkg/my-skill/my_SKILL.md"),
        ("README.md", "pkg/my-skill/README.md"),
        ("skill.md", "pkg/my-skill/skill.md"),
    ]:
        res = skills_bundle_support.validate_skill_file(
            basename = bad_basename,
            is_directory = False,
            label = label,
            short_path = bad_path,
        )
        asserts.true(env, res.error != None and "Expected a file named 'SKILL.md'" in res.error)

    for bare_path in [
        "SKILL.md",
        "./SKILL.md",
        "../SKILL.md",
        "../ext_repo/SKILL.md",
    ]:
        res = skills_bundle_support.validate_skill_file(
            basename = "SKILL.md",
            is_directory = False,
            label = label,
            short_path = bare_path,
        )
        asserts.true(env, res.error != None and "<skill-name>/SKILL.md" in res.error)

    for reserved_path in [
        "Skills/SKILL.md",
        "pkg/Skills/SKILL.md",
        "pkg/skills/SKILL.md",
        "pkg/SKILLS/SKILL.md",
        "../ext_repo/Skills/SKILL.md",
    ]:
        res = skills_bundle_support.validate_skill_file(
            basename = "SKILL.md",
            is_directory = False,
            label = label,
            short_path = reserved_path,
        )
        asserts.true(env, res.error != None and "reserved parent directory name" in res.error)

    # 3. dedup_and_validate_skills: empty, distinct, diamond dedup, exact & case-insensitive collision.
    empty_res = skills_bundle_support.dedup_and_validate_skills(label = label, skills = [])
    asserts.equals(env, None, empty_res.error)
    asserts.equals(env, [], empty_res.skills)

    skill_a = _fake_skill("zebra-skill", "pkg/zebra-skill/SKILL.md", "//pkg:a")
    skill_b = _fake_skill("alpha-skill", "pkg/alpha-skill/SKILL.md", "//pkg:b")
    skill_a_dup = _fake_skill("zebra-skill", "pkg/zebra-skill/SKILL.md", "//pkg:a")
    dedup_res = skills_bundle_support.dedup_and_validate_skills(
        label = label,
        skills = [skill_a, skill_b, skill_a_dup],
    )
    asserts.equals(env, None, dedup_res.error)
    asserts.equals(env, ["alpha-skill", "zebra-skill"], [s.name for s in dedup_res.skills])

    case_collision_res = skills_bundle_support.dedup_and_validate_skills(
        label = label,
        skills = [
            _fake_skill("meal-planning", "a/meal-planning/SKILL.md", "//pkg:a"),
            _fake_skill("Meal-Planning", "b/Meal-Planning/SKILL.md", "//pkg:b"),
        ],
    )
    asserts.true(
        env,
        case_collision_res.error != None and
        "Duplicate App Intents skill name (case-insensitive)" in case_collision_res.error,
    )

    same_case_collision_res = skills_bundle_support.dedup_and_validate_skills(
        label = label,
        skills = [
            _fake_skill("meal-planning", "a/meal-planning/SKILL.md", "//pkg:a"),
            _fake_skill("meal-planning", "b/meal-planning/SKILL.md", "//pkg:b"),
        ],
    )
    asserts.true(
        env,
        same_case_collision_res.error != None and
        "Duplicate App Intents skill name (case-insensitive)" in same_case_collision_res.error,
    )

    # 4. collect_reachable_metadata_bundle_inputs: reverse-postorder reachability.
    # Postorder graph:
    #   Main -> [HopB, DiamondLeft, DiamondRight]
    #   HopB -> [HopA]
    #   DiamondLeft -> [SharedLeaf]
    #   DiamondRight -> [SharedLeaf]
    #   Unreachable (behind unhinted gap or sibling) -> not in Main's direct_app_intents_modules.
    #   FrameworkLib (removed by avoid_owners before this helper) -> absent from static list.
    main_input = struct(
        direct_app_intents_modules = ["HopB", "DiamondLeft", "DiamondRight", "FrameworkLib"],
        module_name = "Main",
    )
    static_inputs_postorder = [
        struct(direct_app_intents_modules = [], module_name = "Unreachable"),
        struct(direct_app_intents_modules = [], module_name = "HopA"),
        struct(direct_app_intents_modules = ["HopA"], module_name = "HopB"),
        struct(direct_app_intents_modules = [], module_name = "SharedLeaf"),
        struct(direct_app_intents_modules = ["SharedLeaf"], module_name = "DiamondLeft"),
        struct(direct_app_intents_modules = ["SharedLeaf"], module_name = "DiamondRight"),
    ]
    reachable = skills_bundle_support.collect_reachable_metadata_bundle_inputs(
        main_metadata_bundle_input = main_input,
        static_metadata_bundle_inputs = static_inputs_postorder,
    )
    reachable_names = [x.module_name for x in reachable]
    asserts.equals(
        env,
        ["DiamondLeft", "DiamondRight", "HopA", "HopB", "Main", "SharedLeaf"],
        sorted(reachable_names),
    )

    # 5. validate_platform_for_skills.
    one_skill = [_fake_skill("meal-planning", "pkg/meal-planning/SKILL.md")]
    for unsupported in ["watchos", "tvos"]:
        err = skills_bundle_support.validate_platform_for_skills(
            label = label,
            own_skills = one_skill,
            platform_type = unsupported,
        )
        asserts.true(env, err != None and "not supported on " + unsupported in err)

        asserts.equals(
            env,
            None,
            skills_bundle_support.validate_platform_for_skills(
                label = label,
                own_skills = [],
                platform_type = unsupported,
            ),
        )
    for supported in ["ios", "macos", "visionos"]:
        asserts.equals(
            env,
            None,
            skills_bundle_support.validate_platform_for_skills(
                label = label,
                own_skills = one_skill,
                platform_type = supported,
            ),
        )

    # 6. validate_cross_bundle_skills.
    fw_entry = struct(
        bundle_label = "//pkg:SharedFw",
        name = "framework-skill",
        short_path = "pkg/framework-skill/SKILL.md",
    )
    ext_entry = struct(
        bundle_label = "//pkg:Ext",
        name = "extension-skill",
        short_path = "pkg/extension-skill/SKILL.md",
    )

    # Disjoint + diamond-embedded framework duplicate passes cleanly.
    asserts.equals(
        env,
        None,
        skills_bundle_support.validate_cross_bundle_skills(
            embedded_owned_skills = [fw_entry, ext_entry, fw_entry],
            label = "//pkg:HostApp",
            own_skills = one_skill,
        ),
    )

    # Host + framework collision (case-insensitive).
    host_fw_err = skills_bundle_support.validate_cross_bundle_skills(
        embedded_owned_skills = [
            struct(
                bundle_label = "//pkg:Fw",
                name = "Meal-Planning",
                short_path = "fw/Meal-Planning/SKILL.md",
            ),
        ],
        label = "//pkg:HostApp",
        own_skills = one_skill,
    )
    asserts.true(env, host_fw_err != None and "found across bundles" in host_fw_err)

    # Host + framework pointing to exact SAME short_path but different bundle_label must collide.
    same_file_diff_bundle_err = skills_bundle_support.validate_cross_bundle_skills(
        embedded_owned_skills = [
            struct(
                bundle_label = "//pkg:Fw",
                name = "meal-planning",
                short_path = "pkg/meal-planning/SKILL.md",
            ),
        ],
        label = "//pkg:HostApp",
        own_skills = one_skill,
    )
    asserts.true(
        env,
        same_file_diff_bundle_err != None and "found across bundles" in same_file_diff_bundle_err,
    )

    # Skill-less host with two colliding extensions must fail.
    skillless_host_err = skills_bundle_support.validate_cross_bundle_skills(
        embedded_owned_skills = [
            struct(bundle_label = "//pkg:ExtA", name = "shared", short_path = "a/shared/SKILL.md"),
            struct(bundle_label = "//pkg:ExtB", name = "Shared", short_path = "b/Shared/SKILL.md"),
        ],
        label = "//pkg:SkilllessHost",
        own_skills = [],
    )
    asserts.true(env, skillless_host_err != None and "found across bundles" in skillless_host_err)

    # 7. validate_xcode_version_for_skills: mocked xcode_version_config (no fake xcode_config).
    for old_xcode_fn in [
        _xcode_version_none,
        _xcode_version_26_6,
        _xcode_version_27_2,
        _xcode_version_27_2_beta,
    ]:
        mock_xcode = struct(xcode_version = old_xcode_fn)
        err = skills_bundle_support.validate_xcode_version_for_skills(
            label = label,
            own_skills = one_skill,
            xcode_version_config = mock_xcode,
        )
        asserts.true(env, err != None and "requires Xcode 27.3 or later" in err)
        asserts.true(env, err != None and "select()" in err)

        # Empty own_skills must skip the Xcode 27.3+ gate.
        asserts.equals(
            env,
            None,
            skills_bundle_support.validate_xcode_version_for_skills(
                label = label,
                own_skills = [],
                xcode_version_config = mock_xcode,
            ),
        )

    for new_xcode_fn in [
        _xcode_version_27_3,
        _xcode_version_27_3_beta,
        _xcode_version_28_0,
    ]:
        mock_xcode = struct(xcode_version = new_xcode_fn)
        asserts.equals(
            env,
            None,
            skills_bundle_support.validate_xcode_version_for_skills(
                label = label,
                own_skills = one_skill,
                xcode_version_config = mock_xcode,
            ),
        )

    return unittest.end(env)

_skills_bundle_support_unit_test = unittest.make(_skills_bundle_support_unit_test_impl)

_analysis_target_actions_tree_artifacts_outputs_disable_legacy_signing_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.use_tree_artifacts_outputs: True,
        "//command_line_option:features": ["disable_legacy_signing"],
        "//command_line_option:macos_cpus": "arm64",
    },
)

def apple_skills_bundle_test_suite(name):
    """Test suite for `apple_skills_bundle`.

    Args:
        name: The base name prefix for generated test targets.
    """
    tier1_tags = [name]
    requires_xcode_27_3 = select({
        "{}:xcode_at_least_27_3".format(_FIXTURES_PKG): [],
        "//conditions:default": ["@platforms//:incompatible"],
    })
    tier2_test_names = []

    # -----------------------------------------------------------------------------------
    # Tier 1: Pure helper unittest.make tests

    _skills_bundle_support_unit_test(
        name = "{}_support_unit_test".format(name),
        tags = tier1_tags,
    )

    # -----------------------------------------------------------------------------------
    # Tier 1: apple_skills_bundle rule provider & validation analysistests

    apple_skills_bundle_info_test(
        name = "{}_empty_bundle_info_test".format(name),
        expected_skills = {},
        tags = tier1_tags,
        target_under_test = "{}:empty_skills".format(_FIXTURES_PKG),
    )

    apple_skills_bundle_info_test(
        name = "{}_composed_bundle_info_test".format(name),
        expected_skills = {
            "meal-planning": "meal-planning/SKILL.md",
            "shared-recipe": "Shared.skillsbundle/Skills/shared-recipe/SKILL.md",
            "shopping-list": "shopping-list/SKILL.md",
        },
        tags = tier1_tags,
        target_under_test = "{}:composed_skills".format(_FIXTURES_PKG),
    )

    apple_skills_bundle_info_test(
        name = "{}_diamond_dedup_bundle_info_test".format(name),
        expected_skills = {
            "meal-planning": "meal-planning/SKILL.md",
        },
        tags = tier1_tags,
        target_under_test = "{}:diamond_composed_skills".format(_FIXTURES_PKG),
    )

    apple_skills_bundle_info_test(
        name = "{}_xcode_gated_bundle_info_test".format(name),
        expected_skills = select({
            "{}:xcode_at_least_27_3".format(_FIXTURES_PKG): {
                "meal-planning": "meal-planning/SKILL.md",
                "shopping-list": "shopping-list/SKILL.md",
            },
            "//conditions:default": {},
        }),
        tags = tier1_tags,
        target_under_test = "{}:xcode_gated_skills".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_skills_bundle_in_skills_attr_rejected_test".format(name),
        expected_error = "does not produce any apple_skills_bundle skills files (expected SKILL.md)",
        tags = tier1_tags,
        target_under_test = "{}:skills_bundle_in_skills_attr_invalid".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_directory_artifact_rejected_test".format(name),
        expected_error = "apple_skills_bundle does not accept directory artifacts",
        tags = tier1_tags,
        target_under_test = "{}:directory_artifact_invalid".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_bad_basename_rejected_test".format(name),
        expected_error = "Expected a file named 'SKILL.md'",
        tags = tier1_tags,
        target_under_test = "{}:bad_basename_invalid".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_mixed_filegroup_rejected_test".format(name),
        expected_error = "Expected a file named 'SKILL.md'",
        tags = tier1_tags,
        target_under_test = "{}:mixed_filegroup_invalid".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_reserved_skills_dir_rejected_test".format(name),
        expected_error = "cannot use the reserved parent directory name 'Skills'",
        tags = tier1_tags,
        target_under_test = "{}:reserved_skills_dir_invalid".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_intra_rule_case_collision_rejected_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive)",
        tags = tier1_tags,
        target_under_test = "{}:intra_rule_case_collision_skills".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_deps_case_collision_rejected_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive)",
        tags = tier1_tags,
        target_under_test = "{}:deps_case_collision_skills".format(_FIXTURES_PKG),
    )

    # -----------------------------------------------------------------------------------
    # Tier 1: app_intents aspect error tests

    analysis_failure_message_test(
        name = "{}_non_swift_target_rejected_test".format(name),
        expected_error = "not a Swift library target (missing SwiftInfo)",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_objc_skills_hint".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_unhinted_swift_library_rejected_test".format(name),
        expected_error = "does not have an App Intents aspect hint",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_unhinted_swift_skills".format(_FIXTURES_PKG),
    )

    # -----------------------------------------------------------------------------------
    # Tier 1: Pre-Xcode-gate checks (intra-bundle collision, watchOS/tvOS rejection,
    # cross-bundle collisions via stub additional_contents, raw .skillsbundle/ guard,
    # and empty apple_skills_bundle passing cleanly on default Xcode < 27.3)

    analysis_failure_message_test(
        name = "{}_intra_bundle_case_collision_rejected_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive)",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_intra_bundle_case_collision".format(_FIXTURES_PKG),
    )

    for platform, target_name in [
        ("watchos", "watchos_app_with_skills"),
        ("watchos", "watchos_ext_with_skills"),
        ("watchos", "watchos_framework_with_skills"),
        ("tvos", "tvos_app_with_skills"),
        ("tvos", "tvos_ext_with_skills"),
        ("tvos", "tvos_framework_with_skills"),
    ]:
        analysis_failure_message_test(
            name = "{}_{}_rejected_test".format(name, target_name),
            expected_error = "App Intents skills bundles are not supported on {}".format(platform),
            tags = tier1_tags,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, target_name),
        )

    analysis_failure_message_test(
        name = "{}_skillless_host_cross_bundle_collision_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive) found across bundles",
        tags = tier1_tags,
        target_under_test = "{}:macos_app_skillless_colliding_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_failure_message_test(
        name = "{}_own_skill_cross_bundle_collision_before_xcode_gate_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive) found across bundles",
        tags = tier1_tags,
        target_under_test = "{}:macos_app_own_skill_colliding_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_target_actions_test(
        name = "{}_skillless_host_diamond_dedup_passes_test".format(name),
        not_expected_mnemonic = ["AppIntentsSkillsProcessor"],
        tags = tier1_tags,
        target_mnemonic = "BundleApp",
        target_under_test = "{}:macos_app_skillless_diamond_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_target_actions_test(
        name = "{}_macos_app_excludes_login_item_additional_contents_test".format(name),
        not_expected_mnemonic = ["AppIntentsSkillsProcessor"],
        tags = tier1_tags,
        target_mnemonic = "BundleApp",
        target_under_test = "{}:macos_app_excludes_login_item_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_failure_message_test(
        name = "{}_macos_ext_skillless_cross_bundle_collision_test".format(name),
        expected_error = "Duplicate App Intents skill name (case-insensitive) found across bundles",
        tags = tier1_tags,
        target_under_test = "{}:macos_ext_skillless_colliding_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_target_actions_test(
        name = "{}_macos_ext_excludes_login_item_additional_contents_test".format(name),
        not_expected_mnemonic = ["AppIntentsSkillsProcessor"],
        tags = tier1_tags,
        target_mnemonic = "BundleApp",
        target_under_test = "{}:macos_ext_excludes_login_item_additional_contents".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_failure_message_test(
        name = "{}_raw_skillsbundle_resource_rejected_test".format(name),
        expected_error = "Raw .skillsbundle directories are not supported as resources",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_raw_skillsbundle_resource".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_raw_skillsbundle_structured_resource_rejected_test".format(name),
        expected_error = "Raw .skillsbundle directories are not supported as resources",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_raw_skillsbundle_structured_resource".format(
            _FIXTURES_PKG,
        ),
    )

    analysis_failure_message_test(
        name = "{}_skills_bundle_in_resources_rejected_test".format(name),
        expected_error = "apple_skills_bundle targets cannot be passed as resources or data",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_skills_bundle_in_resources".format(_FIXTURES_PKG),
    )

    analysis_failure_message_test(
        name = "{}_skills_bundle_in_data_rejected_test".format(name),
        expected_error = "apple_skills_bundle targets cannot be passed as resources or data",
        tags = tier1_tags,
        target_under_test = "{}:ios_app_with_skills_bundle_in_swift_data".format(_FIXTURES_PKG),
    )

    for empty_target in [
        "ios_app_with_empty_skills",
        "watchos_app_with_empty_skills",
        "tvos_app_with_empty_skills",
        "watchos_app_with_select_excluded_skills",
        "tvos_app_with_select_excluded_skills",
        "watchos_app_with_xcode_and_os_gated_skills",
        "tvos_app_with_xcode_and_os_gated_skills",
    ]:
        analysis_target_actions_test(
            name = "{}_{}_skips_skills_processor_test".format(name, empty_target),
            not_expected_mnemonic = ["AppIntentsSkillsProcessor"],
            tags = tier1_tags,
            target_mnemonic = "AppIntentsMetadataProcessor",
            target_under_test = "{}:{}".format(_FIXTURES_PKG, empty_target),
        )

    # Xcode-version-adaptive tests for Xcode version gating
    # (stay green on both Xcode < 27.3 and Xcode 27.3+).
    for gated_target in [
        "ios_app_with_xcode_gated_aspect_hint",
        "ios_app_with_xcode_gated_skills_bundle",
        "ios_app_with_xcode_and_os_gated_skills",
    ]:
        analysis_target_actions_test(
            name = "{}_{}_xcode_adaptive_test".format(name, gated_target),
            not_expected_mnemonic = select({
                "{}:xcode_at_least_27_3".format(_FIXTURES_PKG): [],
                "//conditions:default": ["AppIntentsSkillsProcessor"],
            }),
            tags = tier1_tags,
            target_mnemonic = select({
                "{}:xcode_at_least_27_3".format(_FIXTURES_PKG): "AppIntentsSkillsProcessor",
                "//conditions:default": "AppIntentsMetadataProcessor",
            }),
            target_under_test = "{}:{}".format(_FIXTURES_PKG, gated_target),
        )

    # -----------------------------------------------------------------------------------
    # Tier 2: Full-graph Xcode 27.3+ analysistests

    core_rule_matrix = [
        (
            "ios_app_with_skills",
            ["meal-planning", "shared-recipe"],
            "Metadata.appintents/Skills.skillsc",
            "simulator",
            "$BUNDLE_ROOT/Metadata.appintents/Skills.skillsc",
        ),
        (
            "ios_ext_with_skills",
            ["extension-skill"],
            "Metadata.appintents/Skills.skillsc",
            "simulator",
            "$BUNDLE_ROOT/Metadata.appintents/Skills.skillsc",
        ),
        (
            "ios_framework_with_skills",
            ["framework-skill"],
            "Metadata.appintents/Skills.skillsc",
            "simulator",
            "$BUNDLE_ROOT/Metadata.appintents/Skills.skillsc",
        ),
        (
            "macos_app_with_skills",
            ["meal-planning", "shared-recipe"],
            "Contents/Resources/Metadata.appintents/Skills.skillsc",
            "device",
            "$BUNDLE_ROOT/Contents/Resources/Metadata.appintents/Skills.skillsc",
        ),
        (
            "macos_ext_with_skills",
            ["extension-skill"],
            "Contents/Resources/Metadata.appintents/Skills.skillsc",
            "device",
            "$BUNDLE_ROOT/Contents/Resources/Metadata.appintents/Skills.skillsc",
        ),
        (
            "macos_framework_with_skills",
            ["framework-skill"],
            "Versions/A/Resources/Metadata.appintents/Skills.skillsc",
            "device",
            "$BUNDLE_ROOT/Versions/A/Resources/Metadata.appintents/Skills.skillsc",
        ),
        (
            "visionos_app_with_skills",
            ["meal-planning", "shared-recipe"],
            "Metadata.appintents/Skills.skillsc",
            "simulator",
            "$BUNDLE_ROOT/Metadata.appintents/Skills.skillsc",
        ),
    ]

    for target_name, expected_skills, expected_dest, build_type, archive_path in core_rule_matrix:
        proc_test_name = "{}_{}_processor_action_test".format(name, target_name)
        tier2_test_names.append(proc_test_name)
        skills_processor_action_test(
            name = proc_test_name,
            expected_skills = expected_skills,
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, target_name),
        )

        bundle_tree_test_name = "{}_{}_bundle_tree_dest_test".format(name, target_name)
        tier2_test_names.append(bundle_tree_test_name)
        bundle_tree_test_rule = (
            _analysis_target_actions_tree_artifacts_outputs_disable_legacy_signing_test if target_name == "macos_framework_with_skills" else analysis_target_actions_tree_artifacts_outputs_test
        )
        bundle_tree_test_rule(
            name = bundle_tree_test_name,
            expected_content = [
                "skills_compiled/Skills.skillsc",
                "\"dest\":\"{}\"".format(expected_dest),
            ],
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_mnemonic = "BundleTreeApp",
            target_under_test = "{}:{}".format(_FIXTURES_PKG, target_name),
        )

        archive_test_name = "{}_{}_archive_contents_test".format(name, target_name)
        tier2_test_names.append(archive_test_name)
        archive_contents_test(
            name = archive_test_name,
            build_type = build_type,
            contains = [archive_path],
            is_binary_plist = [archive_path],
            not_contains = [
                "$BUNDLE_ROOT/Shared.skillsbundle",
                "$RESOURCE_ROOT/Shared.skillsbundle",
            ],
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, target_name),
        )

    # Also verify non-tree-artifact BundleApp control JSON on iOS app.
    ios_zip_test_name = "{}_ios_app_bundle_app_dest_test".format(name)
    tier2_test_names.append(ios_zip_test_name)
    analysis_target_actions_test(
        name = ios_zip_test_name,
        expected_content = [
            "skills_compiled/Skills.skillsc",
            "\"dest\":\"Payload/ios_app_with_skills.app/Metadata.appintents/Skills.skillsc\"",
        ],
        tags = [name],
        target_compatible_with = requires_xcode_27_3,
        target_mnemonic = "BundleApp",
        target_under_test = "{}:ios_app_with_skills".format(_FIXTURES_PKG),
    )

    # Multi-hop reachability + unhinted gap exclusion.
    multi_hop_test_name = "{}_scoping_b_multi_hop_and_gap_test".format(name)
    tier2_test_names.append(multi_hop_test_name)
    skills_processor_action_test(
        name = multi_hop_test_name,
        expected_skills = ["hop-a", "hop-b", "meal-planning"],
        not_expected_skills = ["unreachable-skill"],
        tags = [name],
        target_compatible_with = requires_xcode_27_3,
        target_under_test = "{}:ios_app_multi_hop_and_gap".format(_FIXTURES_PKG),
    )

    # avoid_owners scoping: host does not pull embedded framework's skills into host's Skills.skillsc.
    avoid_owners_test_name = "{}_avoid_owners_framework_scoping_test".format(name)
    tier2_test_names.append(avoid_owners_test_name)
    skills_processor_action_test(
        name = avoid_owners_test_name,
        expected_skills = ["meal-planning"],
        not_expected_skills = ["framework-skill"],
        tags = [name],
        target_compatible_with = requires_xcode_27_3,
        target_under_test = "{}:ios_app_with_framework_skills".format(_FIXTURES_PKG),
    )

    # Diamond-embedded framework dedup across host + extension.
    diamond_fw_test_name = "{}_diamond_framework_dedup_test".format(name)
    tier2_test_names.append(diamond_fw_test_name)
    skills_processor_action_test(
        name = diamond_fw_test_name,
        expected_skills = ["meal-planning"],
        not_expected_skills = ["extension-skill", "framework-skill"],
        tags = [name],
        target_compatible_with = requires_xcode_27_3,
        target_under_test = "{}:ios_app_diamond_framework_skills".format(_FIXTURES_PKG),
    )

    # macOS Login Item (.app with MacosApplicationBundleInfo) excluded from host & extension collision checks.
    for login_item_target, expected_skills in [
        ("macos_app_with_login_item_same_skill", ["meal-planning", "shared-recipe"]),
        ("macos_ext_with_login_item_same_skill", ["meal-planning"]),
    ]:
        tname = "{}_{}_test".format(name, login_item_target)
        tier2_test_names.append(tname)
        skills_processor_action_test(
            name = tname,
            expected_skills = expected_skills,
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, login_item_target),
        )

    # Verify staged skills for Xcode version gating on Xcode 27.3+.
    for gated_target, expected_skills in [
        ("ios_app_with_xcode_gated_aspect_hint", ["meal-planning"]),
        ("ios_app_with_xcode_gated_skills_bundle", ["meal-planning", "shopping-list"]),
        ("ios_app_with_xcode_and_os_gated_skills", ["meal-planning"]),
    ]:
        tname = "{}_{}_processor_action_test".format(name, gated_target)
        tier2_test_names.append(tname)
        skills_processor_action_test(
            name = tname,
            expected_skills = expected_skills,
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, gated_target),
        )

    # Real multi-bundle cross-bundle collision failures (require Xcode 27.3+ so child bundles analyze).
    for collision_target in [
        "ios_app_cross_bundle_framework_collision",
        "ios_app_skillless_ext_collision",
        "macos_app_with_colliding_additional_contents_framework",
        "macos_ext_with_colliding_additional_contents_framework",
    ]:
        tname = "{}_{}_test".format(name, collision_target)
        tier2_test_names.append(tname)
        analysis_failure_message_test(
            name = tname,
            expected_error = "Duplicate App Intents skill name (case-insensitive) found across bundles",
            tags = [name],
            target_compatible_with = requires_xcode_27_3,
            target_under_test = "{}:{}".format(_FIXTURES_PKG, collision_target),
        )

    # End-to-end sirimetadataanalyzer verification on compiled iOS app bundle.
    analyzer_test_name = "{}_ios_app_sirimetadataanalyzer_test".format(name)
    tier2_test_names.append(analyzer_test_name)
    apple_verification_test(
        name = analyzer_test_name,
        build_type = "simulator",
        env = {
            "EXPECTED_SKILL_IDENTIFIERS": [
                "meal-planning",
                "shared-recipe",
            ],
        },
        tags = [name],
        target_compatible_with = requires_xcode_27_3,
        target_under_test = "{}:ios_app_with_skills".format(_FIXTURES_PKG),
        verifier_script = "verifier_scripts/sirimetadataanalyzer_skills_verifier.sh",
    )

    native.test_suite(
        name = "{}_tests".format(name),
        tests = tier2_test_names,
    )

    native.test_suite(
        name = name,
        tags = tier1_tags,
    )
