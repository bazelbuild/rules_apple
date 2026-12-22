load("@bazel_skylib//rules:common_settings.bzl", "bool_flag")
load("@bazel_skylib//rules:write_file.bzl", "write_file")
load(
    "@build_bazel_rules_swift//swift:swift_library.bzl",
    "swift_library",
)
load("@rules_cc//cc:objc_library.bzl", "objc_library")
load(
    "//apple:apple_imports.bzl",
    "apple_dynamic_framework_import",
    "apple_dynamic_xcframework_import",
    "apple_static_framework_import",
    "apple_static_xcframework_import",
)
load(
    "//apple:apple_xcframework.bzl",
    "apple_static_xcframework",
    "apple_xcframework",
)
load(
    "//apple:ios.bzl",
    "ios_app_clip",
    "ios_application",
    "ios_extension",
    "ios_framework",
    "ios_imessage_extension",
    "ios_static_framework",
    "ios_ui_test",
    "ios_unit_test",
)
load(
    "//apple:linker.bzl",
    "apple_order_file",
)
load(
    "//apple:resources.bzl",
    "apple_resource_bundle",
    "apple_resource_group",
    "apple_resource_locales",
    "apple_runfiles_data",
)
load(
    "//apple:versioning.bzl",
    "apple_bundle_version",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)
load(
    "//test/starlark_tests/rules:resource_deduplication_helpers.bzl",
    "aliased_file_resource",
    "alternate_config_framework_wrapper",
    "generated_directory_resource",
)
load(
    "//test/starlark_tests/rules:runtime_framework_wrapper.bzl",
    "runtime_framework_wrapper",
)

licenses(["notice"])

package(
    default_testonly = 1,
    default_visibility = ["//test/starlark_tests:__subpackages__"],
)

# This is a list of iOS targets to be used for Starlark unit tests. These may not build correctly
# since most of them do not have any source dependencies, so they are all tagged as manual and
# notap to avoid them being built/tested when testing the //test/...
# package.

ios_application(
    name = "app minimal has several spaces",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_minimal_bundle_name_with_spaces",
    bundle_id = "com.google.example",
    bundle_name = "app minimal bundle name has several spaces",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_minimal_custom_bundle_name",
    bundle_id = "com.google.example",
    bundle_name = "custom_test_host_bundle",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_minimal",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_minimal_no_provisioning_profile",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_no_get_task_allow_provisioning_profile",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:keychain_access_groups_entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_no_get_task_allow.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_keychain_access_groups_entitlements",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:keychain_access_groups_entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_keychain_access_groups.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_pass_type_identifiers_entitlements",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:pass_type_identifiers_entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_pass_type_identifiers.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app-with-hyphen",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "swift_app_minimal",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

ios_application(
    name = "swift_app_requiring_support_libs",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

ios_application(
    name = "swift_app_using_span_pre_26",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_span_main_lib",
    ],
)

ios_application(
    name = "swift_app_using_span_post_26",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.span_in_os,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_span_main_lib",
    ],
)

ios_application(
    name = "app_default_launch_screen",
    bundle_id = "com.google.example",
    default_launch_screen = True,
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_icon_bundle",
    app_icons = ["//test/starlark_tests/resources:icon_bundle_assets"],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.icon_bundle_required,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_icon_bundles_and_xcassets",
    app_icons = [
        "//test/starlark_tests/resources:icon_bundle_assets",
        "//test/starlark_tests/resources:icon_bundle_assets_alternative",
    ],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.icon_bundle_required,
    primary_app_icon = "app_icon",
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:assets_ios",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_icon_bundle_only_for_low_minimum_os_version",
    app_icons = ["//test/starlark_tests/resources:icon_bundle_assets"],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_icon_bundle_and_xcassets_app_icons",
    app_icons = [
        "//test/starlark_tests/resources:dark_and_tinted_app_icons_ios",
        "//test/starlark_tests/resources:icon_bundle_assets",
    ],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_xcassets_for_ios_26",
    app_icons = [
        "//test/starlark_tests/resources:dark_and_tinted_app_icons_ios",
    ],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.icon_bundle_required,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app",
    app_icons = ["//test/starlark_tests/resources:app_icons_ios"],
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    launch_storyboard = "//test/starlark_tests/resources:launch_screen_ios.storyboard",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:localization",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    settings_bundle = "//test/starlark_tests/resources:settings_bundle_ios",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:bundle_library_ios_lib",
        "//test/starlark_tests/resources:empty_strings_file_lib",
        "//test/starlark_tests/resources:ios_localized_assets_lib",
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:nested_bundle_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_mergeable_strings",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:mergeable_strings_resources",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_mismatched_mergeable_strings",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:mergeable_strings_failure_resources",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_bundle(
    name = "mergeable_strings_disjoint_bundle",
    bundle_name = "MergeableBundle",
    resources = [
        "//test/starlark_tests/resources:mergeable_strings_bundle_resources",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_mergeable_strings_in_disjoint_bundles",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":mergeable_strings_disjoint_bundle",
        "//test/starlark_tests/resources:mergeable_strings_resources",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_mergeable_strings_missing_default_locale",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:mergeable_strings_missing_default_locale_resources",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_bundle(
    name = "same_origin_infoplist_bundle",
    bundle_name = "SameOrigin",
    infoplists = [
        "//test/starlark_tests/resources:Another.plist",
    ],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "same_origin_resource_bundle",
    bundle_name = "SameOrigin",
    resources = [
        "//test/starlark_tests/resources:Another.plist",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_same_origin_distinct_basename_bundle_files",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":same_origin_infoplist_bundle",
        ":same_origin_resource_bundle",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "same_infoplist_data_lib",
    data = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_same_infoplist_in_infoplists_and_data_fail",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":same_infoplist_data_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

aliased_file_resource(
    name = "distinct_infoplist",
    content = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n<dict>\n<key>key</key>\n<string>distinct</string>\n</dict>\n</plist>\n',
    output_name = "distinct_infoplist/Info.plist",
    tags = common.fixture_tags,
)

objc_library(
    name = "distinct_infoplist_data_lib",
    data = [":distinct_infoplist"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_distinct_infoplist_in_infoplists_and_data_fail",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":distinct_infoplist_data_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_single_file_datamodeld_in_resources_and_objc_library",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:single_file_datamodel",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
        "//test/starlark_tests/resources:single_file_datamodel_lib",
    ],
)

# Generated `.xcdatamodel` directory TreeArtifact (no trailing slash) listed both at top level
# and in an `objc_library` must deduplicate cleanly to a single `.mom`.
generated_directory_resource(
    name = "generated_datamodel_directory",
    src = "//test/starlark_tests/resources:unversioned_datamodel.xcdatamodel/contents",
    directory_name = "generated_datamodel.xcdatamodel",
    inner_file_name = "contents",
    tags = common.fixture_tags,
)

objc_library(
    name = "generated_datamodel_directory_lib",
    data = [":generated_datamodel_directory"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_generated_datamodel_directory_in_resources_and_objc_library",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [":generated_datamodel_directory"],
    tags = common.fixture_tags,
    deps = [
        ":generated_datamodel_directory_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# Cross-configuration `short_path` aliasing: two distinct rules declaring the same relative path
# under different configurations must not be conflated by `processed_origins` or
# `multi_architecture_deduplication_set`.
bool_flag(
    name = "resource_deduplication_alternate_config",
    build_setting_default = False,
)

config_setting(
    name = "resource_deduplication_alternate_config_enabled",
    flag_values = {
        ":resource_deduplication_alternate_config": "True",
    },
)

aliased_file_resource(
    name = "aliased_avoid_producer_a",
    content = "from_framework\n",
    output_name = "aliased_avoid.txt",
    tags = common.fixture_tags,
)

aliased_file_resource(
    name = "aliased_avoid_producer_b",
    content = "from_app\n",
    output_name = "aliased_avoid.txt",
    tags = common.fixture_tags,
    use_alternate_config = True,
)

apple_resource_group(
    name = "aliased_avoid_unowned_group",
    resources = select({
        ":resource_deduplication_alternate_config_enabled": [":aliased_avoid_producer_a"],
        "//conditions:default": [":aliased_avoid_producer_b"],
    }),
    tags = common.fixture_tags,
)

objc_library(
    name = "aliased_avoid_owner_lib",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [":aliased_avoid_unowned_group"],
    tags = common.fixture_tags,
)

ios_framework(
    name = "aliased_avoid_framework",
    bundle_id = "com.google.example.aliasedavoidframework",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":aliased_avoid_owner_lib"],
)

alternate_config_framework_wrapper(
    name = "aliased_avoid_framework_alternate",
    tags = common.fixture_tags,
    target = ":aliased_avoid_framework",
    use_alternate_config = True,
)

ios_application(
    name = "app_with_aliased_avoid_framework",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":aliased_avoid_framework_alternate"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":aliased_avoid_owner_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

aliased_file_resource(
    name = "avoid_root_dir_file",
    content = "root_dir_avoid_test\n",
    output_name = "root/avoid_root_collision.txt",
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "avoid_root_dir_group",
    resources = select({
        ":resource_deduplication_alternate_config_enabled": [],
        "//conditions:default": [":avoid_root_dir_file"],
    }),
    structured_resources = select({
        ":resource_deduplication_alternate_config_enabled": [":avoid_root_dir_file"],
        "//conditions:default": [],
    }),
    tags = common.fixture_tags,
)

objc_library(
    name = "avoid_root_dir_owner_lib",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [":avoid_root_dir_group"],
    tags = common.fixture_tags,
)

ios_framework(
    name = "avoid_root_dir_framework",
    bundle_id = "com.google.example.avoidrootdirframework",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":avoid_root_dir_owner_lib"],
)

alternate_config_framework_wrapper(
    name = "avoid_root_dir_framework_alternate",
    tags = common.fixture_tags,
    target = ":avoid_root_dir_framework",
    use_alternate_config = True,
)

ios_application(
    name = "app_with_avoid_root_dir_framework",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":avoid_root_dir_framework_alternate"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":avoid_root_dir_owner_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

aliased_file_resource(
    name = "aliased_plist_producer_a",
    content = '{"key": "from_a"}\n',
    output_name = "aliased_generated.plist",
    tags = common.fixture_tags,
)

aliased_file_resource(
    name = "aliased_plist_producer_b",
    content = '{"key": "from_b"}\n',
    output_name = "aliased_generated.plist",
    tags = common.fixture_tags,
    use_alternate_config = True,
)

objc_library(
    name = "aliased_plist_producer_b_lib",
    data = [":aliased_plist_producer_b"],
    tags = common.fixture_tags,
)

aliased_file_resource(
    name = "aliased_text_producer_a",
    content = "from_a\n",
    output_name = "aliased_generated.txt",
    tags = common.fixture_tags,
)

aliased_file_resource(
    name = "aliased_text_producer_b",
    content = "from_b\n",
    output_name = "aliased_generated.txt",
    tags = common.fixture_tags,
    use_alternate_config = True,
)

ios_application(
    name = "app_with_aliased_short_path_plist_fail",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":aliased_plist_producer_a",
    ],
    tags = common.fixture_tags,
    deps = [
        ":aliased_plist_producer_b_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_aliased_short_path_text_fail",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":aliased_text_producer_a",
        ":aliased_text_producer_b",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# Nested `apple_resource_bundle` containing a single-file `.xcdatamodeld` (`resources.nest_in_bundle`)
# deduplicates cleanly when provided via two bundles targeting `OuterModel.bundle/InnerModel.bundle`
# (one via `deps`, which is merged first and kept, and one via `resources`, which is dropped), while
# reusing the kept inner bundle under `OtherOuterModel.bundle` preserves that separate destination.
apple_resource_bundle(
    name = "nested_datamodel_inner_bundle",
    bundle_name = "InnerModel",
    resources = [
        "//test/starlark_tests/resources:single_file_datamodel",
    ],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "nested_datamodel_outer_bundle",
    bundle_name = "OuterModel",
    resources = [":nested_datamodel_inner_bundle"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "nested_datamodel_inner_duplicate_bundle",
    bundle_name = "InnerModel",
    resources = [
        "//test/starlark_tests/resources:single_file_datamodel",
    ],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "nested_datamodel_outer_duplicate_bundle",
    bundle_name = "OuterModel",
    resources = [":nested_datamodel_inner_duplicate_bundle"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "nested_datamodel_other_outer_bundle",
    bundle_name = "OtherOuterModel",
    resources = [":nested_datamodel_inner_duplicate_bundle"],
    tags = common.fixture_tags,
)

objc_library(
    name = "nested_datamodel_outer_duplicate_lib",
    data = [":nested_datamodel_outer_duplicate_bundle"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_nested_bundle_single_file_datamodeld",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":nested_datamodel_other_outer_bundle",
        ":nested_datamodel_outer_bundle",
    ],
    tags = common.fixture_tags,
    deps = [
        ":nested_datamodel_outer_duplicate_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ipad_only_app",
    app_icons = ["//test/starlark_tests/resources:app_icons_ios"],
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["ipad"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    launch_storyboard = "//test/starlark_tests/resources:launch_screen_ios.storyboard",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:localization",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    settings_bundle = "//test/starlark_tests/resources:settings_bundle_ios",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:bundle_library_ios_lib",
        "//test/starlark_tests/resources:empty_strings_file_lib",
        "//test/starlark_tests/resources:ios_localized_assets_lib",
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:nested_bundle_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_multiple_infoplists",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Another.plist",
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_overlapping_icons",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:IconsPrimary.plist",
        "//test/starlark_tests/resources:IconsAlternate.plist",
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_launch_storyboard_as_xib",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    launch_storyboard = "//test/starlark_tests/resources:launch_screen_ios.xib",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_structured_resources_in_resources_folder",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:structured_resources_in_resources_lib",
    ],
)

ios_application(
    name = "app_with_processed_resources_in_structured_resources",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = [
        "manual",
        "notap",
    ],
    deps = [
        "//test/starlark_tests/resources:processed_resources_in_structured_resources_lib",
    ],
)

ios_application(
    name = "app_with_library_scoped_localized_assets",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_duplicated_library_scoped_localized_assets",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:apple_localized_assets_lib",
        "//test/starlark_tests/resources:ios_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_top_level_and_library_scoped_localized_assets",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    strings = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_alternate_app_icons",
    app_icons = ["//test/starlark_tests/resources:app_icons_with_alts_ios"],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    primary_app_icon = "app_icon",
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_alternate_app_icons_with_isolated_icon_bundles",
    app_icons = [
        "//test/starlark_tests/resources:app_icons_with_alts_ios",
        "//test/starlark_tests/resources:icon_bundle_assets",
        "//test/starlark_tests/resources:icon_bundle_assets_alternative",
        "//test/starlark_tests/resources:icon_bundle_assets_mismatched_with_xcassets_alternative",
    ],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    primary_app_icon = "app_icon",
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_alternate_app_icons_with_full_icon_bundle_coverage",
    app_icons = [
        "//test/starlark_tests/resources:app_icons_with_alts_ios",
        "//test/starlark_tests/resources:icon_bundle_assets",
        "//test/starlark_tests/resources:icon_bundle_assets_alternative",
    ],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    primary_app_icon = "app_icon",
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_alternate_app_icons_without_primary",
    app_icons = ["//test/starlark_tests/resources:app_icons_with_alts_ios"],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_dark_and_tinted_app_icons",
    app_icons = ["//test/starlark_tests/resources:dark_and_tinted_app_icons_ios"],
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_swift_library_scoped_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_lib_with_resources",
    ],
)

ios_application(
    name = "app_with_transitive_swift_library_scoped_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_lib_with_transitive_resources",
    ],
)

ios_application(
    name = "app_with_transitive_swift_libraries_with_storyboards",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_lib_with_storyboard_a",
    ],
)

ios_application(
    name = "app_with_transitive_swift_libraries_with_asset_catalogs",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_lib_with_asset_catalog_a",
    ],
)

ios_application(
    name = "app_with_multiple_storyboards_in_bundle_root_from_multiple_swift_libraries",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_lib_with_storyboard_copy",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_same_resource_names_as_framework",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":fmwk_with_duplicate_resource_names",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:app_structured_resources_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_with_duplicate_resource_names",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:fmwk_structured_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_inner_and_outer_fmwk",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":fmwk_with_imported_fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_with_imported_fmwk",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedDynamicFramework",
        "//test/starlark_tests/resources:objc_shared_lib_with_resources",
    ],
)

ios_application(
    name = "app_with_framework_with_spaces",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":framework_with_spaces",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "framework_with_spaces",
    bundle_id = "com.google.example.framework",
    bundle_name = "framework with spaces",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib_with_resources",
    ],
)

ios_application(
    name = "app_with_inner_and_outer_static_fmwk",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":fmwk_with_imported_static_fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_with_imported_static_fmwk",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedStaticFramework",
        "//test/starlark_tests/resources:objc_shared_lib_with_resources",
    ],
)

ios_application(
    name = "app_with_imported_static_fmwk_and_ext",
    bundle_id = "com.google.example",
    extensions = [":ext"],
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedStaticFramework",
        "//test/starlark_tests/resources:another_plist_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_static_framework_import(
    name = "iOSImportedStaticFramework",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [":iOSStaticFramework"],
    tags = common.fixture_tags,
)

objc_library(
    name = "iOSStaticFramework_lib",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.m"],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
)

apple_static_xcframework(
    name = "iOSStaticFramework_xcframework",
    bundle_format = "framework",
    bundle_id = "com.google.iOSStaticFramework",
    bundle_name = "iOSStaticFramework",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    resources = ["//test/starlark_tests/resources:SharedStaticFrameworkResources"],
    tags = common.fixture_tags,
    deps = [
        ":iOSStaticFramework_lib",
    ],
)

genrule(
    name = "iOSStaticFramework",
    srcs = [":iOSStaticFramework_xcframework"],
    outs = [
        "iOSStaticFramework.framework/Headers/SharedClass.h",
        "iOSStaticFramework.framework/Headers/iOSStaticFramework.h",
        "iOSStaticFramework.framework/SharedStaticFrameworkResources.bundle/sample.plist",
        "iOSStaticFramework.framework/Info.plist",
        "iOSStaticFramework.framework/Modules/module.modulemap",
        "iOSStaticFramework.framework/iOSStaticFramework",
    ],
    cmd = common.extract_xcframework_cmd("iOSStaticFramework"),
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_mismatched_xcframework_import",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
        "//test/starlark_tests/targets_under_test/apple:ios_imported_xcframework_with_static_xcframework",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_min_os_baseline",
    bundle_id = "com.google.example",
    extensions = [":ext_min_os_nplus1"],
    families = ["iphone"],
    frameworks = [":fmwk_min_os_baseline"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_lib_with_fmwk_lib_dep",
        "//test/starlark_tests/resources:fmwk_lib",
    ],
)

ios_extension(
    name = "ext_min_os_nplus1",
    bundle_id = "com.google.example.ext",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_min_os_baseline"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.nplus1,
    tags = common.fixture_tags,
    deps = [
        ":main_lib_with_fmwk_lib_dep",
        "//test/starlark_tests/resources:fmwk_lib",
    ],
)

ios_framework(
    name = "fmwk_min_os_baseline",
    hdrs = ["//test/starlark_tests/resources:common.h"],
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:fmwk_lib",
    ],
)

objc_library(
    name = "main_lib_with_fmwk_lib_dep",
    srcs = [":main_lib_with_fmwk_lib_dep_file"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:fmwk_lib"],
)

write_file(
    name = "main_lib_with_fmwk_lib_dep_file",
    out = "main_lib_with_fmwk_lib_dep_file.m",
    content = ["""
int main() {
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_app_clip",
    app_clips = [":app_clip"],
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_app_clip(
    name = "app_clip",
    bundle_id = "com.google.example.clip",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_app_clip(
    name = "app_clip_no_entitlements_no_profile",
    bundle_id = "com.google.example.clip",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_app_clip_with_swift_support",
    app_clips = [":app_clip_with_swift_support"],
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_concurrency_main_lib",
    ],
)

ios_app_clip(
    name = "app_clip_with_swift_support",
    bundle_id = "com.google.example.clip",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_concurrency_main_lib",
    ],
)
# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_ext_with_fmwk_provisioned",
    bundle_id = "com.google.example",
    extensions = [":ext_with_fmwk_provisioned"],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_framework_and_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":fmwk_with_resources",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
        "//test/starlark_tests/resources:objc_shared_lib_with_resources",
    ],
)

ios_framework(
    name = "fmwk_with_resources",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-application_extension"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib_with_resources",
    ],
)

ios_application(
    name = "app_with_framework_and_shared_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [
        ":fmwk_with_resources",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:lib_with_structured_resources",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_multiple_refs_to_same_structured_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:app_structured_resources_lib",
        "//test/starlark_tests/resources:fmwk_structured_resources_lib",
        "//test/starlark_tests/resources:lib_with_structured_resources",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_multiple_resource_bundles_with_shared_resources",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:bundle_library_apple_lib",
        "//test/starlark_tests/resources:bundle_library_ios_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_resource_bundle_with_structured_resource_group",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = ["//test/starlark_tests/resources:resource_bundle_with_structured_resource_group"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_resource_group_with_resource_bundle",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = ["//test/starlark_tests/resources:resources_with_resource_bundle"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_nplus1_min_os_and_baseline_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_min_os_baseline_with_bundle"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.nplus1,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_baseline_min_os_and_nplus1_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_min_os_nplus1"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_fmwk_with_bundle_resources",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_min_os_baseline_with_bundle"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_min_os_nplus1",
    hdrs = ["//test/starlark_tests/resources:common.h"],
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.nplus1,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_min_os_baseline_with_bundle",
    hdrs = ["//test/starlark_tests/resources:common.h"],
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_ext",
    bundle_id = "com.google.example",
    extensions = [":ext"],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_extensionkit_ext",
    bundle_id = "com.google.example",
    extensions = [":extensionkit_ext"],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_ext_and_fmwk_provisioned",
    bundle_id = "com.google.example",
    extensions = [":ext_with_fmwk_provisioned"],
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":fmwk_with_provisioning",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ext",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:another_plist_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ext_multiple_infoplists",
    bundle_id = "com.google.example.ext",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
        "//test/starlark_tests/resources:Another.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ext_with_fmwk_provisioned",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":fmwk_with_provisioning",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "swift_ext",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

ios_extension(
    name = "extensionkit_ext",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensionkit_extension = True,
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:ExtensionKitInfo.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_application(
    name = "app_with_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# Enables duplicate linked object validation on the application only. Its framework always provides
# its linkmap, so the application is validated against it.
ios_application(
    name = "app_with_fmwk_duplicate_linked_objects_validation_only_on_app",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    features = ["apple.validate_duplicate_linked_objects"],
    frameworks = [":fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# Enables duplicate linked object validation on the test bundle only. Its test host doesn't validate,
# so it doesn't provide its linkmap, which is an error.
ios_unit_test(
    name = "unit_test_validating_with_non_validating_host",
    families = [
        "iphone",
        "ipad",
    ],
    features = ["apple.validate_duplicate_linked_objects"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_app_with_fmwk_host",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_application(
    name = "app_with_two_fmwk_provisioned",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":fmwk_with_provisioning",
        ":second_fmwk_with_provisioning",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_fmwk_with_fmwk_provisioned",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_with_fmwk_with_provisioning"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_fmwk_importing_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_with_provisioning_importing_fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_fmwk_with_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_with_fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
    deps = [
        "//test/starlark_tests/resources:ios_non_localized_assets_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_linkopts",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-alias",
        "_main",
        "_linkopts_test_main",
        "-exported_symbol",
        "_linkopts_test_main",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_additional_linker_inputs",
    additional_linker_inputs = [
        "//test/starlark_tests/resources:ExportAnotherFunctionMain.exp",
    ],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-exported_symbols_list",
        "$(execpath //test/starlark_tests/resources:ExportAnotherFunctionMain.exp)",
        "-dead_strip",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_no_version",
    hdrs = ["//test/starlark_tests/resources:common.h"],
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info-noversion.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk",
    hdrs = ["//test/starlark_tests/resources:common.h"],
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_dead_stripped",
    bundle_id = "com.google.example.framework",
    exported_symbols_lists = [
        "//test/starlark_tests/resources:ExportAnotherFunctionShared.exp",
    ],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-dead_strip"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_dead_stripped_two_exported_symbol_lists",
    bundle_id = "com.google.example.framework",
    exported_symbols_lists = [
        "//test/starlark_tests/resources:ExportAnotherFunctionShared.exp",
        "//test/starlark_tests/resources:ExportDontCallMeShared.exp",
    ],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-dead_strip"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_stripped",
    bundle_id = "com.google.example.framework",
    exported_symbols_lists = [
        "//test/starlark_tests/resources:ExportAnotherFunctionShared.exp",
    ],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-x"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_stripped_two_exported_symbol_lists",
    bundle_id = "com.google.example.framework",
    exported_symbols_lists = [
        "//test/starlark_tests/resources:ExportAnotherFunctionShared.exp",
        "//test/starlark_tests/resources:ExportDontCallMeShared.exp",
    ],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-x"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_with_provisioning",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_with_provisioning_importing_fmwk",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_fmwk_depending_lib",
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "second_fmwk_with_provisioning",
    bundle_id = "com.google.example.frameworktoo",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_with_fmwk",
    bundle_id = "com.google.example.frameworkception",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
)

ios_framework(
    name = "fmwk_with_fmwk_with_provisioning",
    bundle_id = "com.google.example.frameworkception",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":fmwk_with_provisioning"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_multiple_infoplists",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
        "//test/starlark_tests/resources:Another.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for Apple dynamic framework import tests.

# Objective-C app with imported Objective-C dynamic framework.
ios_application(
    name = "app_with_imported_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":dynamic_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_fmwk_depending_lib",
    srcs = [":dynamic_fmwk_depending_lib_file"],
    data = ["//test/starlark_tests/resources:Another.plist"],
    tags = common.fixture_tags,
    deps = [":iOSImportedDynamicFramework"],
)

write_file(
    name = "dynamic_fmwk_depending_lib_file",
    out = "DynamicFmwkDependingLib.m",
    content = ["""
#import <iOSDynamicFramework/iOSDynamicFramework.h>

int dynamic_fmwk_depending_lib_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Swift app with imported Objective-C dynamic framework.
ios_application(
    name = "swift_app_with_imported_dynamic_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":dynamic_fmwk_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "dynamic_fmwk_depending_swift_lib",
    srcs = [":dynamic_fmwk_depending_swift_lib_file"],
    data = ["//test/starlark_tests/resources:Another.plist"],
    tags = common.fixture_tags,
    deps = [":iOSImportedDynamicFramework"],
)

write_file(
    name = "dynamic_fmwk_depending_swift_lib_file",
    out = "DynamicFmwkDependingSwiftLib.swift",
    content = ["""
import iOSDynamicFramework

func dynamic_fmwk_depending_swift_lib_function() {
  let sharedClass = SharedClass()
  sharedClass.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_imported_dynamic_fmwk_and_ext",
    bundle_id = "com.google.example",
    extensions = [":ext"],
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedDynamicFramework",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_dynamic_framework_import(
    name = "iOSImportedDynamicFramework",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [":iOSDynamicFramework"],
    tags = common.fixture_tags,
)

objc_library(
    name = "iOSDynamicFramework_lib",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.m"],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
)

apple_xcframework(
    name = "iOSDynamicFramework_xcframework",
    bundle_id = "com.google.example",
    bundle_name = "iOSDynamicFramework",
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    ios = {
        "simulator": [
            "x86_64",
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    resources = ["//test/starlark_tests/resources:Another.plist"],
    tags = common.fixture_tags,
    visibility = ["//visibility:public"],
    deps = [
        ":iOSDynamicFramework_lib",
    ],
)

genrule(
    name = "iOSDynamicFramework",
    srcs = [":iOSDynamicFramework_xcframework"],
    outs = [
        "iOSDynamicFramework.framework/Headers/SharedClass.h",
        "iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
        "iOSDynamicFramework.framework/Another.plist",
        "iOSDynamicFramework.framework/Info.plist",
        "iOSDynamicFramework.framework/Modules/module.modulemap",
        "iOSDynamicFramework.framework/iOSDynamicFramework",
    ],
    cmd = common.extract_xcframework_cmd("iOSDynamicFramework"),
    tags = common.fixture_tags,
    visibility = ["//visibility:public"],
)

genrule(
    name = "second_iOSDynamicFramework",
    srcs = [":iOSDynamicFramework_xcframework"],
    outs = [
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Headers/SharedClass.h",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Headers/iOSDynamicFramework.h",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Another.plist",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Info.plist",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Modules/module.modulemap",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/iOSDynamicFramework",
    ],
    cmd = common.extract_xcframework_cmd("iOSDynamicFramework"),
    tags = common.fixture_tags,
    visibility = ["//visibility:public"],
)

apple_dynamic_framework_import(
    name = "second_iOSImportedDynamicFramework",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [":second_iOSDynamicFramework"],
    tags = common.fixture_tags,
)

apple_dynamic_framework_import(
    name = "iOSImportedDynamicFrameworkWithMultiplePaths",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [
        ":iOSDynamicFramework",
        "second_iOSDynamicFramework/iOSDynamicFramework.framework/Another.plist",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_conflicting_imported_dynamic_fmwks",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedDynamicFramework",
        ":second_iOSImportedDynamicFramework",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_multiple_paths_in_single_imported_dynamic_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":iOSImportedDynamicFrameworkWithMultiplePaths",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# --------------------------------------------------------------------------------------------------
# Targets for Apple static framework import tests.

# Objective-C app with imported Objective-C static framework.
ios_application(
    name = "app_with_imported_static_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":static_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "static_fmwk_depending_lib",
    srcs = [":static_fmwk_depending_lib_file"],
    data = ["//test/starlark_tests/resources:Another.plist"],
    tags = common.fixture_tags,
    deps = [":iOSImportedStaticFramework"],
)

write_file(
    name = "static_fmwk_depending_lib_file",
    out = "StaticFmwkDependingLib.m",
    content = ["""
#import <iOSStaticFramework/iOSStaticFramework.h>

int static_fmwk_depending_lib_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Objective-C app with imported Swift static framework.
ios_application(
    name = "app_with_imported_swift_static_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":swift_static_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "swift_static_fmwk_depending_lib",
    srcs = [":swift_static_fmwk_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":iOSImportedSwiftStaticFramework"],
)

write_file(
    name = "swift_static_fmwk_depending_lib_file",
    out = "SwiftStaticFmwkDependingLib.m",
    content = ["""
#import <iOSSwiftStaticFramework/iOSSwiftStaticFramework.h>

int swift_static_fmwk_depending_lib_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Objective-C app with imported Swift static framework without Swift module interface files.
ios_application(
    name = "app_with_imported_swift_static_fmwk_without_module_interface_files",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":swift_static_without_module_interfaces_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "swift_static_without_module_interfaces_fmwk_depending_lib",
    srcs = [":swift_static_without_module_interfaces_fmwk_depending_lib_src"],
    tags = common.fixture_tags,
    deps = [":iOSImportedSwiftStaticFrameworkWithoutModuleInterface"],
)

write_file(
    name = "swift_static_without_module_interfaces_fmwk_depending_lib_src",
    out = "SwiftStaticFmwkWithoutInterfaceFilesDependingLib.m",
    content = ["""
#import <iOSSwiftStaticFrameworkWithoutModuleInterfaces/iOSSwiftStaticFrameworkWithoutModuleInterfaces.h>

int swift_static_without_module_interfaces_fmwk_depending_lib_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Swift app with imported Swift static framework.
ios_application(
    name = "swift_app_with_imported_swift_static_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":swift_static_fmwk_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "swift_static_fmwk_depending_swift_lib",
    srcs = [":swift_static_fmwk_depending_swift_lib_file"],
    module_name = "swift_static_fmwk_depending_swift_lib",
    tags = common.fixture_tags,
    deps = [":iOSImportedSwiftStaticFramework"],
)

write_file(
    name = "swift_static_fmwk_depending_swift_lib_file",
    out = "SwiftStaticFmwkDependingSwiftLib.swift",
    content = ["""
import iOSSwiftStaticFramework

func swift_static_fmwk_depending_swift_lib_function() {
  let sharedClass = SharedClass()
  sharedClass.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

apple_static_framework_import(
    name = "iOSImportedSwiftStaticFramework",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [":iOSSwiftStaticFramework"],
    tags = common.fixture_tags,
)

filegroup(
    name = "iOSSwiftStaticFramework_package_swiftinterfaces",
    srcs = [":iOSSwiftStaticFramework_xcframework"],
    output_group = "package_swiftinterfaces",
    tags = common.fixture_tags,
)

apple_static_framework_import(
    name = "iOSImportedSwiftStaticFrameworkWithPackageSwiftinterface",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [
        ":iOSSwiftStaticFramework",
        ":iOSSwiftStaticFramework_package_swiftinterfaces",
    ],
    tags = common.fixture_tags,
)

apple_static_framework_import(
    name = "iOSImportedSwiftStaticFrameworkWithMultiSlicePackageSwiftinterfaces",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [
        ":iOSSwiftStaticFramework",
        ":ios_swift_dynamic_xcframework_package_swiftinterfaces",
    ],
    tags = common.fixture_tags,
)

apple_static_framework_import(
    name = "iOSImportedSwiftStaticFrameworkWithoutModuleInterface",
    features = ["-swift.layering_check_for_c_deps"],
    framework_imports = [":iOSSwiftStaticFrameworkWithoutModuleInterfaces"],
    has_swift = True,
    tags = common.fixture_tags,
)

apple_static_xcframework(
    name = "iOSSwiftStaticFramework_xcframework",
    bundle_format = "framework",
    bundle_id = "com.google.iOSSwiftStaticFramework",
    bundle_name = "iOSSwiftStaticFramework",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "arm64",
            "x86_64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources/frameworks:swift_library",
    ],
)

genrule(
    name = "iOSSwiftStaticFramework",
    srcs = [":iOSSwiftStaticFramework_xcframework"],
    # buildifier: disable=platform-specific-binaries
    outs = [
        "iOSSwiftStaticFramework.framework/Headers/iOSSwiftStaticFramework.h",
        "iOSSwiftStaticFramework.framework/Info.plist",
        "iOSSwiftStaticFramework.framework/Modules/iOSSwiftStaticFramework.swiftmodule/arm64.swiftdoc",
        "iOSSwiftStaticFramework.framework/Modules/iOSSwiftStaticFramework.swiftmodule/arm64.swiftinterface",
        "iOSSwiftStaticFramework.framework/Modules/iOSSwiftStaticFramework.swiftmodule/x86_64.swiftdoc",
        "iOSSwiftStaticFramework.framework/Modules/iOSSwiftStaticFramework.swiftmodule/x86_64.swiftinterface",
        "iOSSwiftStaticFramework.framework/Modules/module.modulemap",
        "iOSSwiftStaticFramework.framework/iOSSwiftStaticFramework",
    ],
    cmd = common.extract_xcframework_cmd("iOSSwiftStaticFramework"),
    tags = common.fixture_tags,
)

apple_static_xcframework(
    name = "iOSSwiftStaticFrameworkWithoutModuleInterfaces_xcframework",
    bundle_format = "framework",
    bundle_id = "com.google.iOSSwiftStaticFrameworkWithoutModuleInterfaces",
    bundle_name = "iOSSwiftStaticFrameworkWithoutModuleInterfaces",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    tags = common.fixture_tags,
    deps = [
        ":iOSSwiftStaticFrameworkWithoutModuleInterfaces_swift_lib",
    ],
)

genrule(
    name = "iOSSwiftStaticFrameworkWithoutModuleInterfaces",
    srcs = [":iOSSwiftStaticFrameworkWithoutModuleInterfaces_xcframework"],
    # buildifier: disable=platform-specific-binaries
    outs = [
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Headers/SharedObjCClass.h",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Headers/iOSSwiftStaticFrameworkWithoutModuleInterfaces-Swift.h",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Headers/iOSSwiftStaticFrameworkWithoutModuleInterfaces.h",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Info.plist",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Modules/iOSSwiftStaticFrameworkWithoutModuleInterfaces.swiftmodule/arm64.swiftdoc",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Modules/iOSSwiftStaticFrameworkWithoutModuleInterfaces.swiftmodule/arm64.swiftinterface",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/Modules/module.modulemap",
        "iOSSwiftStaticFrameworkWithoutModuleInterfaces.framework/iOSSwiftStaticFrameworkWithoutModuleInterfaces",
    ],
    cmd = common.extract_xcframework_cmd("iOSSwiftStaticFrameworkWithoutModuleInterfaces"),
    tags = common.fixture_tags,
)

# -----------------------------------------------------------------------------------------
# Targets for Apple dynamic XCFramework import tests.

# Objective-C app with imported Objective-C XCFramework.
ios_application(
    name = "app_with_imported_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_xcframework_depending_lib",
    srcs = [":dynamic_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework"],
)

write_file(
    name = "dynamic_xcframework_depending_lib_file",
    out = "lib_with_imported_objc_xcframework.m",
    content = ["""
#import <generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.h>

int dynamic_xcframework_depending_lib_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Swift app with imported Objective-C XCFramework.
ios_application(
    name = "swift_app_with_imported_objc_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":dynamic_objc_xcframework_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "dynamic_objc_xcframework_depending_swift_lib",
    srcs = [":swift_with_framework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework"],
)

write_file(
    name = "swift_with_framework_src",
    out = "SwiftWithObjcFramework.swift",
    content = ["""
import generated_dynamic_xcframework_with_headers

func swift_with_framework_function() {
  let sc = generated_dynamic_xcframework_with_headers.SharedClass()
  sc.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

apple_dynamic_xcframework_import(
    name = "ios_imported_dynamic_xcframework",
    expected_secure_features = [
        "cpp_typed_allocator_support",
    ],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_dynamic_xcframework_with_headers"],
)

objc_library(
    name = "xcframework_shared_class",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.m"],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
)

apple_xcframework(
    name = "dynamic_xcframework_with_headers",
    bundle_id = "com.google.example",
    bundle_name = "generated_dynamic_xcframework_with_headers",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.h",
    ],
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        ":xcframework_shared_class",
    ],
)

genrule(
    name = "generated_dynamic_xcframework_with_headers",
    srcs = [":dynamic_xcframework_with_headers"],
    outs = [
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/Info.plist",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Info.plist",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Headers/SharedClass.h",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Headers/generated_dynamic_xcframework_with_headers.h",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Modules/module.modulemap",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Info.plist",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Headers/SharedClass.h",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Headers/generated_dynamic_xcframework_with_headers.h",
        "generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Modules/module.modulemap",
    ],
    cmd = common.extract_xcframework_cmd("generated_dynamic_xcframework_with_headers"),
    tags = common.fixture_tags,
)

genrule(
    name = "second_generated_dynamic_xcframework_with_headers",
    srcs = [":dynamic_xcframework_with_headers"],
    outs = [
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/Info.plist",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Info.plist",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Headers/SharedClass.h",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Headers/generated_dynamic_xcframework_with_headers.h",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_dynamic_xcframework_with_headers.framework/Modules/module.modulemap",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/generated_dynamic_xcframework_with_headers",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Info.plist",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Headers/SharedClass.h",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Headers/generated_dynamic_xcframework_with_headers.h",
        "second_generated_dynamic_xcframework_with_headers/generated_dynamic_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_dynamic_xcframework_with_headers.framework/Modules/module.modulemap",
    ],
    cmd = common.extract_xcframework_cmd("second_generated_dynamic_xcframework_with_headers"),
    tags = common.fixture_tags,
)

apple_dynamic_xcframework_import(
    name = "second_ios_imported_dynamic_xcframework",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":second_generated_dynamic_xcframework_with_headers"],
)

ios_application(
    name = "app_with_conflicting_imported_dynamic_xcframeworks",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":ios_imported_dynamic_xcframework",
        ":second_ios_imported_dynamic_xcframework",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# Objective-C app with imported Swift XCFramework.
ios_application(
    name = "app_with_imported_swift_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_swift_xcframework_depending_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_swift_xcframework_depending_objc_lib",
    srcs = [":objc_with_framework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_swift_dynamic_xcframework"],
)

write_file(
    name = "objc_with_framework_src",
    out = "ObjcWithFramework.m",
    content = ["""
#import <Swift3PFmwkWithGenHeader/Swift3PFmwkWithGenHeader.h>

int objc_with_framework_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Swift app with imported Swift XCFramework.
ios_application(
    name = "swift_app_with_imported_swift_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":dynamic_swift_xcframework_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "dynamic_swift_xcframework_depending_swift_lib",
    srcs = [":swift_with_dynamic_swift_framework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_swift_dynamic_xcframework"],
)

write_file(
    name = "swift_with_dynamic_swift_framework_src",
    out = "SwiftWithDynamicSwiftFramework.swift",
    content = ["""
import Swift3PFmwkWithGenHeader

func swift_with_dynamic_swift_framework_function() {
  let sc = Swift3PFmwkWithGenHeader.SharedClass()
  sc.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

apple_dynamic_xcframework_import(
    name = "ios_imported_swift_dynamic_xcframework",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":ios_swift_dynamic_xcframework"],
)

filegroup(
    name = "ios_swift_dynamic_xcframework_package_swiftinterfaces",
    srcs = ["//test/starlark_tests/targets_under_test/apple:ios_swift_3p_xcframework_with_generated_header"],
    output_group = "package_swiftinterfaces",
    tags = common.fixture_tags,
)

apple_dynamic_xcframework_import(
    name = "ios_imported_swift_dynamic_xcframework_with_package_swiftinterface",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [
        ":ios_swift_dynamic_xcframework",
        ":ios_swift_dynamic_xcframework_package_swiftinterfaces",
    ],
)

genrule(
    name = "ios_swift_dynamic_xcframework",
    srcs = ["//test/starlark_tests/targets_under_test/apple:ios_swift_3p_xcframework_with_generated_header"],
    outs = [
        "Swift3PFmwkWithGenHeader.xcframework/Info.plist",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Info.plist",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Headers/Swift3PFmwkWithGenHeader.h",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/arm64.swiftdoc",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/arm64.swiftinterface",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64/Swift3PFmwkWithGenHeader.framework/Modules/module.modulemap",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Swift3PFmwkWithGenHeader",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Headers/Swift3PFmwkWithGenHeader.h",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Info.plist",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/arm64.swiftdoc",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/arm64.swiftinterface",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/x86_64.swiftdoc",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Modules/Swift3PFmwkWithGenHeader.swiftmodule/x86_64.swiftinterface",
        "Swift3PFmwkWithGenHeader.xcframework/ios-arm64_x86_64-simulator/Swift3PFmwkWithGenHeader.framework/Modules/module.modulemap",
    ],
    cmd = common.extract_xcframework_cmd("ios_swift_dynamic_xcframework"),
    tags = common.fixture_tags,
)

# Swift app with imported Objective-C static framework.
ios_application(
    name = "swift_app_with_imported_static_fmwk",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":static_fmwk_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "static_fmwk_depending_swift_lib",
    srcs = [":static_fmwk_depending_swift_lib_file"],
    tags = common.fixture_tags,
    deps = [":iOSImportedStaticFramework"],
)

write_file(
    name = "static_fmwk_depending_swift_lib_file",
    out = "StaticFmwkDependingSwiftLib.swift",
    content = ["""
import iOSStaticFramework

func static_fmwk_depending_swift_lib_cuntion() {
  let sharedClass = SharedClass()
  sharedClass.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

# ---------------------------------------------------------------------------------------
# Targets for Apple static XCFramework import tests.

# Objective-C app with imported Objective-C XCFramework
ios_application(
    name = "app_with_imported_xcframework_with_static_library",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        ":static_xcframework_depending_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "static_xcframework_depending_objc_lib",
    srcs = [":objc_with_static_xcframework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_static_xcframework"],
)

write_file(
    name = "objc_with_static_xcframework_src",
    out = "ObjcWithXCFrameworkStaticLibrary.m",
    content = ["""
#import <generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.h>

int objc_with_static_xcframework_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Objective-C app with imported Swift XCFramework
ios_application(
    name = "app_with_imported_swift_xcframework_with_static_library",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":swift_static_xcframework_depending_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "swift_static_xcframework_depending_objc_lib",
    srcs = [":objc_with_swift_static_xcframework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_swift_static_xcframework"],
)

write_file(
    name = "objc_with_swift_static_xcframework_src",
    out = "ObjcWithSwiftXCFrameworkStaticLibrary.m",
    content = ["""
#import <generated_swift_static_xcframework/generated_swift_static_xcframework.h>

int objc_with_swift_static_xcframework_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

# Objective-C app with imported Swift XCFramework with no .swiftmodule files and has_swift enabled
ios_application(
    name = "app_with_imported_swift_xcframework_with_static_library_without_swiftmodule",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":swift_static_xcframework_without_swiftmodule_depending_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "swift_static_xcframework_without_swiftmodule_depending_objc_lib",
    srcs = [":objc_with_swift_static_xcframework_without_swiftmodule_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_swift_static_xcframework_without_swiftmodule_and_has_swift_enabled"],
)

write_file(
    name = "objc_with_swift_static_xcframework_without_swiftmodule_src",
    out = "ObjcWithSwiftXCFrameworkStaticLibraryWithoutSwiftmodule.m",
    content = ["""
#import <generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.h>

int objc_with_swift_static_xcframework_without_swiftmodule_function() {
  SharedClass *sharedClass = [[SharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "ios_imported_swift_static_xcframework_without_swiftmodule_and_has_swift_enabled",
    has_swift = True,
    tags = common.fixture_tags,
    xcframework_imports = [":generated_swift_static_xcframework_without_swiftmodule"],
)

apple_static_xcframework(
    name = "generated_swift_static_xcframework_without_swiftmodule_xcframework",
    bundle_name = "generated_swift_static_xcframework_without_swiftmodule",
    ios = {
        "simulator": [
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    tags = common.fixture_tags,
    deps = [
        ":generated_swift_static_xcframework_without_swiftmodule_swift_lib",
    ],
)

genrule(
    name = "generated_swift_static_xcframework_without_swiftmodule",
    srcs = [":generated_swift_static_xcframework_without_swiftmodule_xcframework"],
    # buildifier: disable=platform-specific-binaries
    outs = [
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/Info.plist",
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework_without_swiftmodule/SharedObjCClass.h",
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule-Swift.h",
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.h",
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework_without_swiftmodule/module.modulemap",
        "generated_swift_static_xcframework_without_swiftmodule/generated_swift_static_xcframework_without_swiftmodule.xcframework/ios-arm64-simulator/generated_swift_static_xcframework_without_swiftmodule.a",
    ],
    cmd = common.extract_xcframework_cmd("generated_swift_static_xcframework_without_swiftmodule"),
    tags = common.fixture_tags,
)

# Swift app with imported Objective-C XCFramework
ios_application(
    name = "swift_app_with_imported_xcframework_with_static_library",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":static_xcframework_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "static_xcframework_depending_swift_lib",
    srcs = [":static_xcframework_depending_swift_lib_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_static_xcframework"],
)

write_file(
    name = "static_xcframework_depending_swift_lib_src",
    out = "SwiftWithStaticFramework.swift",
    content = ["""
import generated_static_xcframework_with_headers

func static_xcframework_depending_swift_lib_function_function() {
  let sc = generated_static_xcframework_with_headers.SharedClass()
  sc.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "ios_imported_static_xcframework",
    expected_secure_features = [
        "cpp_typed_allocator_support",
    ],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_static_xcframework_with_headers"],
)

objc_library(
    name = "generated_static_xcframework_with_headers_lib",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.m"],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
)

apple_static_xcframework(
    name = "generated_static_xcframework_with_headers_xcframework",
    bundle_name = "generated_static_xcframework_with_headers",
    ios = {
        "simulator": [
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
    deps = [
        ":generated_static_xcframework_with_headers_lib",
    ],
)

genrule(
    name = "generated_static_xcframework_with_headers",
    srcs = [":generated_static_xcframework_with_headers_xcframework"],
    outs = [
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/Info.plist",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_arm64e/Headers/generated_static_xcframework_with_headers/SharedClass.h",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_arm64e/Headers/generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.h",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_arm64e/Headers/generated_static_xcframework_with_headers/module.modulemap",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_arm64e/generated_static_xcframework_with_headers.a",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers/SharedClass.h",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.h",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers/module.modulemap",
        "generated_static_xcframework_with_headers/generated_static_xcframework_with_headers.xcframework/ios-arm64_x86_64-simulator/generated_static_xcframework_with_headers.a",
    ],
    cmd = common.extract_xcframework_cmd("generated_static_xcframework_with_headers"),
    tags = common.fixture_tags,
)

# Swift app with imported Swift XCFramework
ios_application(
    name = "swift_app_with_imported_swift_xcframework_with_static_library",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,  # Before the stable Swift ABI
    tags = common.fixture_tags,
    deps = [
        ":static_swift_xcframework_depending_swift_lib",
        "//test/starlark_tests/resources:swift_main_lib",
    ],
)

swift_library(
    name = "static_swift_xcframework_depending_swift_lib",
    srcs = [":static_swift_xcframework_depending_swift_lib_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_swift_static_xcframework"],
)

write_file(
    name = "static_swift_xcframework_depending_swift_lib_src",
    out = "SwiftWithStaticSwiftFramework.swift",
    content = ["""
import generated_swift_static_xcframework

func static_swift_xcframework_depending_swift_lib_function() {
  let sc = generated_swift_static_xcframework.SharedClass()
  sc.doSomethingShared()

  let soc = generated_swift_static_xcframework.SharedObjCClass()
  soc.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "ios_imported_swift_static_xcframework",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_swift_static_xcframework"],
)

filegroup(
    name = "swift_static_xcframework_package_swiftinterfaces",
    srcs = [":swift_static_xcframework"],
    output_group = "package_swiftinterfaces",
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "ios_imported_swift_static_xcframework_with_package_swiftinterface",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [
        ":generated_swift_static_xcframework",
        ":swift_static_xcframework_package_swiftinterfaces",
    ],
)

apple_static_xcframework(
    name = "swift_static_xcframework",
    bundle_name = "generated_swift_static_xcframework",
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources/frameworks:swift_lib_for_static_xcframework",
    ],
)

genrule(
    name = "generated_swift_static_xcframework",
    srcs = [":swift_static_xcframework"],
    # buildifier: disable=platform-specific-binaries
    outs = [
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/Info.plist",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/generated_swift_static_xcframework.a",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework/SharedObjCClass.h",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework/generated_swift_static_xcframework.h",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework/generated_swift_static_xcframework-Swift.h",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/Headers/generated_swift_static_xcframework/module.modulemap",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/generated_swift_static_xcframework.swiftmodule/arm64.swiftdoc",
        "generated_swift_static_xcframework/generated_swift_static_xcframework.xcframework/ios-arm64-simulator/generated_swift_static_xcframework.swiftmodule/arm64.swiftinterface",
    ],
    cmd = common.extract_xcframework_cmd("generated_swift_static_xcframework"),
    tags = common.fixture_tags,
)

objc_library(
    name = "generated_static_xcframework_with_headers_and_no_modulemap_lib",
    srcs = ["//test/starlark_tests/resources/frameworks:SharedClass.m"],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
)

apple_static_xcframework(
    name = "generated_static_xcframework_with_headers_and_no_modulemap_xcframework",
    bundle_name = "generated_static_xcframework_with_headers_and_no_modulemap",
    ios = {
        "simulator": [
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = ["//test/starlark_tests/resources/frameworks:SharedClass.h"],
    tags = common.fixture_tags,
    deps = [
        ":generated_static_xcframework_with_headers_and_no_modulemap_lib",
    ],
)

genrule(
    name = "generated_static_xcframework_with_headers_and_no_modulemap",
    srcs = [":generated_static_xcframework_with_headers_and_no_modulemap_xcframework"],
    outs = [
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/Info.plist",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64/Headers/generated_static_xcframework_with_headers_and_no_modulemap/SharedClass.h",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64/Headers/generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.h",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64/Headers/generated_static_xcframework_with_headers_and_no_modulemap/module.modulemap",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64/generated_static_xcframework_with_headers_and_no_modulemap.a",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers_and_no_modulemap/SharedClass.h",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.h",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64_x86_64-simulator/Headers/generated_static_xcframework_with_headers_and_no_modulemap/module.modulemap",
        "generated_static_xcframework_with_headers_and_no_modulemap/generated_static_xcframework_with_headers_and_no_modulemap.xcframework/ios-arm64_x86_64-simulator/generated_static_xcframework_with_headers_and_no_modulemap.a",
    ],
    cmd = common.extract_xcframework_cmd("generated_static_xcframework_with_headers_and_no_modulemap"),
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_imported_static_framework_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":static_framework_xcframework_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_nplus1_minos_and_baseline_minos_imported_static_framework_xcframework",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.nplus1,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":static_framework_xcframework_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "static_framework_xcframework_depending_lib",
    srcs = [":static_framework_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_static_framework_xcframework_with_data_resources"],
)

write_file(
    name = "static_framework_xcframework_depending_lib_file",
    out = "static_framework_depending_src_file.m",
    content = ["""
#import <ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.h>

int static_fmwk_depending_lib_function() {
  ObjectiveCSharedClass *sharedClass = [[ObjectiveCSharedClass alloc] init];
  [sharedClass doSomethingShared];
  return 0;
}
"""],
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "ios_imported_static_framework_xcframework_with_data_resources",
    tags = common.fixture_tags,
    xcframework_imports = [":ios_static_framework_xcframework_with_data_resource_bundle"],
)

genrule(
    name = "ios_static_framework_xcframework_with_data_resource_bundle",
    srcs = ["//test/starlark_tests/targets_under_test/apple:ios_static_framework_xcframework_with_data_resource_bundle"],
    outs = [
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/Info.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/Another.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/Info.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/ios_static_framework_xcframework_with_data_resource_bundle",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/ios_static_framework_xcframework_with_data_resource_bundle.h",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/shared.h",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/Modules/module.modulemap",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/resource_bundle.bundle/custom_apple_resource_info.out",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64/ios_static_framework_xcframework_with_data_resource_bundle.framework/resource_bundle.bundle/Info.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Another.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Info.plist",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/ios_static_framework_xcframework_with_data_resource_bundle",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/ios_static_framework_xcframework_with_data_resource_bundle.h",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/shared.h",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Modules/module.modulemap",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/resource_bundle.bundle/custom_apple_resource_info.out",
        "ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/resource_bundle.bundle/Info.plist",
    ],
    cmd = common.extract_xcframework_cmd("ios_static_framework_xcframework_with_data_resource_bundle"),
    tags = common.fixture_tags,
)

genrule(
    name = "first_ios_static_framework_xcframework_with_data_resource_bundle",
    srcs = ["//test/starlark_tests/targets_under_test/apple:ios_static_framework_xcframework_with_data_resource_bundle"],
    outs = [
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/Info.plist",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Another.plist",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Info.plist",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/ios_static_framework_xcframework_with_data_resource_bundle",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/ios_static_framework_xcframework_with_data_resource_bundle.h",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/shared.h",
        "first_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Modules/module.modulemap",
    ],
    cmd = common.extract_xcframework_cmd("first_ios_static_framework_xcframework_with_data_resource_bundle"),
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "first_ios_imported_static_framework_xcframework_with_data_resources",
    tags = common.fixture_tags,
    xcframework_imports = [":first_ios_static_framework_xcframework_with_data_resource_bundle"],
)

genrule(
    name = "second_ios_static_framework_xcframework_with_data_resource_bundle",
    srcs = ["//test/starlark_tests/targets_under_test/apple:ios_static_framework_xcframework_with_data_resource_bundle"],
    outs = [
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/Info.plist",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Another.plist",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Info.plist",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/ios_static_framework_xcframework_with_data_resource_bundle",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/ios_static_framework_xcframework_with_data_resource_bundle.h",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Headers/shared.h",
        "second_ios_static_framework_xcframework_with_data_resource_bundle/ios_static_framework_xcframework_with_data_resource_bundle.xcframework/ios-arm64_x86_64-simulator/ios_static_framework_xcframework_with_data_resource_bundle.framework/Modules/module.modulemap",
    ],
    cmd = common.extract_xcframework_cmd("second_ios_static_framework_xcframework_with_data_resource_bundle"),
    tags = common.fixture_tags,
)

apple_static_xcframework_import(
    name = "second_ios_imported_static_framework_xcframework_with_data_resources",
    tags = common.fixture_tags,
    xcframework_imports = [":second_ios_static_framework_xcframework_with_data_resource_bundle"],
)

ios_application(
    name = "app_with_conflicting_imported_static_framework_xcframeworks",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":first_ios_imported_static_framework_xcframework_with_data_resources",
        ":second_ios_imported_static_framework_xcframework_with_data_resources",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_imported_xcframework_with_static_frameworks_no_root_infoplists",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.nplus1,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":infoplistless_static_framework_xcframework_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "infoplistless_static_framework_xcframework_depending_lib",
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/targets_under_test/apple:ios_imported_xcframework_with_static_frameworks_no_root_infoplists"],
)

# ---------------------------------------------------------------------------------------

ios_imessage_extension(
    name = "imessage_ext",
    app_icons = ["//test/testdata/resources:message_ext_app_icon_ios"],
    bundle_id = "com.google.example.MessagesExtension",
    bundle_name = "imessage-ext",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:MessagesExtensionInfo.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_imessage_extension(
    name = "imessage_ext_with_wrong_appicons",
    app_icons = ["//test/testdata/resources:app_icons_ios"],
    bundle_id = "com.google.example.MessagesExtension",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:MessagesExtensionInfo.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_ui_test(
    name = "ui_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_custom_bundle_id",
    bundle_id = "my.test.bundle.id",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_invalid_bundle_id",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_different_families",
    bundle_id = "com.google.exampletest",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_multiple_infoplists",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
        "//test/starlark_tests/resources:Another.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_with_fmwk",
    families = [
        "iphone",
    ],
    frameworks = [
        ":fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_dummy_runner",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_custom_test_host_bundle_name",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_minimal_custom_bundle_name",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_different_min_os",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.test_mismatch_high_threshold,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "simple_pointer_authentication_ui_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    test_host = ":simple_pointer_authentication_app_and_extension_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "simple_enhanced_security_ui_test_with_rule_level_disabled_features",
    families = [
        "iphone",
    ],
    features = [
        "-trivial_auto_var_init",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "simple_trivial_auto_var_init_ui_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# ---------------------------------------------------------------------------------------

ios_unit_test(
    name = "unit_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_custom_bundle_id",
    bundle_id = "my.test.bundle.id",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_invalid_bundle_id",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_different_families",
    bundle_id = "com.google.exampletest",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_multiple_infoplists",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
        "//test/starlark_tests/resources:Another.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_no_host",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_fmwk",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_fmwk_and_host_with_fmwk",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_imported_fmwk",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_fmwk_from_objc_library_data",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_ios_framework",
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_host_importing_same_fmwk",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_imported_fmwk",
    deps = [
        ":dynamic_fmwk_depending_lib",
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_dummy_runner",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_swift_deps",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_swift_depending_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_different_min_os",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.test_mismatch_high_threshold,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "simple_pointer_authentication_unit_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    # The test_host should be similarly configured with "apple.enable_enhanced_security" so that it
    # can also be built for arm64e.
    test_host = ":simple_pointer_authentication_app_and_extension_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "simple_enhanced_security_unit_test_with_rule_level_disabled_features",
    families = [
        "iphone",
    ],
    features = [
        "-trivial_auto_var_init",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "simple_trivial_auto_var_init_unit_test",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for the app/test resource deduping test.

objc_library(
    name = "app_lib",
    data = [
        "//test/starlark_tests/resources:empty.strings",
    ],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:shared_lib"],
)

objc_library(
    name = "test_lib",
    data = [
        "//test/starlark_tests/resources:nonlocalized.strings",
    ],
    tags = common.fixture_tags,
    deps = [":app_lib"],
)

objc_library(
    name = "main_lib",
    tags = common.fixture_tags,
    deps = [
        ":app_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "dedupe_test_fmwk",
    bundle_id = "com.fmwk",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:shared_lib",
    ],
)

ios_application(
    name = "dedupe_test_app",
    bundle_id = "com.app",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [
        ":dedupe_test_fmwk",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":main_lib",
    ],
)

ios_unit_test(
    name = "dedupe_test_test",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":dedupe_test_app",
    deps = [
        ":test_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for iOS static framework tests.

ios_static_framework(
    name = "swift_ios_static_framework",
    bundle_name = "SwiftFmwk",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":SwiftFmwk"],
)

ios_static_framework(
    name = "static_fmwk_retaining",
    bundle_name = "StaticFmwkRetaining",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    retained_avoid_deps_library_suffixes = ["_objc_protos.a"],
    tags = common.fixture_tags,
    deps = [":shared_alwayslink_lib_for_retention"],
)

objc_library(
    name = "shared_alwayslink_lib_for_retention",
    srcs = ["//test/starlark_tests/resources:common.m"],
    hdrs = ["//test/starlark_tests/resources:common.h"],
    tags = common.fixture_tags,
    alwayslink = True,
)

ios_framework(
    name = "fmwk_alwayslink_shared_for_retention",
    bundle_id = "com.google.example.framework",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":shared_alwayslink_lib_for_retention"],
)

ios_application(
    name = "app_retaining_alwayslink_library",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_alwayslink_shared_for_retention"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_libraries = [
        "//test/starlark_tests/targets_under_test/ios:shared_alwayslink_lib_for_retention",
    ],
    tags = common.fixture_tags,
    deps = [
        ":shared_alwayslink_lib_for_retention",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_static_framework(
    name = "static_fmwk_with_swift_and_avoid_deps",
    avoid_deps = [":SwiftFmwkLowerLib"],
    bundle_name = "SwiftFmwkUpperLib",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":SwiftFmwkUpperLib"],
)

ios_static_framework(
    name = "static_framework_with_generated_header",
    bundle_name = "SwiftStaticFmwkWithGenHeader",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":SwiftStaticFmwkWithGenHeader"],
)

ios_static_framework(
    name = "static_framework_from_objc_library",
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":objc_library_with_sdk_dylib_and_framework"],
)

ios_static_framework(
    name = "static_framework_with_header_and_exclude_resources",
    hdrs = [
        "//test/starlark_tests/resources:shared.h",
    ],
    avoid_deps = [":framework_dependent_lib_with_resource"],
    exclude_resources = True,
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":static_framework_lib_with_resources"],
)

ios_static_framework(
    name = "static_framework_with_no_header_and_exclude_resources",
    avoid_deps = [":framework_dependent_lib_with_resource"],
    exclude_resources = True,
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":static_framework_lib_with_resources"],
)

ios_static_framework(
    name = "static_framework_with_transitive_resources",
    hdrs = [
        "//test/starlark_tests/resources:shared.h",
    ],
    avoid_deps = [":framework_dependent_lib_with_resource"],
    exclude_resources = False,
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":static_framework_lib_with_resources"],
)

write_file(
    name = "dummy_swift",
    out = "Dummy.swift",
    content = ["public struct Dummy {}"],
    tags = common.fixture_tags,
)

write_file(
    name = "dummy_swift_with_objc",
    out = "DummyWithObjc.swift",
    content = ["import Foundation; @objc public class Dummy: NSObject {}"],
    tags = common.fixture_tags,
)

swift_library(
    name = "SwiftFmwk",
    srcs = [":dummy_swift"],
    library_evolution = True,
    module_name = "SwiftFmwk",
    tags = common.fixture_tags,
)

swift_library(
    name = "SwiftFmwkUpperLib",
    srcs = [":dummy_swift"],
    library_evolution = True,
    module_name = "SwiftFmwkUpperLib",
    tags = common.fixture_tags,
    deps = [":SwiftFmwkLowerLib"],
)

swift_library(
    name = "SwiftFmwkLowerLib",
    srcs = [":dummy_swift"],
    module_name = "SwiftFmwkLowerLib",
    tags = common.fixture_tags,
    deps = [":SwiftFmwkLowestLib"],
)

swift_library(
    name = "SwiftFmwkLowestLib",
    srcs = [":dummy_swift"],
    module_name = "SwiftFmwkLowestLib",
    tags = common.fixture_tags,
)

swift_library(
    name = "SwiftStaticFmwkWithGenHeader",
    srcs = [":dummy_swift_with_objc"],
    generates_header = True,
    library_evolution = True,
    module_name = "SwiftStaticFmwkWithGenHeader",
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_library_with_sdk_dylib_and_framework",
    linkopts = ["-lc++"],
    sdk_dylibs = ["sqlite3"],
    sdk_frameworks = ["UIKit"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:fmwk_lib",
    ],
)

objc_library(
    name = "static_framework_lib_with_resources",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [
        "//test/testdata/resources:assets_ios",
        "//test/testdata/resources:nonlocalized.strings",
        "//test/testdata/resources:storyboard_ios.storyboard",
        "//test/testdata/resources:unversioned_datamodel",
        "//test/testdata/resources:versioned_datamodel",
        "//test/testdata/resources:view_ios.xib",
    ],
    tags = common.fixture_tags,
    deps = [":framework_dependent_lib_with_resource"],
    alwayslink = 1,
)

objc_library(
    name = "framework_dependent_lib_with_resource",
    data = [
        "//test/testdata/resources:view_ios.xib",
    ],
    tags = common.fixture_tags,
)

# ---------------------------------------------------------------------------------------
# Targets for Apple Frameworks propagated from objc_library/swift_library data attribute tests.

objc_library(
    name = "objc_lib_with_ios_framework",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [
        ":fmwk_with_resources",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_nplus1_framework_objc_lib_using_data",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_nplus1_ios_framework",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "objc_lib_with_nplus1_ios_framework",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [
        ":fmwk_min_os_nplus1",
    ],
    tags = common.fixture_tags,
)

runtime_framework_wrapper(
    name = "wrapped_runtime_fmwk",
    tags = common.fixture_tags,
    target = ":fmwk",
)

objc_library(
    name = "objc_lib_with_wrapped_runtime_fmwk",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [
        ":wrapped_runtime_fmwk",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_wrapped_runtime_fmwk_using_data",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_wrapped_runtime_fmwk",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_fmwk_and_ext_with_objc_lib_with_nested_ios_framework",
    bundle_id = "com.google.example",
    extensions = [":ext_with_objc_lib_with_nested_ios_framework"],
    families = ["iphone"],
    frameworks = [":fmwk"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_nested_ios_framework",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ext_with_objc_lib_with_nested_ios_framework",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_nested_ios_framework",
    ],
)

objc_library(
    name = "objc_lib_with_nested_ios_framework",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [":fmwk_with_fmwk"],
    tags = common.fixture_tags,
)

# ---------------------------------------------------------------------------------------
# Targets for AppIntents

ios_application(
    name = "app_with_app_intents",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_app_intent",
        "//test/starlark_tests/resources:swift_uikit_appdelegate",
    ],
)

ios_application(
    name = "app_with_transitive_app_intents",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_uikit_appdelegate_referencing_app_intent",
    ],
)

ios_application(
    name = "app_with_repeated_references_to_the_same_app_intent",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_app_intent",
        "//test/starlark_tests/resources:objc_lib_referencing_app_intent",
        "//test/starlark_tests/resources:swift_uikit_appdelegate_referencing_app_intent",
    ],
)

ios_application(
    name = "app_with_transitive_and_direct_app_intents",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_uikit_appdelegate_referencing_app_intent",
        "//test/starlark_tests/resources:widget_configuration_intent",
    ],
)

ios_application(
    name = "app_with_widget_configuration_intent",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.widget_configuration_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_uikit_appdelegate",
        "//test/starlark_tests/resources:widget_configuration_intent",
    ],
)

objc_library(
    name = "wrapped_cross_module_app_intent_extension",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:unhinted_cross_module_app_intent_extension",
    ],
)

ios_application(
    name = "app_with_cross_module_app_intent_extension",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.widget_configuration_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":wrapped_cross_module_app_intent_extension",
        "//test/starlark_tests/resources:swift_uikit_appdelegate",
    ],
)

ios_extension(
    name = "ext_with_app_intents",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_app_intent",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_framework_app_intents",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

ios_application(
    name = "app_with_no_exclusive_framework_app_intents",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_load_deferred_framework_app_intents",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":load_deferred_framework_app_intents",
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

ios_extension(
    name = "ext_with_framework_app_intents",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

ios_application(
    name = "app_with_ext_and_framework_app_intents",
    bundle_id = "com.google.example",
    extensions = [":ext_with_framework_app_intents"],
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main",
        "//test/starlark_tests/resources:framework_defined_app_intent",
    ],
)

objc_library(
    name = "load_deferred_framework_app_intents",
    data = [":framework_with_app_intents"],
)

ios_framework(
    name = "framework_with_app_intents",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "app_with_multi_module_framework_app_intents",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    frameworks = [":framework_with_multi_module_app_intents"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_app_intent_dependent_main_with_dependency",
        "//test/starlark_tests/resources:framework_defined_app_intent_with_dependency",
    ],
)

ios_framework(
    name = "framework_with_multi_module_app_intents",
    bundle_id = "com.google.example.framework",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_defined_app_intent_with_dependency",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_application(
    name = "app_with_transitive_widget_configuration_intent_dependency_in_app_intents_package",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.app_intents_package_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for base_bundle_id and bundle_id flows with and without shared capabilities.

ios_application(
    name = "app_with_no_bundle_id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_empty_bundle_id",
    bundle_id = "",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_just_dot_bundle_id",
    bundle_id = ".",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_leading_dot_bundle_id",
    bundle_id = ".my.bundle.id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_trailing_dot_bundle_id",
    bundle_id = "my.bundle.id.",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_double_dot_bundle_id",
    bundle_id = "my..bundle.id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_invalid_character_bundle_id",
    bundle_id = "my#bundle",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_capability_set_derived_bundle_id",
    bundle_name = "app-with-capability-set-derived-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_custom_bundle_id_suffix_derived_bundle_id",
    bundle_id_suffix = "bundle-id-suffix",
    bundle_name = "app-with-capability-set-derived-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_ambiguous_shared_capabilities_bundle_id",
    bundle_id = "com.bazel.app.example.bundle-id",
    bundle_name = "app-with-ambiguous-shared-capabilities-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_absent_shared_capabilities_bundle_id",
    bundle_name = "app-with-absent-shared-capabilities-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:empty_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_conflicting_shared_capabilities_bundle_id",
    bundle_name = "app-with-conflicting-shared-capabilities-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:alt_capability_set",
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "ext_with_capability_set_derived_bundle_id",
    bundle_name = "ext-with-capability-set-derived-bundle-id",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_framework(
    name = "fmwk_with_base_bundle_id_derived_bundle_id",
    base_bundle_id = "//test/starlark_tests/targets_under_test/apple/capabilities:base_bundle_id",
    bundle_name = "fmwk-with-base-bundle-id-derived-bundle-id",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_framework(
    name = "fmwk_with_ambiguous_base_bundle_id_derived_bundle_id",
    base_bundle_id = "//test/starlark_tests/targets_under_test/apple/capabilities:base_bundle_id",
    bundle_id = "com.bazel.app.example.bundle-id",
    bundle_name = "fmwk-with-base-bundle-id-derived-bundle-id",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:framework_resources_lib",
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_imessage_extension(
    name = "imessage_ext_with_capability_set_derived_bundle_id",
    bundle_name = "MessagesExtension",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:MessagesExtensionInfo.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    shared_capabilities = [
        "//test/starlark_tests/targets_under_test/apple/capabilities:base_capability_set",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_ui_test(
    name = "ui_test_with_base_bundle_id_derived_bundle_id",
    base_bundle_id = "//test/starlark_tests/targets_under_test/apple/capabilities:base_bundle_id",
    bundle_id_suffix = "ui-test-with-base-bundle-id-derived-bundle-id",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_base_bundle_id_derived_bundle_id",
    base_bundle_id = "//test/starlark_tests/targets_under_test/apple/capabilities:base_bundle_id",
    bundle_id_suffix = "unit-test-with-base-bundle-id-derived-bundle-id",
    families = [
        "iphone",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resources = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:resource_bundle",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for order_file testing.

write_file(
    name = "app_raw_order_file_a",
    out = "app_order_file_a.order",
    content = ["""
_dontCallMeMain
_anotherFunctionMain
"""],
    tags = common.fixture_tags,
)

write_file(
    name = "app_raw_order_file_b",
    out = "app_order_file_b.order",
    content = ["""
_main
_dontCallMeMain
"""],
    tags = common.fixture_tags,
)

write_file(
    name = "app_raw_order_file_c",
    out = "app_order_file_c.order",
    content = ["""
_main
"""],
    tags = common.fixture_tags,
)

apple_order_file(
    name = "app_order_file",
    srcs = [
        # Order matters.
        ":app_raw_order_file_b",
        ":app_raw_order_file_a",
        ":app_raw_order_file_c",
    ],
)

ios_application(
    name = "app_with_order_file",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":app_order_file",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for apple_resource_locales testing.

ios_application(
    name = "ios_locale_it",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resource_locales = "//test/starlark_tests/resources:locales_it",
    resources = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_locale_unfiltered",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_locale_it_and_sw",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resource_locales = "//test/starlark_tests/resources:locales_it_and_sw",
    resources = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "ios_locale_all_and_sw",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resource_locales = "//test/starlark_tests/resources:locales_all_and_sw",
    resources = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_unit_test(
    name = "ios_unit_test_locale_it",
    bundle_id = "com.google.exampletest",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    resource_locales = "//test/starlark_tests/resources:locales_it",
    resources = [
        "//test/starlark_tests/resources:localized_strings",
    ],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for secure_features testing.

ios_application(
    name = "simple_enhanced_security_app",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
        "cpp_typed_allocator_support",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_enhanced_security_app_with_extracted_entitlements",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_extracted_entitlements_without_enhanced_security",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_adopt_guard_objects_with_extracted_entitlements",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.adopt_guard_objects",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_enhanced_security_app_without_required_opt_in",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "cpp_typed_allocator_support",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_trivial_auto_var_init_app",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_enhanced_security_app_no_entitlements_no_profile",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_trivial_auto_var_init_app_no_entitlements_no_profile",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_enhanced_security_app_with_rule_level_disabled_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    features = [
        "-trivial_auto_var_init",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_with_fmwk_and_standard_extension",
    bundle_id = "com.google.example",
    extensions = [":ext"],
    families = ["iphone"],
    frameworks = [":fmwk_min_os_baseline"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_and_extension_with_fmwk",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensions = [":simple_pointer_authentication_extension"],
    families = ["iphone"],
    frameworks = [":fmwk_min_os_baseline"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_extension(
    name = "simple_pointer_authentication_extension",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_with_app_clip",
    app_clips = [":app_clip"],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_app_clip(
    name = "app_clip_with_pointer_authentication",
    bundle_id = "com.google.example.clip",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_with_app_clip_with_pointer_authentication",
    app_clips = [":app_clip_with_pointer_authentication"],
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_with_watchos_app",
    bundle_id = "com.google",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    watch_application = "//test/starlark_tests/targets_under_test/watchos:single_target_app_with_generic_ext",
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_pointer_authentication_app_with_pointer_authentication_watchos_app",
    bundle_id = "com.google",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    watch_application = "//test/starlark_tests/targets_under_test/watchos:simple_pointer_authentication_app",
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_static_framework(
    name = "enhanced_security_static_fmwk_with_rule_level_disabled_features",
    hdrs = [
        "//test/starlark_tests/resources:shared.h",
    ],
    features = [
        "-trivial_auto_var_init",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_static_framework(
    name = "trivial_auto_var_init_static_fmwk",
    hdrs = [
        "//test/starlark_tests/resources:shared.h",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_static_framework(
    name = "pointer_authentication_static_fmwk",
    hdrs = [
        "//test/starlark_tests/resources:shared.h",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

bool_flag(
    name = "enable_enhanced_security_test_flag",
    build_setting_default = True,
)

config_setting(
    name = "enable_enhanced_security_test_flag_off",
    flag_values = {
        ":enable_enhanced_security_test_flag": "False",
    },
)

ios_application(
    name = "simple_enhanced_security_app_with_flag_select",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = select({
        ":enable_enhanced_security_test_flag_off": [],
        "//conditions:default": [
            "apple.enable_enhanced_security",
        ],
    }),
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "simple_enhanced_security_app_without_enhanced_security_profile",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_arm64e_x1_only",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_arm64e_x1_only_with_extracted_entitlements",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_cpa",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_cpa_with_soft_mode",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
        "apple.checked_allocations_soft_mode",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_cpa_without_checked_allocations",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_all_subfeatures",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_enable_pure_data",
        "apple.checked_allocations_no_tagged_receive",
        "apple.checked_allocations_soft_mode",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_subfeature_without_checked_allocations",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations_soft_mode",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_multiple_subfeatures_without_checked_allocations",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations_no_tagged_receive",
        "apple.checked_allocations_enable_pure_data",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_checked_allocations_without_enhanced_security",
    bundle_id = "com.google.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = [
        "apple.checked_allocations",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_static_framework(
    name = "static_fmwk_with_checked_allocations",
    families = ["iphone"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "apple.checked_allocations",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_static_framework(
    name = "static_fmwk_with_cpa",
    families = ["iphone"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    secure_features = [
        "apple.checked_allocations",
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_shared_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_checked_allocations",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    secure_features = [
        "apple.checked_allocations",
        "apple.enable_enhanced_security",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_application(
    name = "secure_features_app_with_imported_dynamic_xcframework_and_no_expected_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
        "cpp_typed_allocator_support",
    ],
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_with_missing_expected_secure_features_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_xcframework_with_missing_expected_secure_features_depending_lib",
    srcs = [":dynamic_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework_with_missing_expected_secure_features"],
)

apple_dynamic_xcframework_import(
    name = "ios_imported_dynamic_xcframework_with_missing_expected_secure_features",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_dynamic_xcframework_with_headers"],
)

ios_application(
    name = "app_with_imported_dynamic_xcframework_and_unsupported_expected_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_with_unsupported_expected_secure_features_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_xcframework_with_unsupported_expected_secure_features_depending_lib",
    srcs = [":dynamic_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework_with_unsupported_expected_secure_features"],
)

apple_dynamic_xcframework_import(
    name = "ios_imported_dynamic_xcframework_with_unsupported_expected_secure_features",
    expected_secure_features = ["pointer_authentication"],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_dynamic_xcframework_with_headers"],
)

ios_application(
    name = "app_with_imported_dynamic_xcframework_and_checked_allocations",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_with_checked_allocations_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_xcframework_with_checked_allocations_depending_lib",
    srcs = [":dynamic_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework_with_checked_allocations"],
)

apple_dynamic_xcframework_import(
    name = "ios_imported_dynamic_xcframework_with_checked_allocations",
    expected_secure_features = ["apple.checked_allocations"],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_dynamic_xcframework_with_headers"],
)

ios_application(
    name = "app_with_imported_dynamic_xcframework_and_cpa",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_with_cpa_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "dynamic_xcframework_with_cpa_depending_lib",
    srcs = [":dynamic_xcframework_depending_lib_file"],
    tags = common.fixture_tags,
    deps = [":ios_imported_dynamic_xcframework_with_cpa"],
)

apple_dynamic_xcframework_import(
    name = "ios_imported_dynamic_xcframework_with_cpa",
    expected_secure_features = [
        "apple.checked_allocations_enforce_checked_pointer_arithmetic_overflow",
    ],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_dynamic_xcframework_with_headers"],
)

ios_application(
    name = "secure_features_app_with_imported_dynamic_xcframework_and_mismatched_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        ":dynamic_xcframework_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "secure_features_app_with_imported_static_xcframework_and_no_expected_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "apple.enable_enhanced_security",
        "cpp_typed_allocator_support",
    ],
    tags = common.fixture_tags,
    deps = [
        ":static_xcframework_with_missing_expected_secure_features_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "static_xcframework_with_missing_expected_secure_features_depending_lib",
    srcs = [":objc_with_static_xcframework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_static_xcframework_with_missing_expected_secure_features"],
)

apple_static_xcframework_import(
    name = "ios_imported_static_xcframework_with_missing_expected_secure_features",
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_static_xcframework_with_headers"],
)

ios_application(
    name = "app_with_imported_static_xcframework_and_unsupported_expected_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":static_xcframework_with_unsupported_expected_secure_features_depending_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "static_xcframework_with_unsupported_expected_secure_features_depending_lib",
    srcs = [":objc_with_static_xcframework_src"],
    tags = common.fixture_tags,
    deps = [":ios_imported_static_xcframework_with_unsupported_expected_secure_features"],
)

apple_static_xcframework_import(
    name = "ios_imported_static_xcframework_with_unsupported_expected_secure_features",
    expected_secure_features = ["pointer_authentication"],
    features = ["-swift.layering_check_for_c_deps"],
    tags = common.fixture_tags,
    xcframework_imports = [":generated_static_xcframework_with_headers"],
)

ios_application(
    name = "secure_features_app_with_imported_static_xcframework_and_mismatched_secure_features",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    secure_features = [
        "trivial_auto_var_init",
    ],
    tags = common.fixture_tags,
    deps = [
        ":static_xcframework_depending_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for testing unexpected binary resources in transitive dependencies.

objc_library(
    name = "objc_lib_with_binary_resources",
    data = [
        "//test/starlark_tests/resources:example_filegroup",
        "//test/starlark_tests/resources:objc_common_lib",
        "//test/starlark_tests/resources:resource_bundle",
    ],
)

ios_application(
    name = "app_with_binary_resources_in_transitive_deps",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_binary_resources",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for testing versioning.

apple_bundle_version(
    name = "rapid_2_or_3_component_version_no_rc_fixture",
    build_label_pattern = "(.*_)?{version}(_.*)?",
    build_version = "{version}",
    capture_groups = {
        "version": "\\d+\\.\\d+(\\.\\d+)?(\\.\\d+)?",
    },
    tags = common.fixture_tags,
)

apple_bundle_version(
    name = "default_version_with_fallback",
    build_label_pattern = "(.*_)?{version}(_.*)?",
    build_version = "{version}",
    capture_groups = {
        "version": "\\d+\\.\\d+(\\.\\d+)?(\\.\\d+)?",
    },
    fallback_build_label = "MyApp_1.2.3_some_extra",
    tags = common.fixture_tags,
)

apple_bundle_version(
    name = "rc_version_with_fallback",
    build_label_pattern = "(.*_)?{version}(_.*)?_RC0*{candidate}",
    build_version = "{version}.{candidate}",
    capture_groups = {
        "candidate": "\\d+",
        "version": "\\d+\\.\\d+",
    },
    fallback_build_label = "MyApp_3.4_RC05",
    short_version_string = "{version}",
    tags = common.fixture_tags,
)

apple_bundle_version(
    name = "legacy_version_with_fallback",
    build_label_pattern = "(.*_)?{version}(_.*)?",
    build_version = "{version}",
    capture_groups = {
        "version": "\\d+\\.\\d+(\\.\\d+)?(\\.\\d+)?",
    },
    fallback_build_label = "MyApp_3.4_RC05",
    tags = common.fixture_tags,
)

ios_application(
    name = "app_version_default",
    bundle_id = "my.bundle.id",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":default_version_with_fallback",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_version_rc",
    bundle_id = "my.bundle.id",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":rc_version_with_fallback",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_version_legacy_empty",
    bundle_id = "my.bundle.id",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":rapid_2_or_3_component_version_no_rc_fixture",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_version_legacy_with_embed",
    bundle_id = "my.bundle.id",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":legacy_version_with_fallback",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

# ---------------------------------------------------------------------------------------
# Targets for testing Swift signed binaries.

ios_application(
    name = "swift_signed_app",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:swift_span_main_lib",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for testing invalid dependencies on extensions.

objc_library(
    name = "objc_invalid_dep_on_extension",
    srcs = ["//test/starlark_tests/resources:main.m"],
    tags = common.fixture_tags,
    deps = [
        ":ext",
    ],
)

# ---------------------------------------------------------------------------------------
# Targets for testing minimum_os_version.

ios_extension(
    name = "ext_min_os_16",
    bundle_id = "my.bundle.id.extension",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.nplus1,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_min_os_lower_than_extension",
    bundle_id = "my.bundle.id",
    extensions = [":ext_min_os_16"],
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_extension(
    name = "ext_valid",
    bundle_id = "my.bundle.id.extvalid",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":default_version_with_fallback",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_w_valid_extension",
    bundle_id = "my.bundle.id",
    extensions = [":ext_valid"],
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    version = ":default_version_with_fallback",
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

# ---------------------------------------------------------------------------------------
# Targets for testing resource merging.

write_file(
    name = "app_only_res_file",
    out = "app_only_res.strings",
    content = ["\"app_only_res\" = \"1\";"],
    tags = common.fixture_tags,
)

write_file(
    name = "framework_only_res_file",
    out = "framework_only_res.strings",
    content = ["\"framework_only_res\" = \"1\";"],
    tags = common.fixture_tags,
)

write_file(
    name = "shared_res_file",
    out = "shared_res.strings",
    content = ["\"shared_res\" = \"1\";"],
    tags = common.fixture_tags,
)

write_file(
    name = "ownerless_res_file",
    out = "ownerless_res.strings",
    content = ["\"ownerless_res\" = \"1\";"],
    tags = common.fixture_tags,
)

write_file(
    name = "ownerless_chain_res_file",
    out = "ownerless_chain_res.strings",
    content = ["\"ownerless_chain_res\" = \"1\";"],
    tags = common.fixture_tags,
)

objc_library(
    name = "ownerless_res_lib",
    data = [":ownerless_res_file"],
    tags = common.fixture_tags,
)

objc_library(
    name = "ownerless_chain_leaf_lib",
    data = [":ownerless_chain_res_file"],
    tags = common.fixture_tags,
)

objc_library(
    name = "ownerless_chain_parent_lib",
    tags = common.fixture_tags,
    deps = [":ownerless_chain_leaf_lib"],
)

objc_library(
    name = "shared_res_lib",
    srcs = ["//test/starlark_tests/resources:FrameworkDependent.m"],
    data = [":shared_res_file"],
    tags = common.fixture_tags,
)

objc_library(
    name = "framework_dedup_lib",
    srcs = ["//test/starlark_tests/resources:Framework.m"],
    data = [
        ":framework_only_res_file",
    ],
    tags = common.fixture_tags,
    deps = [":shared_res_lib"],
)

ios_framework(
    name = "framework_dedup",
    bundle_id = "my.bundle.id.framework",
    families = ["iphone"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [
        ":framework_dedup_lib",
        ":ownerless_chain_parent_lib",
        ":ownerless_res_lib",
    ],
)

objc_library(
    name = "app_w_framework_dedup_lib",
    srcs = ["//test/starlark_tests/resources:main.m"],
    data = [
        ":app_only_res_file",
    ],
    tags = common.fixture_tags,
    deps = [":shared_res_lib"],
)

ios_application(
    name = "app_w_framework_dedup",
    bundle_id = "my.bundle.id",
    families = ["iphone"],
    frameworks = [":framework_dedup"],
    infoplists = ["//test/starlark_tests/resources:Info.plist"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":app_w_framework_dedup_lib",
        ":ownerless_chain_parent_lib",
        ":ownerless_res_lib",
    ],
)

apple_xcframework(
    name = "xcframework_with_public_hdrs",
    bundle_id = "com.google.example",
    bundle_name = "xcframework_with_public_hdrs",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.h",
    ],
    tags = common.fixture_tags,
    deps = [
        ":xcframework_shared_class",
    ],
)

apple_static_xcframework(
    name = "static_xcframework_with_public_hdrs",
    bundle_name = "static_xcframework_with_public_hdrs",
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.h",
    ],
    tags = common.fixture_tags,
    deps = [
        ":xcframework_shared_class",
    ],
)

apple_xcframework(
    name = "xcframework_with_generated_public_hdrs",
    bundle_id = "com.google.example",
    bundle_name = "xcframework_with_generated_public_hdrs",
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.h",
        "//test/starlark_tests/targets_under_test/apple:dummy_fmwk_objc_hdr",
    ],
    tags = common.fixture_tags,
    deps = [
        ":xcframework_shared_class",
    ],
)

apple_static_xcframework(
    name = "static_xcframework_with_generated_public_hdrs",
    bundle_name = "static_xcframework_with_generated_public_hdrs",
    ios = {
        "simulator": [
            # buildifier: disable=platform-specific-binaries
            "x86_64",
            "arm64",
        ],
        "device": [
            "arm64",
            "arm64e",
        ],
    },
    minimum_os_versions = {
        "ios": common.min_os_ios.min_deployment_target,
    },
    public_hdrs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.h",
        "//test/starlark_tests/targets_under_test/apple:dummy_fmwk_objc_hdr",
    ],
    tags = common.fixture_tags,
    deps = [
        ":xcframework_shared_class",
    ],
)

swift_library(
    name = "iOSSwiftStaticFrameworkWithoutModuleInterfaces_swift_lib",
    srcs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.swift",
        "//test/starlark_tests/resources/frameworks:SharedObjCClass.m",
    ],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedObjCClass.h"],
    generates_header = True,
    library_evolution = True,
    module_name = "iOSSwiftStaticFrameworkWithoutModuleInterfaces",
    tags = common.fixture_tags,
)

swift_library(
    name = "generated_swift_static_xcframework_without_swiftmodule_swift_lib",
    srcs = [
        "//test/starlark_tests/resources/frameworks:SharedClass.swift",
        "//test/starlark_tests/resources/frameworks:SharedObjCClass.m",
    ],
    hdrs = ["//test/starlark_tests/resources/frameworks:SharedObjCClass.h"],
    generates_header = True,
    library_evolution = True,
    module_name = "generated_swift_static_xcframework_without_swiftmodule",
    tags = common.fixture_tags,
)

ios_extension(
    name = "ext_with_enhanced_security_extension",
    bundle_id = "com.apple.example.extension-point",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensionkit_extension = True,
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension",
    ],
)

ios_application(
    name = "app_with_enhanced_security_extension",
    bundle_id = "com.apple.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensions = [":ext_with_enhanced_security_extension"],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension_point",
    ],
)

ios_extension(
    name = "second_ext_with_enhanced_security_extension",
    bundle_id = "com.apple.example.second-extension-point",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensionkit_extension = True,
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:second_hinted_enhanced_security_extension",
    ],
)

ios_application(
    name = "app_with_multiple_enhanced_security_extensions",
    bundle_id = "com.apple.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensions = [
        ":ext_with_enhanced_security_extension",
        ":second_ext_with_enhanced_security_extension",
    ],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension_point",
        "//test/starlark_tests/resources:second_hinted_enhanced_security_extension_point",
    ],
)

ios_extension(
    name = "ext_missing_extensionkit_extension_attribute",
    bundle_id = "com.apple.example.extension-point",
    entitlements = (
        "//test/starlark_tests/resources:entitlements.plist"
    ),
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = (
        "//test/testdata/provisioning:" +
        "integration_testing_ios.mobileprovision"
    ),
    tags = ["manual"],
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension",
    ],
)

objc_library(
    name = "wrapped_enhanced_security_extension",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension",
    ],
)

objc_library(
    name = "wrapped_enhanced_security_extension_point",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:hinted_enhanced_security_extension_point",
    ],
)

ios_extension(
    name = "ext_with_transitive_enhanced_security_extension",
    bundle_id = "com.apple.example.extension-point",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensionkit_extension = True,
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":wrapped_enhanced_security_extension",
    ],
)

ios_application(
    name = "app_with_transitive_enhanced_security_extension",
    bundle_id = "com.apple.example",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    extensions = [":ext_with_transitive_enhanced_security_extension"],
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.extension_point_support,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":wrapped_enhanced_security_extension_point",
    ],
)

# ---------------------------------------------------------------------------------------

apple_runfiles_data(
    name = "runfiles1",
    srcs = ["//test/starlark_tests/resources:example_filegroup"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_runfiles_data",
    data = [":runfiles1"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_runfiles_data",
    families = ["iphone"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [":objc_lib_with_runfiles_data"],
)

ios_application(
    name = "app_with_runfiles_data",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_runfiles_data",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_test_host_runfiles_data",
    families = ["iphone"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_runfiles_data",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

apple_resource_group(
    name = "resource_group_with_runfiles",
    resources = [":runfiles1"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_resource_group_with_runfiles",
    data = [":resource_group_with_runfiles"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_unit_test(
    name = "unit_test_with_resource_group_with_runfiles",
    families = ["iphone"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    deps = [":objc_lib_with_resource_group_with_runfiles"],
)

ios_application(
    name = "app_with_top_level_strings",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    strings = [
        "//test/starlark_tests/resources:nonlocalized.strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_top_level_stringsdict",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:en.lproj/files.stringsdict",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_top_level_plist",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        "//test/starlark_tests/resources:nonlocalized.plist",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

write_file(
    name = "array_root_plist_file",
    out = "array_root.plist",
    content = [
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
        "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">",
        "<plist version=\"1.0\">",
        "<array>",
        "  <string>first_item</string>",
        "  <string>second_item</string>",
        "</array>",
        "</plist>",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_array_root_plist",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":array_root.plist",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

write_file(
    name = "invalid_escape_strings_file",
    out = "invalid_escape.strings",
    content = ['"bad_key" = "\\Uključite";\n'],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_invalid_escape_strings",
    data = [
        ":invalid_escape.strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_common_lib",
    ],
)

ios_application(
    name = "app_with_invalid_escape_strings_in_lib",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        ":objc_lib_with_invalid_escape_strings",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_bundle_import_with_generated_file",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:basic_bundle_with_generated_file_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_multiple_bundles_in_bundle_import",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:multiple_bundles_import_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

ios_application(
    name = "app_with_similarly_named_bundles_in_bundle_import",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
        "//test/starlark_tests/resources:similarly_named_bundles_import_lib",
    ],
)

apple_resource_locales(
    name = "locales_en_only",
    default_locale = "en",
    locales_to_include = ["en"],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_mergeable_strings_locales_en_only",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resource_locales = ":locales_en_only",
    resources = [
        "//test/starlark_tests/resources:mergeable_strings_resources",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_group(
    name = "structured_resources_with_strings",
    structured_resources = [
        "//test/starlark_tests/resources:en.lproj/files.stringsdict",
        "//test/starlark_tests/resources:nonlocalized.strings",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "unowned_resources_with_strings",
    resources = [
        "//test/starlark_tests/resources:nonlocalized.strings",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "resource_only_objc_lib_with_strings",
    data = [
        "//test/starlark_tests/resources:nonlocalized.strings",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_structured_resources_strings",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":structured_resources_with_strings",
    ],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

objc_library(
    name = "shared_non_alwayslink_lib",
    srcs = [
        "//test/starlark_tests/resources:common.m",
        "//test/starlark_tests/resources:shared.m",
    ],
    hdrs = [
        "//test/starlark_tests/resources:common.h",
        "//test/starlark_tests/resources:shared.h",
    ],
    tags = common.fixture_tags,
    alwayslink = False,
)

write_file(
    name = "fmwk_referencing_shared_only_src",
    out = "fmwk_referencing_shared_only.m",
    content = [
        "#import \"third_party/bazel_rules/rules_apple/test/starlark_tests/resources/shared.h\"",
        "void fmwkEntryPoint() { anotherFunctionShared(); }",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "fmwk_referencing_shared_only_lib",
    srcs = [":fmwk_referencing_shared_only_src"],
    tags = common.fixture_tags,
    deps = [":shared_non_alwayslink_lib"],
)

ios_framework(
    name = "fmwk_non_alwayslink_shared",
    bundle_id = "com.google.example.framework",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = ["-application_extension"],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":fmwk_referencing_shared_only_lib"],
)

write_file(
    name = "app_referencing_both_non_alwayslink_src",
    out = "app_referencing_both_non_alwayslink.m",
    content = [
        "#import \"third_party/bazel_rules/rules_apple/test/starlark_tests/resources/common.h\"",
        "#import \"third_party/bazel_rules/rules_apple/test/starlark_tests/resources/shared.h\"",
        "int main() {",
        "  anotherFunctionShared();",
        "  ObjectiveCCommonClass *commonObj = [[ObjectiveCCommonClass alloc] init];",
        "  [commonObj doSomethingCommon];",
        "  return 0;",
        "}",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "app_referencing_both_non_alwayslink_lib",
    srcs = [":app_referencing_both_non_alwayslink_src"],
    tags = common.fixture_tags,
    deps = [":shared_non_alwayslink_lib"],
)

ios_application(
    name = "app_with_fmwk_non_alwayslink_shared",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_library_suffixes = ["shared_non_alwayslink_lib.a"],
    tags = common.fixture_tags,
    deps = [":app_referencing_both_non_alwayslink_lib"],
)

ios_application(
    name = "app_with_fmwk_non_alwayslink_shared_retained_by_label",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_libraries = ["//test/starlark_tests/targets_under_test/ios:shared_non_alwayslink_lib"],
    tags = common.fixture_tags,
    deps = [":app_referencing_both_non_alwayslink_lib"],
)

# A framework that links the same archive member as `fmwk_non_alwayslink_shared`, but only exports
# `_fmwkEntryPoint`, so symbols from `shared_non_alwayslink_lib` are not visible to its clients.
ios_framework(
    name = "fmwk_non_alwayslink_shared_hidden",
    bundle_id = "com.google.example.framework",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-application_extension",
        "-exported_symbol",
        "_fmwkEntryPoint",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    tags = common.fixture_tags,
    deps = [":fmwk_referencing_shared_only_lib"],
)

write_file(
    name = "app_referencing_shared_only_non_alwayslink_src",
    out = "app_referencing_shared_only_non_alwayslink.m",
    content = [
        "#import \"third_party/bazel_rules/rules_apple/test/starlark_tests/resources/shared.h\"",
        "int main() {",
        "  anotherFunctionShared();",
        "  return 0;",
        "}",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "app_referencing_shared_only_non_alwayslink_lib",
    srcs = [":app_referencing_shared_only_non_alwayslink_src"],
    tags = common.fixture_tags,
    deps = [":shared_non_alwayslink_lib"],
)

# `-undefined dynamic_lookup` lets this application link when `shared_non_alwayslink_lib` is
# subtracted (the default) even though the framework does not export `_anotherFunctionShared`, so
# tests can observe whether a local copy was linked.
ios_application(
    name = "app_with_fmwk_non_alwayslink_shared_hidden",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared_hidden"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-undefined",
        "dynamic_lookup",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    tags = common.fixture_tags,
    deps = [":app_referencing_shared_only_non_alwayslink_lib"],
)

ios_application(
    name = "app_with_fmwk_non_alwayslink_shared_hidden_not_matching",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared_hidden"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-undefined",
        "dynamic_lookup",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_library_suffixes = ["_objc_protos.a"],
    tags = common.fixture_tags,
    deps = [":app_referencing_shared_only_non_alwayslink_lib"],
)

ios_application(
    name = "app_retaining_without_frameworks",
    bundle_id = "com.google.example",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_library_suffixes = ["_objc_protos.a"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_extension(
    name = "ext_retaining_without_frameworks",
    bundle_id = "com.google.example.ext",
    entitlements = "//test/starlark_tests/resources:entitlements.plist",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_library_suffixes = ["_objc_protos.a"],
    tags = common.fixture_tags,
    deps = ["//test/starlark_tests/resources:objc_main_lib"],
)

ios_application(
    name = "app_retaining_apparent_repo_label",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared_hidden"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_libraries = ["@some_repo//pkg:lib"],
    tags = common.fixture_tags,
    deps = [":app_referencing_shared_only_non_alwayslink_lib"],
)

ios_application(
    name = "app_with_fmwk_non_alwayslink_shared_hidden_retained",
    bundle_id = "com.google.example",
    families = ["iphone"],
    frameworks = [":fmwk_non_alwayslink_shared_hidden"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    linkopts = [
        "-undefined",
        "dynamic_lookup",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    retained_avoid_deps_library_suffixes = ["shared_non_alwayslink_lib.a"],
    tags = common.fixture_tags,
    deps = [":app_referencing_shared_only_non_alwayslink_lib"],
)

ios_unit_test(
    name = "unit_test_retaining_with_retaining_host",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    retained_avoid_deps_library_suffixes = ["shared_non_alwayslink_lib.a"],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_fmwk_non_alwayslink_shared",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

# The test host doesn't validate, so it provides no linkmap; the retaining test bundle skips it
# (`_retention_unit_test_non_validating_host_skipped_test`).
ios_unit_test(
    name = "unit_test_retaining_with_non_validating_host",
    families = [
        "iphone",
        "ipad",
    ],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    retained_avoid_deps_library_suffixes = ["shared_non_alwayslink_lib.a"],
    runner = "//test/starlark_tests/targets_under_test/apple:dummy_test_runner",
    tags = common.fixture_tags,
    test_host = ":app_with_fmwk",
    deps = [
        "//test/starlark_tests/resources:objc_test_lib",
    ],
)

ios_application(
    name = "app_with_device_dependent_resource_bundle",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios_enhanced_security.mobileprovision",
    secure_features = ["apple.enable_enhanced_security"],
    tags = common.fixture_tags,
    deps = [
        "//test/starlark_tests/resources:ios_device_dependent_resources",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)

apple_resource_bundle(
    name = "datamodel_staging_bundle",
    bundle_name = "DatamodelStaging",
    resources = [
        "//test/testdata/resources:unversioned_datamodel",
        "//test/testdata/resources:versioned_datamodel",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "datamodel_staging_objc_lib",
    srcs = [
        "//test/starlark_tests/resources:shared.h",
        "//test/starlark_tests/resources:shared.m",
    ],
    data = [
        "//test/testdata/resources:unversioned_datamodel",
        "//test/testdata/resources:versioned_datamodel",
    ],
    tags = common.fixture_tags,
)

ios_application(
    name = "app_with_staged_datamodel_in_root_and_bundle",
    bundle_id = "com.google.example",
    families = ["iphone"],
    infoplists = [
        "//test/starlark_tests/resources:Info.plist",
    ],
    minimum_os_version = common.min_os_ios.min_deployment_target,
    provisioning_profile = "//test/testdata/provisioning:integration_testing_ios.mobileprovision",
    resources = [
        ":datamodel_staging_bundle",
    ],
    tags = common.fixture_tags,
    deps = [
        ":datamodel_staging_objc_lib",
        "//test/starlark_tests/resources:objc_main_lib",
    ],
)
