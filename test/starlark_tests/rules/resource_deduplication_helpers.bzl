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

"""Helper rules for zero-`File` resource deduplication tests."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load(
    "@build_bazel_rules_apple//apple:providers.bzl",
    "AppleBundleInfo",
    "AppleDsymBundleInfo",
    "AppleFrameworkBundleInfo",
    "AppleResourceInfo",
    "IosFrameworkBundleInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal:providers.bzl",
    "AppleLinkmapInfo",
)
load(
    "@build_bazel_rules_apple//apple/internal/providers:embedded_framework_bundle_info.bzl",
    "AppleEmbeddedFrameworkBundleInfo",
)
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

visibility("@build_bazel_rules_apple//test/starlark_tests/...")

_ALTERNATE_CONFIG_FLAG = "@build_bazel_rules_apple//test/starlark_tests/targets_under_test/ios:resource_deduplication_alternate_config"

def _generated_directory_resource_impl(ctx):
    output_directory = ctx.actions.declare_directory(ctx.attr.directory_name)
    args = ctx.actions.args()
    args.add(ctx.file.src)
    args.add(output_directory.path + "/" + ctx.attr.inner_file_name)
    ctx.actions.run_shell(
        arguments = [args],
        command = 'mkdir -p "$(dirname "$2")" && cp "$1" "$2"',
        inputs = [ctx.file.src],
        mnemonic = "GenerateTestDirectoryResource",
        outputs = [output_directory],
    )
    return [DefaultInfo(files = depset([output_directory]))]

generated_directory_resource = rule(
    implementation = _generated_directory_resource_impl,
    attrs = {
        "directory_name": attr.string(mandatory = True),
        "inner_file_name": attr.string(mandatory = True),
        "src": attr.label(allow_single_file = True, mandatory = True),
    },
    doc = "Emits a directory TreeArtifact containing a single file copied from `src`.",
)

def _alternate_config_transition_impl(_settings, attr):
    return {_ALTERNATE_CONFIG_FLAG: attr.use_alternate_config}

_alternate_config_transition = transition(
    implementation = _alternate_config_transition_impl,
    inputs = [_ALTERNATE_CONFIG_FLAG],
    outputs = [_ALTERNATE_CONFIG_FLAG],
)

def _aliased_file_resource_impl(ctx):
    output_file = ctx.actions.declare_file(ctx.attr.output_name)
    ctx.actions.write(output = output_file, content = ctx.attr.content)
    return [DefaultInfo(files = depset([output_file]))]

aliased_file_resource = rule(
    implementation = _aliased_file_resource_impl,
    cfg = _alternate_config_transition,
    attrs = {
        "content": attr.string(mandatory = True),
        "output_name": attr.string(mandatory = True),
        "use_alternate_config": attr.bool(default = False),
    },
    doc = "Emits a generated file under an optional alternate configuration to test `short_path` aliasing.",
)

def _alternate_config_framework_wrapper_impl(ctx):
    target = ctx.attr.target
    providers = [DefaultInfo(files = target[DefaultInfo].files)]
    for provider in (
        AppleBundleInfo,
        AppleDsymBundleInfo,
        AppleEmbeddedFrameworkBundleInfo,
        AppleFrameworkBundleInfo,
        AppleLinkmapInfo,
        AppleResourceInfo,
        CcInfo,
        IosFrameworkBundleInfo,
        OutputGroupInfo,
    ):
        if provider in target:
            providers.append(target[provider])
    return providers

alternate_config_framework_wrapper = rule(
    implementation = _alternate_config_framework_wrapper_impl,
    cfg = _alternate_config_transition,
    attrs = {
        "target": attr.label(
            mandatory = True,
            doc = "The framework target to wrap under the alternate test configuration.",
        ),
        "use_alternate_config": attr.bool(default = False),
    },
    doc = "Wraps an Apple framework target under an optional alternate test configuration.",
)

def _analysis_resource_owners_identity_test_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    asserts.true(env, AppleResourceInfo in target, "Expected AppleResourceInfo on target")
    if AppleResourceInfo not in target:
        return analysistest.end(env)

    resource_info = target[AppleResourceInfo]
    owner_entries = resource_info.owners.to_list()
    for resource_identity, owner in owner_entries:
        asserts.equals(
            env,
            "tuple",
            type(resource_identity),
            "Expected tuple identity in AppleResourceInfo.owners, got: %r" % (resource_identity,),
        )
        asserts.equals(env, 4, len(resource_identity))
        asserts.equals(env, "bool", type(resource_identity[0]))
        asserts.equals(env, "bool", type(resource_identity[1]))
        asserts.equals(env, "Label", type(resource_identity[2]))
        asserts.equals(env, "string", type(resource_identity[3]))
        asserts.equals(env, "string", type(owner))

    unowned_entries = resource_info.unowned_resources.to_list()
    asserts.equals(env, ctx.attr.expected_unowned_count, len(unowned_entries))

    for short_path_suffix, expected_pair in ctx.attr.expected_owner_entries.items():
        expected_file_owner_suffix, expected_owner_suffix = expected_pair.split("|", 1)
        matched = [
            (resource_identity, owner)
            for resource_identity, owner in owner_entries
            if resource_identity[3].endswith(short_path_suffix)
        ]
        asserts.true(
            env,
            bool(matched),
            "Expected owner entry ending with %r, got: %r" % (short_path_suffix, owner_entries),
        )
        for resource_identity, owner in matched:
            asserts.true(
                env,
                str(resource_identity[2]).endswith(expected_file_owner_suffix),
                "Expected file owner ending with %r, got: %r" % (
                    expected_file_owner_suffix,
                    resource_identity,
                ),
            )
            asserts.true(
                env,
                owner.endswith(expected_owner_suffix),
                "Expected resource owner ending with %r, got: %r" % (expected_owner_suffix, owner),
            )
    return analysistest.end(env)

analysis_resource_owners_identity_test = analysistest.make(
    _analysis_resource_owners_identity_test_impl,
    attrs = {
        "expected_owner_entries": attr.string_dict(
            default = {},
            doc = "Map of short_path suffix to `file_owner_suffix|resource_owner_suffix`.",
        ),
        "expected_unowned_count": attr.int(default = 0),
    },
    doc = "Verifies `AppleResourceInfo.owners` uses zero-`File` 4-tuple identities.",
)
