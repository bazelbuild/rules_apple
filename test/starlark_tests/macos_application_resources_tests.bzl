# Copyright 2020 The Bazel Authors. All rights reserved.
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

"""macos_application resources Starlark tests."""

load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
    "analysis_failure_message_with_warnings_as_errors_test",
    "make_analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)

visibility("private")

_locales_it_and_sw_warnings_as_errors_failure_test = make_analysis_failure_message_test(
    config_settings = {
        build_settings_labels.locales_to_include: "it,sw",
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
)

_locales_all_and_sw_warnings_as_errors_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.locales_to_include: "en,fr,it,sw",
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

_warnings_as_errors_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:macos_cpus": "arm64",
    },
)

def macos_application_resources_test_suite(name):
    """Test suite for macos_application resources.

    Args:
      name: the base name to be used in things created by this macro
    """
    archive_contents_test(
        name = "{}_icon_composer_app_icons_plist_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_icon_bundle",
        contains = [
            "$RESOURCE_ROOT/Assets.car",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIconName": "app_icon",
        },
        tags = [
            name,
        ],
    )

    archive_contents_test(
        name = "{}_icon_bundles_for_minimum_os_version_below_26_test".format(name),
        build_type = "device",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_icon_bundle_only_for_low_minimum_os_version",
        contains = [
            "$RESOURCE_ROOT/Assets.car",
            "$RESOURCE_ROOT/app_icon.icns",
        ],
        plist_test_file = "$CONTENT_ROOT/Info.plist",
        plist_test_values = {
            "CFBundleIconFile": "app_icon",
            "CFBundleIconName": "app_icon",
        },
        tags = [
            name,
        ],
    )

    # Test a failure when using new icon composer bundles for Xcode 26 with a set of asset catalog
    # icons.
    analysis_failure_message_test(
        name = "{}_icon_composer_and_asset_catalog_failure_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_icon_bundle_and_xcassets_app_icons",
        expected_error = """
Found .appiconset files among the assigned app_icons, which are ignored when Icon Composer .icon \
bundles are present.""",
        tags = [
            name,
        ],
    )

    # Tests that various nonlocalized resource types are bundled correctly with
    # the application (at the top-level, rather than inside an .lproj directory).
    archive_contents_test(
        name = "{}_non_localized_processed_resources_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        contains = [
            "$RESOURCE_ROOT/mapping_model.cdm",
            "$RESOURCE_ROOT/sample.png",
            "$RESOURCE_ROOT/unversioned_datamodel.mom",
            "$RESOURCE_ROOT/versioned_datamodel.momd/v1.mom",
            "$RESOURCE_ROOT/versioned_datamodel.momd/v2.mom",
            "$RESOURCE_ROOT/versioned_datamodel.momd/VersionInfo.plist",
        ],
        is_binary_plist = [
            "$RESOURCE_ROOT/nonlocalized.plist",
            "$RESOURCE_ROOT/nonlocalized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that empty strings files can be processed.
    archive_contents_test(
        name = "{}_empty_strings_files_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$RESOURCE_ROOT/empty.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that various localized resource types are bundled correctly with the
    # application (preserving their parent .lproj directory).
    archive_contents_test(
        name = "{}_localized_processed_resources_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
            "$RESOURCE_ROOT/it.lproj/localized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that apple_bundle_import files are bundled correctly with the
    # application.
    archive_contents_test(
        name = "{}_apple_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$RESOURCE_ROOT/basic.bundle/should_be_binary.strings",
            "$RESOURCE_ROOT/basic.bundle/should_be_binary.plist",
        ],
        contains = [
            "$RESOURCE_ROOT/basic.bundle/basic_bundle.txt",
            "$RESOURCE_ROOT/basic.bundle/nested/should_be_nested.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that apple_bundle_import files are bundled correctly with the
    # application if the files have an owner-relative path that begins with
    # something other than the bundle name (for example, "foo/Bar.bundle/..."
    # instead of "Bar.bundle/..."). The path inside the bundle should start from the
    # .bundle segment, not earlier.
    archive_contents_test(
        name = "{}_nested_apple_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$RESOURCE_ROOT/nested.bundle/should_be_binary.strings",
        ],
        contains = [
            "$RESOURCE_ROOT/nested.bundle/nested/should_be_nested.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/nested_bundle/nested.bundle/should_be_binary.strings",
            "$RESOURCE_ROOT/nested_bundle/nested.bundle/nested/should_be_nested.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that apple_resource_bundle resources are compiled and bundled correctly
    # with the application. This test uses a bundle library with many types of
    # resources, both localized and nonlocalized, and also a nested bundle.
    archive_contents_test(
        name = "{}_apple_resource_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        plist_test_file = "$RESOURCE_ROOT/bundle_library_apple.bundle/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "org.bazel.bundle-library-apple",
            "CFBundleName": "bundle_library_apple.bundle",
            "CFBundlePackageType": "BNDL",
            "TargetName": "bundle_library_apple",
        },
        contains = [
            "$RESOURCE_ROOT/bundle_library_apple.bundle/basic.bundle/basic_bundle.txt",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/it.lproj/localized.strings",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/it.lproj/localized.txt",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/mapping_model.cdm",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/nonlocalized_resource.txt",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/unversioned_datamodel.mom",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/v1.mom",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/v2.mom",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/versioned_datamodel.momd/VersionInfo.plist",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/structured/nested.txt",
        ],
        is_binary_plist = [
            "$RESOURCE_ROOT/bundle_library_apple.bundle/structured/generated.strings",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/structured/should_be_binary.plist",
            "$RESOURCE_ROOT/bundle_library_apple.bundle/structured/should_be_binary.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests that resources generated by a genrule, which produces a separate copy
    # for each split configuration, are properly deduped before being processed.
    archive_contents_test(
        name = "{}_deduplicate_generated_resources_test".format(name),
        build_type = "device",
        plist_test_file = "$RESOURCE_ROOT/bundle_library_apple.bundle/generated.strings",
        plist_test_values = {
            "generated_string": "I like turtles!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests strings and plists aren't compiled in fastbuild.
    archive_contents_test(
        name = "{}_fastbuild_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "fastbuild",
        is_not_binary_plist = [
            "$RESOURCE_ROOT/nonlocalized.strings",
            "$RESOURCE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests strings and plists aren't compiled in dbg.
    archive_contents_test(
        name = "{}_dbg_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "dbg",
        is_not_binary_plist = [
            "$RESOURCE_ROOT/nonlocalized.strings",
            "$RESOURCE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    # Tests strings and plists are compiled in opt.
    archive_contents_test(
        name = "{}_opt_compilation_mode_on_strings_and_plist_files_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$RESOURCE_ROOT/nonlocalized.strings",
            "$RESOURCE_ROOT/nonlocalized.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compilation_mode_on_apple_resource_locales_filter_test".format(name),
        build_type = "device",
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_it",
        tags = [name],
    )

    # This tests that 2 files which have the same target path into nested bundles
    # do not get deduplicated from the top-level bundle, as long as they are
    # different files.
    archive_contents_test(
        name = "{}_different_resource_with_same_target_path_is_not_deduped_main_app_test".format(name),
        build_type = "device",
        plist_test_file = "$RESOURCE_ROOT/nonlocalized.plist",
        plist_test_values = {
            "SomeKey": "Somevalue",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_and_resources",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_different_resource_with_same_target_path_is_not_deduped_framework_test".format(name),
        build_type = "device",
        plist_test_file = "$BUNDLE_ROOT/Contents/Frameworks/fmwk.framework/Versions/A/Resources/nonlocalized.plist",
        plist_test_values = {
            "SomeKey": "Special framework version!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_and_resources",
        tags = [name],
    )

    # Tests that resources generated by a genrule, packaged inside an embedded macos_framework
    # which produces a separate copy for each split configuration, are properly deduped.
    archive_contents_test(
        name = "{}_framework_deduplicate_generated_resources_test".format(name),
        build_type = "device",
        plist_test_file = "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_generated_resources.framework/Versions/A/Resources/generated.strings",
        plist_test_values = {
            "generated_string": "I like turtles!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_with_generated_resources",
        tags = [name],
    )

    # Tests that apple_resource_bundle resources packaged inside an embedded macos_framework
    # are compiled and bundled correctly inside the dynamic framework bundle.
    archive_contents_test(
        name = "{}_framework_apple_resource_bundle_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        plist_test_file = "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/Info.plist",
        plist_test_values = {
            "CFBundleIdentifier": "org.bazel.bundle-library-apple",
            "CFBundleName": "bundle_library_apple.bundle",
            "CFBundlePackageType": "BNDL",
            "TargetName": "bundle_library_apple",
        },
        contains = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/basic.bundle/basic_bundle.txt",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/it.lproj/localized.strings",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/it.lproj/localized.txt",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/mapping_model.cdm",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/nonlocalized_resource.txt",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/unversioned_datamodel.mom",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/versioned_datamodel.momd/v1.mom",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/versioned_datamodel.momd/v2.mom",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/versioned_datamodel.momd/VersionInfo.plist",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/structured/nested.txt",
        ],
        is_binary_plist = [
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/structured/generated.strings",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/structured/should_be_binary.plist",
            "$BUNDLE_ROOT/Contents/Frameworks/fmwk_with_apple_resource_bundle.framework/Versions/A/Resources/bundle_library_apple.bundle/structured/should_be_binary.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_fmwk_with_apple_resource_bundle",
        tags = [name],
    )

    # Verify locale filtering warnings when resources are dropped vs not dropped, both via the
    # locales_to_include build setting (proxy for --define=apple.locales_to_include) and via
    # apple_resource_locales.
    _locales_it_and_sw_warnings_as_errors_failure_test(
        name = "{}_locales_to_include_unmatched_locale_warns_when_dropped_test".format(name),
        expected_error = "did not have resources that matched",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_unfiltered",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_locales_to_include_unmatched_locale_does_not_fail_build_test".format(name),
        build_type = "device",
        build_settings = {
            build_settings_labels.locales_to_include: "it,sw",
        },
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/greetings.strings",
            "$RESOURCE_ROOT/fr.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_unfiltered",
        tags = [name],
    )
    _locales_all_and_sw_warnings_as_errors_actions_test(
        name = "{}_locales_to_include_unmatched_locale_no_warning_when_none_dropped_test".format(name),
        target_mnemonic = "CompileRootInfoPlist",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_unfiltered",
        tags = [name],
    )
    analysis_failure_message_with_warnings_as_errors_test(
        name = "{}_apple_resource_locales_unmatched_locale_warns_when_dropped_test".format(name),
        expected_error = "did not have resources that matched",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_it_and_sw",
        tags = [name],
    )
    archive_contents_test(
        name = "{}_apple_resource_locales_unmatched_locale_does_not_fail_build_test".format(name),
        build_type = "device",
        contains = [
            "$RESOURCE_ROOT/it.lproj/localized.strings",
        ],
        not_contains = [
            "$RESOURCE_ROOT/en.lproj/greetings.strings",
            "$RESOURCE_ROOT/fr.lproj/localized.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_it_and_sw",
        tags = [name],
    )
    _warnings_as_errors_actions_test(
        name = "{}_apple_resource_locales_unmatched_locale_no_warning_when_none_dropped_test".format(name),
        target_mnemonic = "CompileRootInfoPlist",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:macos_locale_all_and_sw",
        tags = [name],
    )

    # Tests that distinct output filenames built from the same source plist in one bundle directory
    # (merged Info.plist vs. verbatim plist resource) are both preserved during deduplication.
    archive_contents_test(
        name = "{}_same_origin_distinct_basename_bundle_files_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Contents/Resources/SameOrigin.bundle/Info.plist",
            "$BUNDLE_ROOT/Contents/Resources/SameOrigin.bundle/Another.plist",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_same_origin_distinct_basename_bundle_files",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
