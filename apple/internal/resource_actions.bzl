# Copyright 2018 The Bazel Authors. All rights reserved.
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

"""Proxy file for referencing resource processing actions."""

load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:actool.bzl",
    _compile_asset_catalog = "compile_asset_catalog",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:datamodel.bzl",
    _compile_datamodels = "compile_datamodels",
    _compile_mappingmodel = "compile_mappingmodel",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:ibtool.bzl",
    _compile_storyboard = "compile_storyboard",
    _compile_xib = "compile_xib",
    _link_storyboards = "link_storyboards",
    _xib_output_name = "xib_output_name",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:plist.bzl",
    _compile_plist = "compile_plist",
    _match_unvalidated_strings_allowlist = "match_unvalidated_strings_allowlist",
    _merge_resource_infoplists = "merge_resource_infoplists",
    _merge_root_infoplists = "merge_root_infoplists",
    _plisttool_action = "plisttool_action",
    _validate_strings_files = "validate_strings_files",
    _warn_skipped_strings_validation = "warn_skipped_strings_validation",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:png.bzl",
    _copy_png = "copy_png",
)
load(
    "@build_bazel_rules_apple//apple/internal/resource_actions:texture_atlas.bzl",
    _compile_texture_atlas = "compile_texture_atlas",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

resource_actions = struct(
    compile_asset_catalog = _compile_asset_catalog,
    compile_datamodels = _compile_datamodels,
    compile_mappingmodel = _compile_mappingmodel,
    compile_plist = _compile_plist,
    compile_storyboard = _compile_storyboard,
    compile_texture_atlas = _compile_texture_atlas,
    compile_xib = _compile_xib,
    copy_png = _copy_png,
    link_storyboards = _link_storyboards,
    match_unvalidated_strings_allowlist = _match_unvalidated_strings_allowlist,
    merge_resource_infoplists = _merge_resource_infoplists,
    merge_root_infoplists = _merge_root_infoplists,
    plisttool_action = _plisttool_action,
    validate_strings_files = _validate_strings_files,
    warn_skipped_strings_validation = _warn_skipped_strings_validation,
    xib_output_name = _xib_output_name,
)
