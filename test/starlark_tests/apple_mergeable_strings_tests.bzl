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

"""apple_mergeable_strings Starlark tests."""

load(
    "//test/starlark_tests/rules:analysis_failure_message_test.bzl",
    "analysis_failure_message_test",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:plisttool_action_test.bzl",
    "plisttool_action_test",
)
load(
    "//test/starlark_tests/rules:validation_action_artifact_test.bzl",
    "validation_output_contents_test",
)

visibility("private")

def apple_mergeable_strings_test_suite(name):
    """Test suite for apple_mergeable_strings.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Tests that mergeable strings are merged into a single strings file per table.
    archive_contents_test(
        name = "{}_ios_merged_strings_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/en.lproj/m1.strings",
            "$BUNDLE_ROOT/fr.lproj/m1.strings",
            "$BUNDLE_ROOT/en.lproj/m2.strings",
            "$BUNDLE_ROOT/fr.lproj/m2.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        tags = [name],
    )

    # Keys from the m1 table.
    m1_keys = [
        "formalGreetings",
        "greetings",
    ]

    # Keys from the m2 table.
    m2_keys = [
        "casualGreetings",
    ]

    # Tests that keys from the same table (m1) are merged into a single strings file.
    archive_contents_test(
        name = "{}_ios_merged_strings_m1_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/en.lproj/m1.strings",
            "$BUNDLE_ROOT/fr.lproj/m1.strings",
            "$BUNDLE_ROOT/en.lproj/m2.strings",
            "$BUNDLE_ROOT/fr.lproj/m2.strings",
        ],
        text_test_file = "$BUNDLE_ROOT/en.lproj/m1.strings",
        text_test_values = m1_keys,
        text_file_not_contains = m2_keys,
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        tags = [name],
    )

    # Tests that keys from another table (m2) are present in the final project but not merged with
    # the m1 table.
    archive_contents_test(
        name = "{}_ios_merged_strings_m2_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/en.lproj/m1.strings",
            "$BUNDLE_ROOT/fr.lproj/m1.strings",
            "$BUNDLE_ROOT/en.lproj/m2.strings",
            "$BUNDLE_ROOT/fr.lproj/m2.strings",
        ],
        text_test_file = "$BUNDLE_ROOT/en.lproj/m2.strings",
        text_test_values = m2_keys,
        text_file_not_contains = m1_keys,
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        tags = [name],
    )

    # Tests that mergeable strings and root Info.plist are encoded as valid binary plists.
    archive_contents_test(
        name = "{}_ios_merged_strings_binary_plist_test".format(name),
        build_type = "device",
        is_binary_plist = [
            "$BUNDLE_ROOT/Info.plist",
            "$BUNDLE_ROOT/en.lproj/m1.strings",
            "$BUNDLE_ROOT/fr.lproj/m1.strings",
            "$BUNDLE_ROOT/en.lproj/m2.strings",
            "$BUNDLE_ROOT/fr.lproj/m2.strings",
        ],
        plist_test_file = "$BUNDLE_ROOT/en.lproj/m1.strings",
        plist_test_values = {
            "formalGreetings": "*",
            "greetings": "*",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        tags = [name],
    )

    # Tests that mergeable strings are merged into a single table file for macOS with the slightly
    # different bundle structure.
    archive_contents_test(
        name = "{}_macos_merged_strings_test".format(name),
        build_type = "device",
        contains = [
            "$BUNDLE_ROOT/Contents/Resources/en.lproj/m1.strings",
            "$BUNDLE_ROOT/Contents/Resources/fr.lproj/m1.strings",
            "$BUNDLE_ROOT/Contents/Resources/en.lproj/m2.strings",
            "$BUNDLE_ROOT/Contents/Resources/fr.lproj/m2.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings",
        tags = [name],
    )

    # Tests that MergeStrings registers a binary plisttool action on Linux without
    # use_property_list_encoder or validate_strings (mergeable strings are validated in the
    # bundle's batched ValidateStrings action in non-opt builds instead).
    plisttool_action_test(
        name = "{}_merge_strings_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        target_mnemonic = "MergeStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "skip_substitutions": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
            "plists": ["*"],
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Tests that the VerifyingMergeableStrings action is registered.
    analysis_target_actions_test(
        name = "{}_verifying_mergeable_strings_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        target_mnemonic = "VerifyMergeStrings",
        tags = [name],
    )

    # Tests that the actions are also registered for the mismatched case (failure test).
    analysis_target_actions_test(
        name = "{}_mismatched_merge_strings_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mismatched_mergeable_strings",
        target_mnemonic = "MergeStrings",
        tags = [name],
    )

    # Tests that the merge strings validation action executed during the build of the iOS app
    # for the m1 table.
    validation_output_contents_test(
        name = "{}_ios_m1_merge_strings_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        validation_file_name = "m1.strings.validation",
        tags = [name],
    )

    # Tests that the merge strings validation action executed during the build of the iOS app
    # for the m2 table.
    validation_output_contents_test(
        name = "{}_ios_m2_merge_strings_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        validation_file_name = "m2.strings.validation",
        tags = [name],
    )

    # Tests that the merge strings validation action executed during the build of the macOS app
    # for the m1 table.
    validation_output_contents_test(
        name = "{}_macos_m1_merge_strings_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings",
        validation_file_name = "m1.strings.validation",
        tags = [name],
    )

    # Tests that the merge strings validation action executed during the build of the macOS app
    # for the m2 table.
    validation_output_contents_test(
        name = "{}_macos_m2_merge_strings_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings",
        validation_file_name = "m2.strings.validation",
        tags = [name],
    )

    # Tests that root and bundle-scoped mergeable strings tables with the same table name validate
    # independently per `(owning_dir, table_name)` on iOS and macOS.
    validation_output_contents_test(
        name = "{}_ios_disjoint_bundles_root_m1_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings_in_disjoint_bundles",
        validation_file_name = "merged_strings/m1.strings.validation",
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_ios_disjoint_bundles_bundle_m1_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings_in_disjoint_bundles",
        validation_file_name = "merged_strings/MergeableBundle.bundle/m1.strings.validation",
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_macos_disjoint_bundles_root_m1_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings_in_disjoint_bundles",
        validation_file_name = "merged_strings/m1.strings.validation",
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_macos_disjoint_bundles_bundle_m1_validation_test".format(name),
        expected_contents = [
            "Done",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings_in_disjoint_bundles",
        validation_file_name = "merged_strings/MergeableBundle.bundle/m1.strings.validation",
        tags = [name],
    )

    # Tests that every mergeable strings table must define the default locale, even when another
    # table in the same owning directory defines it.
    analysis_failure_message_test(
        name = "{}_ios_missing_default_locale_table_fail_test".format(name),
        expected_error = "No default locale 'en.lproj' found for mergeable strings table 'm2.strings'",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings_missing_default_locale",
        tags = [name],
    )

    analysis_failure_message_test(
        name = "{}_macos_missing_default_locale_table_fail_test".format(name),
        expected_error = "No default locale 'en.lproj' found for mergeable strings table 'm2.strings'",
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app_with_mergeable_strings_missing_default_locale",
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
