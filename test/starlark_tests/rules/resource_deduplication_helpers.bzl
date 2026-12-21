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
