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

"""Starlark tests for plist, `.strings`, and `.stringsdict` processing via `plisttool`."""

load(
    "@bazel_skylib//lib:unittest.bzl",
    "analysistest",
    "asserts",
    "unittest",
)
load(
    "//apple:providers.bzl",
    "AppleResourceInfo",
)
load(
    "//apple/build_settings:build_settings.bzl",
    "build_settings_labels",
)
load(
    "//apple/internal:resource_actions.bzl",
    "resource_actions",
)
load(
    "//apple/internal/aspects:resource_aspect.bzl",
    "apple_resource_aspect",
)
load(
    "//test/starlark_tests/rules:analysis_target_actions_test.bzl",
    "make_analysis_target_actions_test",
)
load(
    "//test/starlark_tests/rules:common_verification_tests.bzl",
    "archive_contents_test",
)
load(
    "//test/starlark_tests/rules:plisttool_action_test.bzl",
    "make_plisttool_action_test",
)
load(
    "//test/starlark_tests/rules:validation_action_artifact_test.bzl",
    "validation_output_contents_test",
)

visibility("private")

def _bundle_inputs_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    bundle_actions = [
        a
        for a in target_under_test.actions
        if a.mnemonic in ("BundleApp", "BundleTreeApp")
    ]
    if not bundle_actions:
        analysistest.fail(env, "No BundleApp or BundleTreeApp action found on target.")
        return analysistest.end(env)

    input_short_paths = [f.short_path for f in bundle_actions[0].inputs.to_list()]
    for expected_suffix in ctx.attr.expected_input_suffixes:
        if not any([p.endswith(expected_suffix) for p in input_short_paths]):
            analysistest.fail(
                env,
                "Expected BundleApp input ending with '{}', but inputs were: {}".format(
                    expected_suffix,
                    input_short_paths,
                ),
            )

    for unexpected_suffix in ctx.attr.unexpected_input_suffixes:
        if any([p.endswith(unexpected_suffix) for p in input_short_paths]):
            analysistest.fail(
                env,
                "Expected BundleApp inputs not to contain suffix '{}', but inputs were: {}".format(
                    unexpected_suffix,
                    input_short_paths,
                ),
            )

    return analysistest.end(env)

def _make_bundle_inputs_test(config_settings = {}):
    return analysistest.make(
        _bundle_inputs_test_impl,
        attrs = {
            "expected_input_suffixes": attr.string_list(),
            "unexpected_input_suffixes": attr.string_list(),
        },
        config_settings = config_settings,
    )

def _control_keys_sorted_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    actions = [a for a in target_under_test.actions if a.mnemonic == ctx.attr.target_mnemonic]
    if not actions:
        analysistest.fail(env, "No action found with mnemonic {}".format(ctx.attr.target_mnemonic))
        return analysistest.end(env)

    json_str = actions[0].argv[-1]
    if json_str.startswith("'") and json_str.endswith("'"):
        json_str = json_str[1:-1].replace("'\\''", "'")

    actual_keys = list(json.decode(json_str).keys())
    if actual_keys != sorted(actual_keys):
        analysistest.fail(
            env,
            "Expected plisttool control JSON keys to be sorted, but got: {}".format(actual_keys),
        )
    return analysistest.end(env)

def _no_actions_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)
    for action in target_under_test.actions:
        if action.mnemonic in ctx.attr.unexpected_mnemonics:
            analysistest.fail(
                env,
                "Unexpected {} action found on target, with outputs: {}".format(
                    action.mnemonic,
                    [f.short_path for f in action.outputs.to_list()],
                ),
            )
    return analysistest.end(env)

def _make_no_actions_test(config_settings = {}, extra_target_under_test_aspects = []):
    return analysistest.make(
        _no_actions_test_impl,
        attrs = {
            "unexpected_mnemonics": attr.string_list(mandatory = True),
        },
        config_settings = config_settings,
        extra_target_under_test_aspects = extra_target_under_test_aspects,
    )

def _apple_resource_aspect_provider_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)

    for action in target_under_test.actions:
        if action.mnemonic in ("CompilePlist", "CompileStrings", "CopyFile", "Symlink", "ValidateStrings"):
            analysistest.fail(
                env,
                "Unexpected {} action on aspect target in non-opt mode.".format(action.mnemonic),
            )

    if AppleResourceInfo not in target_under_test:
        analysistest.fail(env, "Expected AppleResourceInfo provider on target.")
        return analysistest.end(env)

    resource_info = target_under_test[AppleResourceInfo]
    for unexpected_bucket in ctx.attr.unexpected_buckets:
        if hasattr(resource_info, unexpected_bucket):
            analysistest.fail(
                env,
                "Expected AppleResourceInfo not to populate bucket '{}', got: {}".format(
                    unexpected_bucket,
                    getattr(resource_info, unexpected_bucket),
                ),
            )

    if not hasattr(resource_info, "processed"):
        analysistest.fail(env, "Expected AppleResourceInfo.processed to be populated.")
        return analysistest.end(env)

    processed_origins_map = {}
    if getattr(resource_info, "processed_origins", None):
        for processed_path, origin_paths in resource_info.processed_origins.to_list():
            processed_origins_map[processed_path] = origin_paths

    processed_entries = []
    for parent_dir, _, files in resource_info.processed:
        if type(parent_dir) != "string":
            analysistest.fail(
                env,
                "Expected string parent_dir in AppleResourceInfo.processed, got {} for files: {}".format(
                    repr(parent_dir),
                    [f.short_path for f in files.to_list()],
                ),
            )
            continue
        for f in files.to_list():
            processed_entries.append((parent_dir, f))

    for expected_suffix, expected_parent_dir in ctx.attr.expected_processed_entries.items():
        matched = [
            (parent_dir, f)
            for parent_dir, f in processed_entries
            if f.short_path.endswith(expected_suffix)
        ]
        if not matched:
            analysistest.fail(
                env,
                "Expected file ending with '{}' in AppleResourceInfo.processed, got: {}".format(
                    expected_suffix,
                    [(p, f.short_path) for p, f in processed_entries],
                ),
            )
            continue
        for parent_dir, f in matched:
            if parent_dir != expected_parent_dir:
                analysistest.fail(
                    env,
                    "Expected parent_dir {} for '{}' in AppleResourceInfo.processed, got: {}".format(
                        repr(expected_parent_dir),
                        expected_suffix,
                        repr(parent_dir),
                    ),
                )
            if not f.is_source:
                analysistest.fail(
                    env,
                    "Expected zero-copy source File for '{}' in AppleResourceInfo.processed, got generated artifact: {}".format(
                        expected_suffix,
                        f.path,
                    ),
                )
            if processed_origins_map.get(f.short_path) != [f.short_path]:
                analysistest.fail(
                    env,
                    "Expected processed_origins[{}] == {}, got: {}".format(
                        repr(f.short_path),
                        repr([f.short_path]),
                        repr(processed_origins_map.get(f.short_path)),
                    ),
                )

    return analysistest.end(env)

def _make_apple_resource_aspect_provider_test(config_settings = {}):
    return analysistest.make(
        _apple_resource_aspect_provider_test_impl,
        attrs = {
            "expected_processed_entries": attr.string_dict(mandatory = True),
            "unexpected_buckets": attr.string_list(),
        },
        config_settings = config_settings,
        extra_target_under_test_aspects = [apple_resource_aspect],
    )

def _validate_strings_batch_test_impl(ctx):
    env = analysistest.begin(ctx)
    target_under_test = analysistest.target_under_test(env)

    validate_actions = [a for a in target_under_test.actions if a.mnemonic == "ValidateStrings"]
    if len(validate_actions) != ctx.attr.expected_action_count:
        analysistest.fail(
            env,
            "Expected {} ValidateStrings action(s), but found {}: {}".format(
                ctx.attr.expected_action_count,
                len(validate_actions),
                [[f.short_path for f in a.outputs.to_list()] for a in validate_actions],
            ),
        )
        return analysistest.end(env)

    # ParameterFileWriteAction (from actions.write(file, args)) and FileWriteAction both use the
    # "FileWrite" mnemonic in Bazel. Verify no ValidateStrings action consumes a FileWrite output
    # created by the target under test or any `.params` artifact, proving --validate-files uses a
    # lazy SpawnAction param file rather than an extra FileWrite action.
    target_file_write_outputs = {}
    if ctx.attr.assert_no_param_file_write_actions:
        target_file_write_outputs = {
            f: True
            for a in target_under_test.actions
            if a.mnemonic == "FileWrite"
            for f in a.outputs.to_list()
        }

    validation_group = (
        getattr(target_under_test[OutputGroupInfo], "_validation", None) if OutputGroupInfo in target_under_test else None
    )
    validation_short_paths = (
        [f.short_path for f in validation_group.to_list()] if validation_group else []
    )

    for expected_val_suffix in ctx.attr.expected_validation_output_suffixes:
        if not any([p.endswith(expected_val_suffix) for p in validation_short_paths]):
            analysistest.fail(
                env,
                "Expected _validation to contain suffix '{}', but got: {}".format(
                    expected_val_suffix,
                    validation_short_paths,
                ),
            )

    for unexpected_val_suffix in ctx.attr.unexpected_validation_output_suffixes:
        if any([p.endswith(unexpected_val_suffix) for p in validation_short_paths]):
            analysistest.fail(
                env,
                "Expected _validation not to contain suffix '{}', but got: {}".format(
                    unexpected_val_suffix,
                    validation_short_paths,
                ),
            )

    action_mnemonics = {a.mnemonic: True for a in target_under_test.actions}
    for expected_mnemonic in ctx.attr.expected_other_mnemonics:
        if expected_mnemonic not in action_mnemonics:
            analysistest.fail(
                env,
                "Expected target under test to register a '{}' action, but mnemonics were: {}".format(
                    expected_mnemonic,
                    sorted(action_mnemonics.keys()),
                ),
            )

    bundle_actions = [
        a
        for a in target_under_test.actions
        if a.mnemonic in ("BundleApp", "BundleTreeApp", "CreateXCFrameworkBundle")
    ]
    bundle_input_set = {
        f: True
        for bundle_action in bundle_actions
        for f in bundle_action.inputs.to_list()
    }

    all_validate_output_short_paths = []
    for action in validate_actions:
        if not action.argv or not action.argv[0].endswith(("plisttool", "plisttool_osx")):
            analysistest.fail(
                env,
                "Expected ValidateStrings executable to be plisttool, got argv: {}".format(
                    action.argv,
                ),
            )
            continue

        action_inputs = action.inputs.to_list()
        action_input_short_paths_by_exec_path = {f.path: f.short_path for f in action_inputs}

        # Bazel expands Args.use_param_file(...) entries into action.argv[1:-1] during analysis
        # tests; verify every expanded entry has the 3-column `exec_path\tshort_path\towner` format,
        # matches a declared action input, and has no duplicate short_paths within a single action.
        file_entries = action.argv[1:-1]
        if not file_entries:
            analysistest.fail(
                env,
                "Expected at least one file entry in ValidateStrings argv: {}".format(
                    action.argv,
                ),
            )
        seen_entry_short_paths = {}
        for entry in file_entries:
            parts = entry.split("\t")
            if len(parts) != 3 or not parts[0] or not parts[1]:
                analysistest.fail(
                    env,
                    "Expected 'exec_path\\tshort_path\\towner' entry in ValidateStrings argv, got: {}".format(
                        entry,
                    ),
                )
            elif parts[1] in seen_entry_short_paths:
                analysistest.fail(
                    env,
                    "Expected unique short_path entries in ValidateStrings argv, but saw duplicate '{}' in: {}".format(
                        parts[1],
                        file_entries,
                    ),
                )
            elif action_input_short_paths_by_exec_path.get(parts[0]) != parts[1]:
                analysistest.fail(
                    env,
                    "ValidateStrings argv entry '{}' did not match action inputs: {}".format(
                        entry,
                        action_input_short_paths_by_exec_path,
                    ),
                )
            else:
                seen_entry_short_paths[parts[1]] = True

        json_str = action.argv[-1]
        if json_str.startswith("'") and json_str.endswith("'"):
            json_str = json_str[1:-1].replace("'\\''", "'")
        control = json.decode(json_str)
        if control.get("validate_strings") != True:
            analysistest.fail(
                env,
                "Expected validate_strings=True in control JSON: {}".format(control),
            )
        for unexpected_key in (
            "binary",
            "copy_input_on_success",
            "individual_plist",
            "use_property_list_encoder",
        ):
            if unexpected_key in control:
                analysistest.fail(
                    env,
                    "Unexpected key '{}' in batched ValidateStrings control JSON: {}".format(
                        unexpected_key,
                        control,
                    ),
                )

        for req_key, req_val in ctx.attr.expected_execution_requirements.items():
            if action.execution_info.get(req_key) != req_val:
                analysistest.fail(
                    env,
                    "Expected execution requirement {}: {} not in {}".format(
                        req_key,
                        req_val,
                        action.execution_info,
                    ),
                )
        for req_key in ctx.attr.not_expected_execution_requirements:
            if req_key in action.execution_info:
                analysistest.fail(
                    env,
                    "Unexpected execution requirement '{}' in {}".format(
                        req_key,
                        action.execution_info,
                    ),
                )

        if ctx.attr.assert_no_param_file_write_actions:
            for input_file in action_inputs:
                if input_file in target_file_write_outputs or input_file.short_path.endswith(".params"):
                    analysistest.fail(
                        env,
                        "ValidateStrings must not consume a FileWrite/param-file artifact, got: {}".format(
                            input_file.short_path,
                        ),
                    )
        action_input_short_paths = [f.short_path for f in action_inputs]
        for expected_suffix in ctx.attr.expected_input_suffixes:
            if not any([p.endswith(expected_suffix) for p in action_input_short_paths]):
                analysistest.fail(
                    env,
                    "Expected ValidateStrings input ending with '{}', but inputs were: {}".format(
                        expected_suffix,
                        action_input_short_paths,
                    ),
                )

        for unexpected_suffix in ctx.attr.unexpected_input_suffixes:
            if any([p.endswith(unexpected_suffix) for p in action_input_short_paths]):
                analysistest.fail(
                    env,
                    "Expected ValidateStrings inputs not to contain '{}', but got: {}".format(
                        unexpected_suffix,
                        action_input_short_paths,
                    ),
                )

        for out_file in action.outputs.to_list():
            all_validate_output_short_paths.append(out_file.short_path)
            if out_file.short_path not in validation_short_paths:
                analysistest.fail(
                    env,
                    "Expected ValidateStrings output '{}' in _validation, got: {}".format(
                        out_file.short_path,
                        validation_short_paths,
                    ),
                )
            if out_file in bundle_input_set:
                analysistest.fail(
                    env,
                    "ValidateStrings stamp '{}' must not be a BundleApp input.".format(
                        out_file.short_path,
                    ),
                )

    if not validate_actions and ctx.attr.expected_input_suffixes:
        analysistest.fail(
            env,
            "Expected ValidateStrings inputs {} but found 0 ValidateStrings actions.".format(
                ctx.attr.expected_input_suffixes,
            ),
        )

    if len(set(all_validate_output_short_paths)) != len(all_validate_output_short_paths):
        analysistest.fail(
            env,
            "Expected distinct ValidateStrings stamp outputs across actions, got: {}".format(
                all_validate_output_short_paths,
            ),
        )

    for expected_out_suffix in ctx.attr.expected_output_suffixes:
        if not any([p.endswith(expected_out_suffix) for p in all_validate_output_short_paths]):
            analysistest.fail(
                env,
                "Expected ValidateStrings output ending with '{}', got: {}".format(
                    expected_out_suffix,
                    all_validate_output_short_paths,
                ),
            )

    return analysistest.end(env)

def _make_validate_strings_batch_test(config_settings = {}):
    return analysistest.make(
        _validate_strings_batch_test_impl,
        attrs = {
            "assert_no_param_file_write_actions": attr.bool(default = True),
            "expected_action_count": attr.int(default = 1),
            "expected_execution_requirements": attr.string_dict(),
            "expected_input_suffixes": attr.string_list(),
            "expected_other_mnemonics": attr.string_list(),
            "expected_output_suffixes": attr.string_list(),
            "expected_validation_output_suffixes": attr.string_list(),
            "not_expected_execution_requirements": attr.string_list(),
            "unexpected_input_suffixes": attr.string_list(),
            "unexpected_validation_output_suffixes": attr.string_list(),
        },
        config_settings = config_settings,
    )

def _warn_skipped_strings_validation_unit_test_impl(ctx):
    env = unittest.begin(ctx)

    expected_allowlist = "the strings validation allowlist"
    expected_doc_url = "the strings validation documentation"

    warnings = []
    toolchain = struct(warning_handler = warnings.append)
    label = Label("//pkg:my_app")

    # 0 entries emits no warning.
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = [],
        rule_label = label,
        skipped_file_count = 0,
    )
    asserts.equals(env, [], warnings)

    # 1 entry uses singular "1 file" and singular "entry" with no truncation.
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = ["a/one.strings"],
        rule_label = label,
        skipped_file_count = 1,
    )
    asserts.equals(
        env,
        [(
            "Skipping .strings and .stringsdict validation for 1 file in //pkg:my_app matched by " +
            "{allowlist}: a/one.strings. Fix these strings (see b/493928590) and remove the " +
            "entry from the allowlist. See {doc_url}."
        ).format(allowlist = expected_allowlist, doc_url = expected_doc_url)],
        warnings,
    )

    # 1 wildcard entry matching multiple files uses plural "files" and singular "entry".
    warnings.clear()
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = ["a/*.lproj/one.strings"],
        rule_label = label,
        skipped_file_count = 3,
    )
    asserts.equals(
        env,
        [(
            "Skipping .strings and .stringsdict validation for 3 files in //pkg:my_app matched by " +
            "{allowlist}: a/*.lproj/one.strings. Fix these strings (see b/493928590) and remove " +
            "the entry from the allowlist. See {doc_url}."
        ).format(allowlist = expected_allowlist, doc_url = expected_doc_url)],
        warnings,
    )

    # 5 unsorted entries (exact preview boundary) are sorted deterministically without truncation.
    warnings.clear()
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = [
            "e/five.strings",
            "b/two.strings",
            "d/four.strings",
            "a/one.strings",
            "c/three.strings",
        ],
        rule_label = label,
        skipped_file_count = 5,
    )
    asserts.equals(
        env,
        [(
            "Skipping .strings and .stringsdict validation for 5 files in //pkg:my_app matched by " +
            "{allowlist}: a/one.strings, b/two.strings, c/three.strings, d/four.strings, " +
            "e/five.strings. Fix these strings (see b/493928590) and remove the entries from the " +
            "allowlist. See {doc_url}."
        ).format(allowlist = expected_allowlist, doc_url = expected_doc_url)],
        warnings,
    )

    # 6 unsorted entries truncate with ", ... and 1 more".
    warnings.clear()
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = [
            "f/six.strings",
            "c/three.strings",
            "a/one.strings",
            "e/five.strings",
            "b/two.strings",
            "d/four.strings",
        ],
        rule_label = label,
        skipped_file_count = 8,
    )
    asserts.equals(
        env,
        [(
            "Skipping .strings and .stringsdict validation for 8 files in //pkg:my_app matched by " +
            "{allowlist}: a/one.strings, b/two.strings, c/three.strings, d/four.strings, " +
            "e/five.strings, ... and 1 more. Fix these strings (see b/493928590) and remove the " +
            "entries from the allowlist. See {doc_url}."
        ).format(allowlist = expected_allowlist, doc_url = expected_doc_url)],
        warnings,
    )

    # 7 entries truncate with ", ... and 2 more".
    warnings.clear()
    resource_actions.warn_skipped_strings_validation(
        apple_xplat_toolchain_info = toolchain,
        matched_allowlist_entries = [
            "g/seven.strings",
            "f/six.strings",
            "e/five.strings",
            "d/four.strings",
            "c/three.strings",
            "b/two.strings",
            "a/one.strings",
        ],
        rule_label = label,
        skipped_file_count = 10,
    )
    asserts.equals(
        env,
        [(
            "Skipping .strings and .stringsdict validation for 10 files in //pkg:my_app matched by " +
            "{allowlist}: a/one.strings, b/two.strings, c/three.strings, d/four.strings, " +
            "e/five.strings, ... and 2 more. Fix these strings (see b/493928590) and remove the " +
            "entries from the allowlist. See {doc_url}."
        ).format(allowlist = expected_allowlist, doc_url = expected_doc_url)],
        warnings,
    )

    return unittest.end(env)

_warn_skipped_strings_validation_unit_test = unittest.make(
    _warn_skipped_strings_validation_unit_test_impl,
)

def _match_unvalidated_strings_allowlist_unit_test_impl(ctx):
    env = unittest.begin(ctx)

    # Non-matching paths, edge-case empty locales, and external repo paths never match or crash.
    asserts.equals(
        env,
        None,
        resource_actions.match_unvalidated_strings_allowlist("nonlocalized/foo.strings"),
    )
    asserts.equals(
        env,
        None,
        resource_actions.match_unvalidated_strings_allowlist(".lproj/foo.strings"),
    )
    asserts.equals(
        env,
        None,
        resource_actions.match_unvalidated_strings_allowlist("dir/.lproj/foo.strings"),
    )
    asserts.equals(
        env,
        None,
        resource_actions.match_unvalidated_strings_allowlist("../external_repo/en.lproj/Localizable.strings"),
    )

    return unittest.end(env)

_match_unvalidated_strings_allowlist_unit_test = unittest.make(
    _match_unvalidated_strings_allowlist_unit_test_impl,
)

_compile_opt_default_plisttool_test = make_plisttool_action_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
    },
)

_compile_opt_no_encoder_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: False,
        "//command_line_option:compilation_mode": "opt",
    },
)

_validate_strings_non_opt_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: False,
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_validate_strings_opt_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: False,
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "opt",
    },
)

_validate_strings_opt_property_list_encoder_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: True,
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "opt",
    },
)

_aspect_compile_opt_default_plisttool_test = make_plisttool_action_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_aspect_compile_opt_no_encoder_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: False,
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_aspect_validate_strings_opt_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_aspect_validate_strings_non_opt_no_actions_test = _make_no_actions_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_aspect_non_opt_flags_off_provider_test = _make_apple_resource_aspect_provider_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: False,
        "//command_line_option:compilation_mode": "fastbuild",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
)

_aspect_non_opt_validate_strings_provider_test = _make_apple_resource_aspect_provider_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
)

_use_property_list_encoder_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: True,
    },
)

_use_property_list_encoder_control_keys_sorted_test = analysistest.make(
    _control_keys_sorted_test_impl,
    attrs = {
        "target_mnemonic": attr.string(mandatory = True),
    },
    config_settings = {
        build_settings_labels.use_property_list_encoder: True,
    },
)

_opt_control_keys_sorted_test = analysistest.make(
    _control_keys_sorted_test_impl,
    attrs = {
        "target_mnemonic": attr.string(mandatory = True),
    },
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
    },
)

_aspect_use_property_list_encoder_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: True,
        "//command_line_option:platforms": "//buildenv/platforms/apple:darwin_arm64",
    },
    extra_target_under_test_aspects = [apple_resource_aspect],
)

_disable_property_list_encoder_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: False,
    },
)

_batch_validate_strings_default_non_opt_test = _make_validate_strings_batch_test(
    config_settings = {
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_batch_validate_strings_non_opt_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_batch_validate_strings_opt_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "opt",
    },
)

_batch_validate_strings_non_opt_property_list_encoder_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.use_property_list_encoder: True,
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_batch_validate_strings_warnings_as_errors_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        build_settings_labels.warnings_as_errors: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_batch_validate_strings_force_mac_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.force_plisttool_on_mac: True,
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_batch_validate_strings_flags_off_non_opt_test = _make_validate_strings_batch_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: False,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_compile_opt_force_mac_plisttool_test = make_plisttool_action_test(
    config_settings = {
        build_settings_labels.force_plisttool_on_mac: True,
        "//command_line_option:compilation_mode": "opt",
    },
)

_flags_off_non_opt_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: False,
        "//command_line_option:compilation_mode": "fastbuild",
        "//command_line_option:macos_cpus": "arm64",
    },
)

_flags_on_non_opt_actions_test = make_analysis_target_actions_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
        "//command_line_option:macos_cpus": "arm64",
    },
)

_bundle_inputs_validate_non_opt_test = _make_bundle_inputs_test(
    config_settings = {
        build_settings_labels.validate_strings_with_plisttool: True,
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

_bundle_inputs_compile_opt_test = _make_bundle_inputs_test(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
    },
)

def apple_strings_plisttool_test_suite(name):
    """Test suite for plist and strings validation and compilation via plisttool.

    Args:
      name: the base name to be used in things created by this macro
    """

    # Default opt: .strings uses CompileStrings with plisttool on Linux without validation.
    _compile_opt_default_plisttool_test(
        name = "{}_opt_compile_strings_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.strings",
            "output": "*/nonlocalized.strings",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    # Default opt: .stringsdict uses CompilePlist with plisttool on Linux without validation.
    _compile_opt_default_plisttool_test(
        name = "{}_opt_compile_stringsdict_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/files.stringsdict",
            "output": "*/files.stringsdict",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    # Default opt: resource .plist uses CompilePlist with plisttool on Linux.
    _compile_opt_default_plisttool_test(
        name = "{}_opt_compile_plist_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.plist",
            "output": "*/nonlocalized.plist",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    # Default opt via apple_resource_aspect on objc_library: .strings uses CompileStrings on Linux
    # without validation, and resource .plist uses CompilePlist on Linux.
    _aspect_compile_opt_default_plisttool_test(
        name = "{}_aspect_opt_compile_strings_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/invalid_escape.strings",
            "output": "*/objc_lib_with_invalid_escape_strings-intermediates/invalid_escape.strings",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    _aspect_compile_opt_default_plisttool_test(
        name = "{}_aspect_opt_compile_plist_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/resources:another_plist_lib",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/Another.plist",
            "output": "*/another_plist_lib-intermediates/Another.plist",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/resources:another_plist_lib",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Opt + use_property_list_encoder=False: omits use_property_list_encoder on CompileStrings,
    # .stringsdict CompilePlist, resource .plist CompilePlist, and aspect CompileStrings.
    _compile_opt_no_encoder_plisttool_test(
        name = "{}_opt_compile_strings_no_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.strings",
            "output": "*/nonlocalized.strings",
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _compile_opt_no_encoder_plisttool_test(
        name = "{}_opt_compile_stringsdict_no_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/files.stringsdict",
            "output": "*/files.stringsdict",
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _compile_opt_no_encoder_plisttool_test(
        name = "{}_opt_compile_plist_no_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.plist",
            "output": "*/nonlocalized.plist",
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _aspect_compile_opt_no_encoder_plisttool_test(
        name = "{}_aspect_opt_compile_strings_no_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/invalid_escape.strings",
            "output": "*/objc_lib_with_invalid_escape_strings-intermediates/invalid_escape.strings",
            "target": "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Opt + validate_strings_with_plisttool=True: individual .strings, .stringsdict, .plist, and
    # aspect .strings do not enable validate_strings in opt builds (individual strings validation is
    # restricted to non-opt builds).
    _validate_strings_opt_property_list_encoder_test(
        name = "{}_opt_strings_not_validated_with_validate_strings_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.strings",
            "output": "*/nonlocalized.strings",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _validate_strings_opt_property_list_encoder_test(
        name = "{}_opt_stringsdict_not_validated_with_validate_strings_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/files.stringsdict",
            "output": "*/files.stringsdict",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _validate_strings_opt_property_list_encoder_test(
        name = "{}_opt_plist_not_validated_with_validate_strings_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.plist",
            "output": "*/nonlocalized.plist",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _aspect_validate_strings_opt_plisttool_test(
        name = "{}_aspect_opt_strings_not_validated_with_validate_strings_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/invalid_escape.strings",
            "output": "*/objc_lib_with_invalid_escape_strings-intermediates/invalid_escape.strings",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    _aspect_validate_strings_opt_plisttool_test(
        name = "{}_aspect_opt_plist_not_validated_with_validate_strings_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/resources:another_plist_lib",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/Another.plist",
            "output": "*/another_plist_lib-intermediates/Another.plist",
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/resources:another_plist_lib",
        }),
        unexpected_control_keys = [
            "copy_input_on_success",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Top-level plisttool control JSON keys are sorted for CompileStrings and CompilePlist in opt.
    _opt_control_keys_sorted_test(
        name = "{}_opt_compile_strings_sorted_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "CompileStrings",
        tags = [name],
    )

    _opt_control_keys_sorted_test(
        name = "{}_opt_compile_plist_sorted_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "CompilePlist",
        tags = [name],
    )

    # Default non-opt: .strings uses a single batched ValidateStrings action on Linux in
    # _validation without needing any explicit flag override.
    _batch_validate_strings_default_non_opt_test(
        name = "{}_non_opt_validate_strings_default_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Non-opt + validate_strings_with_plisttool=True: .strings uses a single batched
    # ValidateStrings action on Linux in _validation (never bundled, 0 ParameterFileWriteActions).
    _batch_validate_strings_non_opt_test(
        name = "{}_non_opt_validate_strings_with_plisttool_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Non-opt + validate_strings_with_plisttool=True: .stringsdict uses the single batched
    # ValidateStrings action on Linux in _validation.
    _batch_validate_strings_non_opt_test(
        name = "{}_non_opt_validate_stringsdict_with_plisttool_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/files.stringsdict",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Flags off in non-opt: neither ValidateStrings nor CompileStrings is registered.
    _flags_off_non_opt_actions_test(
        name = "{}_flags_off_non_opt_no_strings_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "BundleApp",
        not_expected_mnemonic = [
            "CompileStrings",
            "ValidateStrings",
        ],
        tags = [name],
    )

    # .plist files are copied as-is in non-opt even when validate_strings_with_plisttool=True.
    _flags_on_non_opt_actions_test(
        name = "{}_plist_in_non_opt_not_validated_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "BundleApp",
        not_expected_mnemonic = [
            "CompilePlist",
            "ValidateStrings",
        ],
        tags = [name],
    )

    # MergeStrings in non-opt with validate_strings_with_plisttool=True: binary output on Linux
    # without validate_strings (mergeable strings are validated in the bundle's batched
    # ValidateStrings action instead).
    _validate_strings_non_opt_plisttool_test(
        name = "{}_merge_strings_non_opt_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        target_mnemonic = "MergeStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "plists": ["*"],
            "skip_substitutions": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        }),
        unexpected_control_keys = [
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    # Mergeable strings are validated inside the bundle's single batched ValidateStrings action in
    # non-opt builds.
    _batch_validate_strings_non_opt_test(
        name = "{}_mergeable_strings_validated_in_batch_non_opt_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/projectA/en.lproj/m1.mergeable.strings",
            "/projectA/fr.lproj/m1.mergeable.strings",
            "/projectA/en.lproj/m2.mergeable.strings",
            "/projectA/fr.lproj/m2.mergeable.strings",
            "/projectB/en.lproj/m1.mergeable.strings",
            "/projectB/fr.lproj/m1.mergeable.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # MergeStrings in opt with validate_strings_with_plisttool=True: binary output on Linux without
    # validate_strings, and no ValidateStrings action is registered in opt.
    _validate_strings_opt_plisttool_test(
        name = "{}_merge_strings_opt_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        target_mnemonic = "MergeStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "plists": ["*"],
            "skip_substitutions": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        }),
        unexpected_control_keys = [
            "use_property_list_encoder",
            "validate_strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        assert_output_bundled = True,
        tags = [name],
    )

    _batch_validate_strings_opt_test(
        name = "{}_opt_has_no_validate_strings_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        expected_action_count = 0,
        unexpected_validation_output_suffixes = [
            "/strings_validation.stamp",
        ],
        tags = [name],
    )

    # warnings_as_errors=True doesn't affect targets that aren't on the strings validation
    # allowlist.
    _batch_validate_strings_warnings_as_errors_test(
        name = "{}_warnings_as_errors_validates_non_exempt_target_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        tags = [name],
    )

    # force_plisttool_on_mac=True routes non-opt ValidateStrings, opt CompileStrings, and opt
    # CompilePlist to the Mac.
    _batch_validate_strings_force_mac_test(
        name = "{}_force_plisttool_on_mac_routes_validate_strings_to_mac_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        expected_execution_requirements = {"requires-darwin": ""},
        tags = [name],
    )

    _compile_opt_force_mac_plisttool_test(
        name = "{}_force_plisttool_on_mac_routes_opt_compile_strings_to_mac_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        target_mnemonic = "CompileStrings",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.strings",
            "output": "*/nonlocalized.strings",
            "use_property_list_encoder": True,
        }),
        expected_execution_requirements = {"requires-darwin": ""},
        tags = [name],
    )

    _compile_opt_force_mac_plisttool_test(
        name = "{}_force_plisttool_on_mac_routes_opt_compile_plist_to_mac_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        target_mnemonic = "CompilePlist",
        expected_control_dict = json.encode({
            "binary": True,
            "individual_plist": "*/nonlocalized.plist",
            "output": "*/nonlocalized.plist",
            "use_property_list_encoder": True,
        }),
        expected_execution_requirements = {"requires-darwin": ""},
        tags = [name],
    )

    # Aspect path (apple_resource_aspect on objc_library) in non-opt with
    # validate_strings_with_plisttool=True registers no per-file ValidateStrings actions; validation
    # is batched at the consuming bundle instead.
    _aspect_validate_strings_non_opt_no_actions_test(
        name = "{}_aspect_non_opt_no_validate_strings_actions_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:objc_lib_with_invalid_escape_strings",
        unexpected_mnemonics = [
            "CompileStrings",
            "ValidateStrings",
        ],
        tags = [name],
    )

    # Top-level app depending on objc_library with strings in `data` bundles the original source
    # strings directly in non-opt (zero intermediate copy) and validates it in the bundle's single
    # ValidateStrings action in _validation.
    _bundle_inputs_validate_non_opt_test(
        name = "{}_aspect_non_opt_original_strings_bundled_in_app_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_invalid_escape_strings_in_lib",
        expected_input_suffixes = [
            "targets_under_test/ios/invalid_escape.strings",
        ],
        unexpected_input_suffixes = [
            "objc_lib_with_invalid_escape_strings-intermediates/invalid_escape.strings",
            "strings_validation.stamp",
        ],
        tags = [name],
    )

    _batch_validate_strings_non_opt_test(
        name = "{}_aspect_non_opt_strings_validated_in_app_batch_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_invalid_escape_strings_in_lib",
        expected_action_count = 1,
        expected_input_suffixes = [
            "targets_under_test/ios/invalid_escape.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Top-level app depending on objc_library with strings in `data` bundles the aspect-compiled
    # output in opt.
    _bundle_inputs_compile_opt_test(
        name = "{}_aspect_opt_output_bundled_in_app_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_invalid_escape_strings_in_lib",
        expected_input_suffixes = [
            "objc_lib_with_invalid_escape_strings-intermediates/invalid_escape.strings",
        ],
        unexpected_input_suffixes = [
            "targets_under_test/ios/invalid_escape.strings",
        ],
        tags = [name],
    )

    # use_property_list_encoder=True is omitted from batched non-opt ValidateStrings (no binary key).
    _batch_validate_strings_non_opt_property_list_encoder_test(
        name = "{}_non_opt_validate_strings_omits_use_property_list_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # use_property_list_encoder=True injects use_property_list_encoder into CompileRootInfoPlist
    # (binary=True).
    _use_property_list_encoder_plisttool_test(
        name = "{}_root_infoplist_use_property_list_encoder_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "binary": True,
            "use_property_list_encoder": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        }),
        tags = [name],
    )

    # Injecting use_property_list_encoder keeps top-level plisttool control JSON keys sorted.
    _use_property_list_encoder_control_keys_sorted_test(
        name = "{}_root_infoplist_use_property_list_encoder_sorted_keys_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        target_mnemonic = "CompileRootInfoPlist",
        tags = [name],
    )

    # use_property_list_encoder=False omits use_property_list_encoder from CompileRootInfoPlist.
    _disable_property_list_encoder_plisttool_test(
        name = "{}_root_infoplist_use_property_list_encoder_disabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        target_mnemonic = "CompileRootInfoPlist",
        expected_control_dict = json.encode({
            "binary": True,
            "target": "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        }),
        unexpected_control_keys = ["use_property_list_encoder"],
        tags = [name],
    )

    # use_property_list_encoder=True omits use_property_list_encoder from ProcessEntitlementsFiles
    # (binary omitted from control struct).
    _use_property_list_encoder_plisttool_test(
        name = "{}_entitlements_omits_use_property_list_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        target_mnemonic = "ProcessEntitlementsFiles",
        expected_control_dict = json.encode({
            "target": "//test/starlark_tests/targets_under_test/ios:app-with-hyphen",
        }),
        unexpected_control_keys = [
            "binary",
            "use_property_list_encoder",
        ],
        tags = [name],
    )

    # use_property_list_encoder=True omits use_property_list_encoder from
    # CreateXCFrameworkRootInfoPlist (binary=False).
    _use_property_list_encoder_plisttool_test(
        name = "{}_xcframework_root_infoplist_omits_use_property_list_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/apple:ios_dynamic_xcframework",
        target_mnemonic = "CreateXCFrameworkRootInfoPlist",
        expected_control_dict = json.encode({
            "binary": False,
            "target": "//test/starlark_tests/targets_under_test/apple:ios_dynamic_xcframework",
        }),
        unexpected_control_keys = ["use_property_list_encoder"],
        tags = [name],
    )

    # use_property_list_encoder=True injects use_property_list_encoder into CompileInfoPlist
    # (merge_resource_infoplists on apple_resource_bundle, binary=True).
    _aspect_use_property_list_encoder_plisttool_test(
        name = "{}_resource_bundle_infoplist_use_property_list_encoder_enabled_action_test".format(name),
        target_under_test = "//test/starlark_tests/resources:bundle_library_ios",
        target_mnemonic = "CompileInfoPlist",
        expected_control_dict = json.encode({
            "binary": True,
            "output": "*/bundle_library_ios.bundle/Info.plist",
            "use_property_list_encoder": True,
        }),
        tags = [name],
    )

    # use_property_list_encoder=True omits use_property_list_encoder from ExtensionPointFormatXML
    # (extract_extension_points, binary=False).
    _use_property_list_encoder_plisttool_test(
        name = "{}_extension_point_xml_omits_use_property_list_encoder_action_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        target_mnemonic = "ExtensionPointFormatXML",
        expected_control_dict = json.encode({
            "binary": False,
            "output": "*/hinted_enhanced_security_extension_point.appexpt",
            "target": "//test/starlark_tests/targets_under_test/ios:app_with_enhanced_security_extension",
        }),
        unexpected_control_keys = ["use_property_list_encoder"],
        tags = [name],
    )

    # End-to-end execution tests in opt mode: Linux plisttool produces valid binary plists for
    # .strings, .stringsdict, resource .plist, and unvalidated invalid-escape .strings.
    archive_contents_test(
        name = "{}_opt_compiled_strings_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.strings",
        ],
        plist_test_file = "$BUNDLE_ROOT/nonlocalized.strings",
        plist_test_values = {
            "nonlocalized_string": "I'm the same in every language!",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compiled_stringsdict_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/en.lproj/files.stringsdict",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_stringsdict",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compiled_plist_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/nonlocalized.plist",
        ],
        plist_test_file = "$BUNDLE_ROOT/nonlocalized.plist",
        plist_test_values = {
            "SomeKey": "Somevalue",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_plist",
        tags = [name],
    )

    archive_contents_test(
        name = "{}_opt_compiled_array_root_plist_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/array_root.plist",
        ],
        plist_test_file = "$BUNDLE_ROOT/array_root.plist",
        plist_test_values = {
            "0": "first_item",
            "1": "second_item",
        },
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_array_root_plist",
        tags = [name],
    )

    # In opt mode (even with validate_strings_with_plisttool=True by default), malformed OpenStep
    # \U escapes still compile to a binary plist (CoreFoundation decodes `\U` with no hex digits as
    # U+0000, so PlistBuddy truncates the C-string value when printing).
    archive_contents_test(
        name = "{}_opt_unvalidated_invalid_escape_strings_archive_contents_test".format(name),
        build_type = "device",
        compilation_mode = "opt",
        is_binary_plist = [
            "$BUNDLE_ROOT/invalid_escape.strings",
        ],
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_invalid_escape_strings_in_lib",
        tags = [name],
    )

    # End-to-end execution tests for batched non-opt ValidateStrings via plisttool --validate-files.
    validation_output_contents_test(
        name = "{}_non_opt_validate_strings_default_execution_test".format(name),
        allow_empty = True,
        compilation_mode = "fastbuild",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        validation_file_name = "strings_validation.stamp",
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_non_opt_validate_strings_execution_test".format(name),
        allow_empty = True,
        build_settings = {
            build_settings_labels.validate_strings_with_plisttool: "True",
        },
        compilation_mode = "fastbuild",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_top_level_strings",
        validation_file_name = "strings_validation.stamp",
        tags = [name],
    )

    validation_output_contents_test(
        name = "{}_non_opt_validate_mergeable_strings_execution_test".format(name),
        allow_empty = True,
        build_settings = {
            build_settings_labels.validate_strings_with_plisttool: "True",
        },
        compilation_mode = "fastbuild",
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings",
        validation_file_name = "strings_validation.stamp",
        tags = [name],
    )

    _batch_validate_strings_non_opt_test(
        name = "{}_structured_resources_strings_validated_in_batch_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_structured_resources_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
            "/en.lproj/files.stringsdict",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Locale filtering via resource_locales excludes dropped locales from ValidateStrings inputs.
    _batch_validate_strings_non_opt_test(
        name = "{}_locales_filtered_mergeable_strings_validated_in_batch_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app_with_mergeable_strings_locales_en_only",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/projectA/en.lproj/m1.mergeable.strings",
            "/projectA/en.lproj/m2.mergeable.strings",
            "/projectB/en.lproj/m1.mergeable.strings",
        ],
        unexpected_input_suffixes = [
            "/projectA/fr.lproj/m1.mergeable.strings",
            "/projectA/fr.lproj/m2.mergeable.strings",
            "/projectB/fr.lproj/m1.mergeable.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # macOS application registers 1 batched ValidateStrings action covering .strings/.stringsdict
    # and excluding non-strings artifacts in "processed" (such as .plist and .png files).
    _batch_validate_strings_non_opt_test(
        name = "{}_macos_app_validate_strings_batch_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/macos:app",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/en.lproj/greetings.strings",
            "/en.lproj/files.stringsdict",
            "/empty.strings",
        ],
        unexpected_input_suffixes = [
            ".plist",
            ".png",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # tvOS application validates strings inside settings_bundle in its batched ValidateStrings
    # while ignoring non-strings artifacts in settings_bundle.processed (such as .plist files).
    _batch_validate_strings_non_opt_test(
        name = "{}_tvos_settings_bundle_validate_strings_batch_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/tvos:app_with_settings_bundle_strings",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/nonlocalized.strings",
        ],
        unexpected_input_suffixes = [
            ".plist",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Prebuilt apple_bundle_import targets passed to settings_bundle remain excluded from
    # ValidateStrings (matching opt compilation behavior).
    _batch_validate_strings_non_opt_test(
        name = "{}_apple_bundle_import_settings_bundle_excluded_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/ios:app",
        expected_action_count = 1,
        expected_input_suffixes = [
            "/empty.strings",
        ],
        unexpected_input_suffixes = [
            "settings_ios.bundle/Base.lproj/Root.strings",
            "settings_ios.bundle/fr.lproj/Root.strings",
            "settings_ios.bundle/it.lproj/Root.strings",
        ],
        expected_output_suffixes = [
            "/strings_validation.stamp",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    # Multi-slice apple_xcframework propagates both per-slice strings_validation.stamp and
    # VerifyMergeStrings .validation outputs into _validation when validate_strings_with_plisttool
    # is enabled, and omits strings_validation.stamp while keeping .validation when disabled.
    _batch_validate_strings_non_opt_test(
        name = "{}_xcframework_mergeable_strings_propagates_validation_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/apple:ios_dynamic_xcframework_with_mergeable_strings",
        expected_action_count = 2,
        expected_other_mnemonics = [
            "VerifyMergeStrings",
        ],
        expected_input_suffixes = [
            "/projectA/en.lproj/m1.mergeable.strings",
            "/projectA/fr.lproj/m1.mergeable.strings",
            "/projectA/en.lproj/m2.mergeable.strings",
            "/projectA/fr.lproj/m2.mergeable.strings",
            "/projectB/en.lproj/m1.mergeable.strings",
            "/projectB/fr.lproj/m1.mergeable.strings",
        ],
        expected_output_suffixes = [
            "-intermediates-ios-arm64/strings_validation.stamp",
            "-intermediates-ios-arm64_x86_64-simulator/strings_validation.stamp",
        ],
        expected_validation_output_suffixes = [
            "-intermediates-ios-arm64/strings_validation.stamp",
            "-intermediates-ios-arm64_x86_64-simulator/strings_validation.stamp",
            "-intermediates-ios-arm64/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64/merged_strings/m2.strings.validation",
            "-intermediates-ios-arm64_x86_64-simulator/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64_x86_64-simulator/merged_strings/m2.strings.validation",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    _batch_validate_strings_flags_off_non_opt_test(
        name = "{}_xcframework_mergeable_strings_flags_off_omits_strings_validation_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/apple:ios_dynamic_xcframework_with_mergeable_strings",
        expected_action_count = 0,
        expected_other_mnemonics = [
            "VerifyMergeStrings",
        ],
        expected_validation_output_suffixes = [
            "-intermediates-ios-arm64/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64/merged_strings/m2.strings.validation",
            "-intermediates-ios-arm64_x86_64-simulator/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64_x86_64-simulator/merged_strings/m2.strings.validation",
        ],
        unexpected_validation_output_suffixes = [
            "/strings_validation.stamp",
        ],
        tags = [name],
    )

    # Multi-slice apple_static_xcframework(bundle_format = "framework") likewise propagates both
    # per-slice strings_validation.stamp and VerifyMergeStrings .validation outputs into
    # _validation when enabled, and omits strings_validation.stamp when disabled.
    _batch_validate_strings_non_opt_test(
        name = "{}_static_framework_xcframework_mergeable_strings_propagates_validation_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/apple:ios_static_framework_xcframework_with_mergeable_strings",
        expected_action_count = 2,
        expected_other_mnemonics = [
            "VerifyMergeStrings",
        ],
        expected_input_suffixes = [
            "/projectA/en.lproj/m1.mergeable.strings",
            "/projectA/fr.lproj/m1.mergeable.strings",
            "/projectA/en.lproj/m2.mergeable.strings",
            "/projectA/fr.lproj/m2.mergeable.strings",
            "/projectB/en.lproj/m1.mergeable.strings",
            "/projectB/fr.lproj/m1.mergeable.strings",
        ],
        expected_output_suffixes = [
            "-intermediates-ios-arm64/strings_validation.stamp",
            "-intermediates-ios-x86_64-simulator/strings_validation.stamp",
        ],
        expected_validation_output_suffixes = [
            "-intermediates-ios-arm64/strings_validation.stamp",
            "-intermediates-ios-x86_64-simulator/strings_validation.stamp",
            "-intermediates-ios-arm64/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64/merged_strings/m2.strings.validation",
            "-intermediates-ios-x86_64-simulator/merged_strings/m1.strings.validation",
            "-intermediates-ios-x86_64-simulator/merged_strings/m2.strings.validation",
        ],
        not_expected_execution_requirements = ["requires-darwin"],
        tags = [name],
    )

    _batch_validate_strings_flags_off_non_opt_test(
        name = "{}_static_framework_xcframework_mergeable_strings_flags_off_omits_strings_validation_test".format(name),
        target_under_test = "//test/starlark_tests/targets_under_test/apple:ios_static_framework_xcframework_with_mergeable_strings",
        expected_action_count = 0,
        expected_other_mnemonics = [
            "VerifyMergeStrings",
        ],
        expected_validation_output_suffixes = [
            "-intermediates-ios-arm64/merged_strings/m1.strings.validation",
            "-intermediates-ios-arm64/merged_strings/m2.strings.validation",
            "-intermediates-ios-x86_64-simulator/merged_strings/m1.strings.validation",
            "-intermediates-ios-x86_64-simulator/merged_strings/m2.strings.validation",
        ],
        unexpected_validation_output_suffixes = [
            "/strings_validation.stamp",
        ],
        tags = [name],
    )

    # In non-opt builds (with validate_strings_with_plisttool either False or True),
    # apple_resource_aspect moves .strings, .stringsdict, and .plist files into
    # AppleResourceInfo.processed with non-None string parent_dir values (without registering
    # per-file copy/compile/validate actions), preserving AppleResourceInfo bucket parity for
    # downstream aspect consumers.
    for variant, aspect_provider_test in (
        ("flags_off", _aspect_non_opt_flags_off_provider_test),
        ("validate_strings_enabled", _aspect_non_opt_validate_strings_provider_test),
    ):
        aspect_provider_test(
            name = "{}_aspect_non_opt_{}_unowned_resource_group_strings_test".format(name, variant),
            target_under_test = "//test/starlark_tests/targets_under_test/ios:unowned_resources_with_strings",
            expected_processed_entries = {
                "/nonlocalized.strings": "",
            },
            unexpected_buckets = ["strings"],
            tags = [name],
        )

        aspect_provider_test(
            name = "{}_aspect_non_opt_{}_structured_resource_group_strings_test".format(name, variant),
            target_under_test = "//test/starlark_tests/targets_under_test/ios:structured_resources_with_strings",
            expected_processed_entries = {
                "/en.lproj/files.stringsdict": "en.lproj",
                "/nonlocalized.strings": "",
            },
            unexpected_buckets = ["strings"],
            tags = [name],
        )

        aspect_provider_test(
            name = "{}_aspect_non_opt_{}_resource_only_objc_lib_strings_test".format(name, variant),
            target_under_test = "//test/starlark_tests/targets_under_test/ios:resource_only_objc_lib_with_strings",
            expected_processed_entries = {
                "/nonlocalized.strings": "",
            },
            unexpected_buckets = ["strings"],
            tags = [name],
        )

        aspect_provider_test(
            name = "{}_aspect_non_opt_{}_resource_bundle_plist_test".format(name, variant),
            target_under_test = "//test/starlark_tests/resources:SharedStaticFrameworkResources",
            expected_processed_entries = {
                "/sample.plist": "SharedStaticFrameworkResources.bundle",
            },
            unexpected_buckets = ["plists"],
            tags = [name],
        )

    _warn_skipped_strings_validation_unit_test(
        name = "{}_warn_skipped_strings_validation_unit_test".format(name),
        tags = [name],
    )

    _match_unvalidated_strings_allowlist_unit_test(
        name = "{}_match_unvalidated_strings_allowlist_unit_test".format(name),
        tags = [name],
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
