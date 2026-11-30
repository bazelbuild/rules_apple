load("@rules_cc//cc:objc_library.bzl", "objc_library")
load("@rules_swift//swift:swift_library.bzl", "swift_library")
load(
    "//apple:apple_skills_bundle.bzl",
    "apple_skills_bundle",
)
load(
    "//apple:ios.bzl",
    "ios_application",
    "ios_extension",
    "ios_framework",
)
load(
    "//apple:macos.bzl",
    "macos_application",
    "macos_extension",
    "macos_framework",
)
load(
    "//apple:resources.bzl",
    "apple_resource_group",
)
load(
    "//apple:tvos.bzl",
    "tvos_application",
    "tvos_extension",
    "tvos_framework",
)
load(
    "//apple:visionos.bzl",
    "visionos_application",
)
load(
    "//apple:watchos.bzl",
    "watchos_application",
    "watchos_extension",
    "watchos_framework",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)
load(
    "//test/starlark_tests/rules:skills_bundle_test_helpers.bzl",
    "dummy_app_intents_bundle_info",
    "dummy_skill_directory",
    "skills_xcode_version_flag",
)

licenses(["notice"])

package(
    default_testonly = 1,
    default_visibility = ["//test/starlark_tests:__subpackages__"],
)

# ---------------------------------------------------------------------------------------
# apple_skills_bundle fixtures

apple_skills_bundle(
    name = "empty_skills",
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "meal_planning_skills",
    skills = ["meal-planning/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "shopping_list_skills",
    skills = ["shopping-list/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "nested_skillsbundle_layout_skills",
    skills = ["Shared.skillsbundle/Skills/shared-recipe/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "composed_skills",
    skills = ["shopping-list/SKILL.md"],
    tags = common.fixture_tags,
    deps = [
        ":meal_planning_skills",
        ":nested_skillsbundle_layout_skills",
    ],
)

apple_skills_bundle(
    name = "diamond_skills_left",
    tags = common.fixture_tags,
    deps = [":meal_planning_skills"],
)

apple_skills_bundle(
    name = "diamond_skills_right",
    tags = common.fixture_tags,
    deps = [":meal_planning_skills"],
)

apple_skills_bundle(
    name = "diamond_composed_skills",
    tags = common.fixture_tags,
    deps = [
        ":diamond_skills_left",
        ":diamond_skills_right",
    ],
)

apple_skills_bundle(
    name = "conflicting_case_skills",
    skills = ["alt/Meal-Planning/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "conflicting_same_case_skills",
    skills = ["extra/meal-planning/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "intra_rule_case_collision_skills",
    skills = [
        "alt/Meal-Planning/SKILL.md",
        "meal-planning/SKILL.md",
    ],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "deps_case_collision_skills",
    tags = common.fixture_tags,
    deps = [
        ":conflicting_case_skills",
        ":meal_planning_skills",
    ],
)

apple_skills_bundle(
    name = "reserved_skills_dir_invalid",
    skills = ["Skills/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "bad_basename_invalid",
    skills = ["bad-name/my_SKILL.md"],
    tags = common.fixture_tags,
)

filegroup(
    name = "mixed_filegroup",
    srcs = [
        "bad-name/README.md",
        "meal-planning/SKILL.md",
    ],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "mixed_filegroup_invalid",
    skills = [":mixed_filegroup"],
    tags = common.fixture_tags,
)

dummy_skill_directory(
    name = "dummy_dir",
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "directory_artifact_invalid",
    skills = [":dummy_dir"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "skills_bundle_in_skills_attr_invalid",
    skills = [":meal_planning_skills"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "cross_platform_select_skills",
    skills = select({
        "//conditions:default": ["meal-planning/SKILL.md"],
        "@platforms//os:tvos": [],
        "@platforms//os:watchos": [],
    }),
    tags = common.fixture_tags,
)

skills_xcode_version_flag(
    name = "supports_skills",
    tags = common.fixture_tags,
)

config_setting(
    name = "xcode_at_least_27_3",
    flag_values = {":supports_skills": "true"},
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "xcode_gated_skills",
    skills = select({
        ":xcode_at_least_27_3": ["shopping-list/SKILL.md"],
        "//conditions:default": [],
    }),
    tags = common.fixture_tags,
    deps = select({
        ":xcode_at_least_27_3": [":meal_planning_skills"],
        "//conditions:default": [],
    }),
)

apple_skills_bundle(
    name = "framework_skills",
    skills = ["framework-skill/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "extension_skills",
    skills = ["extension-skill/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "hop_a_skills",
    skills = ["hop-a/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "hop_b_skills",
    skills = ["hop-b/SKILL.md"],
    tags = common.fixture_tags,
)

apple_skills_bundle(
    name = "unreachable_skills",
    skills = ["unreachable-skill/SKILL.md"],
    tags = common.fixture_tags,
)

# ---------------------------------------------------------------------------------------
# Swift / ObjC library fixtures

objc_library(
    name = "objc_lib_with_skills_hint",
    srcs = ["//test/starlark_tests/resources:common.m"],
    hdrs = ["//test/starlark_tests/resources:common.h"],
    aspect_hints = [":meal_planning_skills"],
    tags = common.fixture_tags,
)

swift_library(
    name = "unhinted_swift_lib_with_skills",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.swift"],
    aspect_hints = [":meal_planning_skills"],
    module_name = "SkillsBundleUnhintedWithSkills",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_empty_skills",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        ":empty_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainEmpty",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_select_excluded_skills",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        ":cross_platform_select_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainSelectExcluded",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_xcode_gated_aspect_hint",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ] + select({
        ":xcode_at_least_27_3": [":meal_planning_skills"],
        "//conditions:default": [],
    }),
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainXcodeGatedHint",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_xcode_gated_skills_bundle",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        ":xcode_gated_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainXcodeGatedBundle",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_xcode_and_os_gated_skills",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ] + select({
        ":xcode_at_least_27_3": [":cross_platform_select_skills"],
        "//conditions:default": [],
    }),
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainXcodeAndOsGated",
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_lib_with_skills_bundle_in_data",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.swift"],
    data = [":meal_planning_skills"],
    module_name = "SkillsBundleMisplacedInData",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_with_skills",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        ":nested_skillsbundle_layout_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMain",
    tags = common.fixture_tags,
)

swift_library(
    name = "shared_intents_with_conflicting_case_skill",
    srcs = ["HopAIntents.swift"],
    aspect_hints = [
        ":conflicting_case_skills",
        "//apple/hints:shared_library_app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleConflictingShared",
    tags = common.fixture_tags,
)

swift_library(
    name = "main_intents_colliding_with_shared_lib",
    srcs = ["//test/starlark_tests/resources:app_intent.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainColliding",
    tags = common.fixture_tags,
    deps = [
        ":shared_intents_with_conflicting_case_skill",
    ],
)

swift_library(
    name = "hop_a_intents",
    srcs = ["HopAIntents.swift"],
    aspect_hints = [
        ":hop_a_skills",
        "//apple/hints:shared_library_app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleHopA",
    tags = common.fixture_tags,
)

swift_library(
    name = "hop_b_intents",
    srcs = ["HopBIntents.swift"],
    aspect_hints = [
        ":hop_b_skills",
        "//apple/hints:shared_library_app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleHopB",
    tags = common.fixture_tags,
    deps = [
        ":hop_a_intents",
    ],
)

swift_library(
    name = "unreachable_shared_intents",
    srcs = ["ExtensionSkillsIntents.swift"],
    aspect_hints = [
        ":unreachable_skills",
        "//apple/hints:shared_library_app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleUnreachableShared",
    tags = common.fixture_tags,
)

swift_library(
    name = "unhinted_middle_lib",
    srcs = ["UnhintedMiddle.swift"],
    module_name = "SkillsBundleUnhintedMiddle",
    tags = common.fixture_tags,
    deps = [":unreachable_shared_intents"],
)

swift_library(
    name = "main_intents_multi_hop_and_gap",
    srcs = ["MainWithHopsIntents.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleMainMultiHop",
    tags = common.fixture_tags,
    deps = [
        ":hop_b_intents",
        ":unhinted_middle_lib",
    ],
)

swift_library(
    name = "framework_intents_with_skills",
    srcs = ["FrameworkSkillsIntents.swift"],
    aspect_hints = [
        ":framework_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleFrameworkIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "framework_intents_with_meal_skill",
    srcs = ["FrameworkSkillsIntents.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleFrameworkIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "host_with_framework_intents_and_own_skills",
    srcs = ["HostWithFrameworkIntents.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleHostWithFramework",
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_skills",
    ],
)

swift_library(
    name = "host_with_framework_intents_colliding",
    srcs = ["HostWithFrameworkIntents.swift"],
    aspect_hints = [
        ":conflicting_case_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleHostColliding",
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_meal_skill",
    ],
)

swift_library(
    name = "extension_intents_with_skills",
    srcs = ["ExtensionSkillsIntents.swift"],
    aspect_hints = [
        ":extension_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleExtensionIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "extension_intents_with_meal_skill",
    srcs = ["ExtensionSkillsIntents.swift"],
    aspect_hints = [
        ":meal_planning_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleExtensionMealIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "extension_intents_with_conflicting_meal_skill",
    srcs = ["ExtensionSkillsIntents.swift"],
    aspect_hints = [
        ":conflicting_case_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleExtensionConflictingMealIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "extension_with_shared_framework_intents",
    srcs = ["HostWithFrameworkIntents.swift"],
    aspect_hints = [
        ":extension_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    module_name = "SkillsBundleExtWithFramework",
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_skills",
    ],
)

# ---------------------------------------------------------------------------------------
# Tier 1 bundling targets (run on default Xcode < 27.3)

ios_application(
    name = "ios_app_with_objc_skills_hint",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_skills_hint",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_unhinted_swift_skills",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":unhinted_swift_lib_with_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_intra_bundle_case_collision",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_colliding_with_shared_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_empty_skills",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_empty_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

watchos_application(
    name = "watchos_app_with_empty_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:WatchosAppInfo.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_empty_skills",
        "//test/starlark_tests/resources:watchkit_single_target_app_main_lib",
    ],
)

tvos_application(
    name = "tvos_app_with_empty_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_empty_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

watchos_application(
    name = "watchos_app_with_select_excluded_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:WatchosAppInfo.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_select_excluded_skills",
        "//test/starlark_tests/resources:watchkit_single_target_app_main_lib",
    ],
)

tvos_application(
    name = "tvos_app_with_select_excluded_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_select_excluded_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_xcode_gated_aspect_hint",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_xcode_gated_aspect_hint",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_xcode_gated_skills_bundle",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_xcode_gated_skills_bundle",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_xcode_and_os_gated_skills",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_xcode_and_os_gated_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

watchos_application(
    name = "watchos_app_with_xcode_and_os_gated_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:WatchosAppInfo.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_xcode_and_os_gated_skills",
        "//test/starlark_tests/resources:watchkit_single_target_app_main_lib",
    ],
)

tvos_application(
    name = "tvos_app_with_xcode_and_os_gated_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_xcode_and_os_gated_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

watchos_application(
    name = "watchos_app_with_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:WatchosAppInfo.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:watchkit_single_target_app_main_lib",
    ],
)

watchos_extension(
    name = "watchos_ext_with_skills",
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

watchos_framework(
    name = "watchos_framework_with_skills",
    bundle_id = "com.google.example.framework",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_watchos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

tvos_application(
    name = "tvos_app_with_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

tvos_extension(
    name = "tvos_ext_with_skills",
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

tvos_framework(
    name = "tvos_framework_with_skills",
    bundle_id = "com.google.example.framework",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_tvos.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_tvos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "ios_app_with_raw_skillsbundle_resource",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.baseline,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = ["Shared.skillsbundle/Skills/shared-recipe/SKILL.md"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

apple_resource_group(
    name = "raw_skillsbundle_structured_group",
    structured_resources = ["Shared.skillsbundle/Skills/shared-recipe/SKILL.md"],
    tags = common.fixture_tags,
)

ios_application(
    name = "ios_app_with_raw_skillsbundle_structured_resource",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.baseline,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [":raw_skillsbundle_structured_group"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "ios_app_with_skills_bundle_in_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.baseline,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [":meal_planning_skills"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "ios_app_with_skills_bundle_in_swift_data",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.baseline,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":swift_lib_with_skills_bundle_in_data",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

dummy_app_intents_bundle_info(
    name = "stub_bundle_skill_a",
    bundle_label = "//fake:bundle_a",
    owned_skills = {"meal-planning": "a/meal-planning/SKILL.md"},
    tags = common.fixture_tags,
)

dummy_app_intents_bundle_info(
    name = "stub_bundle_skill_b_colliding",
    bundle_label = "//fake:bundle_b",
    owned_skills = {"Meal-Planning": "b/Meal-Planning/SKILL.md"},
    tags = common.fixture_tags,
)

dummy_app_intents_bundle_info(
    name = "stub_bundle_skill_a_diamond",
    bundle_label = "//fake:bundle_a",
    owned_skills = {"meal-planning": "a/meal-planning/SKILL.md"},
    tags = common.fixture_tags,
)

macos_application(
    name = "macos_app_skillless_colliding_additional_contents",
    additional_contents = {
        ":stub_bundle_skill_a": "SharedSupport/A",
        ":stub_bundle_skill_b_colliding": "SharedSupport/B",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib_with_common_lib"],
)

macos_application(
    name = "macos_app_own_skill_colliding_additional_contents",
    additional_contents = {
        ":stub_bundle_skill_b_colliding": "SharedSupport/B",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib_with_common_lib",
    ],
)

macos_application(
    name = "macos_app_skillless_diamond_additional_contents",
    additional_contents = {
        ":stub_bundle_skill_a": "SharedSupport/A",
        ":stub_bundle_skill_a_diamond": "SharedSupport/A2",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib_with_common_lib"],
)

macos_application(
    name = "macos_login_item_stub_app",
    additional_contents = {
        ":stub_bundle_skill_a": "SharedSupport/A",
    },
    bundle_id = "com.google.example.loginitemstub",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib_with_common_lib"],
)

macos_application(
    name = "macos_app_excludes_login_item_additional_contents",
    additional_contents = {
        ":macos_login_item_stub_app": "Library/LoginItems",
        ":stub_bundle_skill_b_colliding": "SharedSupport/B",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib_with_common_lib"],
)

macos_extension(
    name = "macos_ext_skillless_colliding_additional_contents",
    additional_contents = {
        ":stub_bundle_skill_a": "SharedSupport/A",
        ":stub_bundle_skill_b_colliding": "SharedSupport/B",
    },
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_shared_lib"],
)

macos_extension(
    name = "macos_ext_excludes_login_item_additional_contents",
    additional_contents = {
        ":macos_login_item_stub_app": "Library/LoginItems",
        ":stub_bundle_skill_b_colliding": "SharedSupport/B",
    },
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_shared_lib"],
)

# ---------------------------------------------------------------------------------------
# Tier 2 bundling targets (require Xcode 27.3+)

ios_application(
    name = "ios_app_with_skills",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ios_ext_with_skills",
    bundle_id = "com.google.example.ext",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "ios_framework_with_skills",
    bundle_id = "com.google.example.framework",
    extension_safe = True,
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

macos_application(
    name = "macos_app_with_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib_with_common_lib",
    ],
)

macos_extension(
    name = "macos_ext_with_skills",
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

macos_framework(
    name = "macos_framework_with_skills",
    bundle_id = "com.google.example.framework",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = "14.0",
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_skills",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

visionos_application(
    name = "visionos_app_with_skills",
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_visionos.baseline,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_visionos.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_multi_hop_and_gap",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_multi_hop_and_gap",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_app_with_framework_skills",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":ios_framework_with_skills"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":host_with_framework_intents_and_own_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ios_ext_with_shared_framework_skills",
    bundle_id = "com.google.example.ext",
    families = ["iphone"],
    frameworks = [":ios_framework_with_skills"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":extension_with_shared_framework_intents",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "ios_app_diamond_framework_skills",
    bundle_id = "com.google.example",
    extensions = [":ios_ext_with_shared_framework_skills"],
    families = ["iphone"],
    frameworks = [":ios_framework_with_skills"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":host_with_framework_intents_and_own_skills",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "ios_framework_with_meal_skill",
    bundle_id = "com.google.example.framework",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "ios_app_cross_bundle_framework_collision",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":ios_framework_with_meal_skill"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":host_with_framework_intents_colliding",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ios_ext_with_meal_skill_a",
    bundle_id = "com.google.example.exta",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_extension(
    name = "ios_ext_with_meal_skill_b",
    bundle_id = "com.google.example.extb",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_conflicting_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "ios_app_skillless_ext_collision",
    bundle_id = "com.google.example",
    extensions = [
        ":ios_ext_with_meal_skill_a",
        ":ios_ext_with_meal_skill_b",
    ],
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

macos_application(
    name = "macos_login_item_app_with_meal_skill",
    bundle_id = "com.google.example.loginitem",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib_with_common_lib",
    ],
)

macos_application(
    name = "macos_app_with_login_item_same_skill",
    additional_contents = {
        ":macos_login_item_app_with_meal_skill": "Library/LoginItems",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib_with_common_lib",
    ],
)

macos_extension(
    name = "macos_ext_with_login_item_same_skill",
    additional_contents = {
        ":macos_login_item_app_with_meal_skill": "Library/LoginItems",
    },
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_macos.app_intents_support,
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

macos_framework(
    name = "macos_framework_with_meal_skill",
    bundle_id = "com.google.example.framework",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = "14.0",
    tags = common.fixture_tags,
    deps = [
        ":framework_intents_with_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

macos_application(
    name = "macos_app_with_colliding_additional_contents_framework",
    additional_contents = {
        ":macos_framework_with_meal_skill": "SharedSupport",
    },
    bundle_id = "com.google.example",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = "14.0",
    tags = common.fixture_tags,
    deps = [
        ":main_intents_with_skills",
        "//test/starlark_tests/resources:objc_main_lib_with_common_lib",
    ],
)

macos_extension(
    name = "macos_ext_with_colliding_additional_contents_framework",
    additional_contents = {
        ":macos_framework_with_meal_skill": "SharedSupport",
    },
    bundle_id = "com.google.example.ext",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = "14.0",
    tags = common.fixture_tags,
    deps = [
        ":extension_intents_with_meal_skill",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)
