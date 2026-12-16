# Copyright 2023 The Bazel Authors. All rights reserved.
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

"""Starlark test rule to validate the zip file referenced from an output group."""

load(
    "@bazel_skylib//lib:shell.bzl",
    "shell",
)
load("@build_bazel_apple_support//lib:apple_support.bzl", "apple_support")
load(
    "@build_bazel_apple_support//xcode:providers.bzl",
    "XcodeVersionInfo",
)
load(
    "@build_bazel_rules_apple//test/starlark_tests/rules:apple_verification_test.bzl",
    "apple_verification_transition",
)
load(
    "@build_bazel_rules_apple//test/starlark_tests/rules:output_group_test_support.bzl",
    "output_group_test_support",
)

visibility("//test/starlark_tests/...")

def _output_group_zip_contents_test_impl(ctx):
    """Implementation of the output_group_zip_contents_test rule."""
    output_group_file = output_group_test_support.output_group_file_from_target(
        output_group_name = ctx.attr.output_group_name,
        output_group_file_shortpath = ctx.attr.output_group_file_shortpath,
        providing_target = ctx.attr.target_under_test[0],
    )
    output_group_file_path = output_group_file.short_path

    test_lines = [
        "#!/bin/bash",
        "set -euo pipefail",
        "IFS=$'\n' ACTUAL_VALUES=($(unzip -Z1 {0} 2>/dev/null))".format(
            output_group_file_path,
        ),
    ]

    for value in ctx.attr.contains:
        test_lines.extend([
            "VALUE_FOUND=false",
            "for ACTUAL_VALUE in \"${ACTUAL_VALUES[@]}\"",
            "do",
            "  if [[ \"$ACTUAL_VALUE\" == \"{}\" ]]; then".format(value),
            "    VALUE_FOUND=true",
            "    break",
            "  fi",
            "done",
            "if [[ \"$VALUE_FOUND\" = false ]]; then",
            "  echo \"Expected file at \"{}\" was not found.\"".format(value),
            "  echo \"Actual files in the zip file were:\"",
            "  echo ${ACTUAL_VALUES[@]}",
            "  exit 1",
            "fi",
        ])

    for value in ctx.attr.not_contains:
        test_lines.extend([
            "VALUE_FOUND=false",
            "for ACTUAL_VALUE in \"${ACTUAL_VALUES[@]}\"",
            "do",
            "  if [[ \"$ACTUAL_VALUE\" == \"{}\" ]]; then".format(value),
            "    VALUE_FOUND=true",
            "    break",
            "  fi",
            "done",
            "if [[ \"$VALUE_FOUND\" = true ]]; then",
            "  echo \"Unexpected file at \"{}\" was found.\"".format(value),
            "  echo \"Actual files in the zip file were:\"",
            "  echo ${ACTUAL_VALUES[@]}",
            "  exit 1",
            "fi",
        ])

    for member_path, expected_substrings in ctx.attr.file_contents_contain.items():
        quoted_zip = shell.quote(output_group_file_path)
        quoted_member = shell.quote(member_path)
        escaped_member = (
            member_path
                .replace("\\", "\\\\")
                .replace("[", "\\[")
                .replace("*", "\\*")
                .replace("?", "\\?")
        )
        quoted_unzip_member = shell.quote(escaped_member)
        test_lines.append(
            "MEMBER_CONTENTS=$(unzip -p {zip} {member})".format(
                zip = quoted_zip,
                member = quoted_unzip_member,
            ),
        )
        for substring in expected_substrings:
            quoted_substring = shell.quote(substring)
            test_lines.extend([
                "if ! printf '%s\\n' \"$MEMBER_CONTENTS\" | grep -F -q -- {needle}; then".format(
                    needle = quoted_substring,
                ),
                "  printf 'Expected substring %s was not found in %s of %s.\\n' {needle} {member} {zip}".format(
                    needle = quoted_substring,
                    member = quoted_member,
                    zip = quoted_zip,
                ),
                "  echo \"Actual contents:\"",
                "  printf '%s\\n' \"$MEMBER_CONTENTS\"",
                "  exit 1",
                "fi",
            ])

    test_script = ctx.actions.declare_file("{}_output_group_zip_test_script".format(ctx.label.name))
    ctx.actions.write(test_script, "\n".join(test_lines), is_executable = True)

    xcode_config = ctx.attr._xcode_config[XcodeVersionInfo]

    return [
        testing.ExecutionInfo(xcode_config.execution_info()),
        testing.TestEnvironment(apple_support.apple_host_system_env(xcode_config)),
        DefaultInfo(
            executable = test_script,
            runfiles = ctx.runfiles(
                files = [output_group_file],
            ),
        ),
    ]

# Need a cfg for a transition on target_under_test, so can't use analysistest.make.
output_group_zip_contents_test = rule(
    _output_group_zip_contents_test_impl,
    attrs = apple_support.action_required_attrs() | {
        "build_settings": attr.string_dict(
            doc = """
A dictionary of build settings to apply to the target under test via the verification transition.
""",
        ),
        "build_type": attr.string(
            default = "simulator",
            doc = """
Type of build for the target under test. Possible values are `simulator` or `device`.
Defaults to `simulator`.
""",
            values = ["simulator", "device"],
        ),
        "compilation_mode": attr.string(
            default = "fastbuild",
            doc = """
Possible values are `fastbuild`, `dbg` or `opt`. Defaults to `fastbuild`.
https://docs.bazel.build/versions/master/user-manual.html#flag--compilation_mode
""",
            values = ["fastbuild", "opt", "dbg"],
        ),
        "target_under_test": attr.label(
            cfg = apple_verification_transition,
            doc = "Target containing a file from an output group to verify.",
            mandatory = True,
        ),
        "contains": attr.string_list(
            doc = "A list of paths expected to be found in the referenced archive.",
            mandatory = False,
        ),
        "file_contents_contain": attr.string_list_dict(
            default = {},
            doc = """
A dictionary mapping archive member paths to lists of literal substrings expected to appear in that
member's contents.
""",
        ),
        "not_contains": attr.string_list(
            doc = "A list of paths not expected to be found in the referenced archive.",
            mandatory = False,
        ),
        "output_group_name": attr.string(
            doc = "The name of the output group that has the archive file to verify.",
            mandatory = True,
        ),
        "output_group_file_shortpath": attr.string(
            doc = "A short path to the output group file that represents the archive to validate.",
            mandatory = True,
        ),
        "target_features": attr.string_list(
            default = [],
            doc = "A list of features to apply to the target under test via the verification transition.",
        ),
    },
    test = True,
)
