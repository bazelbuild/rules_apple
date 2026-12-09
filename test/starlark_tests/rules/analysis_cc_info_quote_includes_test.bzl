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

"""Analysis test for verifying that CcInfo headers can be included via its quote includes."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:unittest.bzl",
    "unittest",
)
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")
load(
    "//test/starlark_tests/rules:analysis_provider_test.bzl",
    "make_provider_test_rule",
)

visibility("//test/starlark_tests/...")

def _assert_headers_includable(ctx, env, compilation_context):
    """Asserts that each expected include path resolves to a header via a quote include."""
    header_paths = {hdr.path: None for hdr in compilation_context.headers.to_list()}
    quote_includes = compilation_context.quote_includes.to_list()
    for include_path in ctx.attr.expected_include_paths:
        if not [
            quote_include
            for quote_include in quote_includes
            if paths.join(quote_include, include_path) in header_paths
        ]:
            unittest.fail(
                env,
                "Expected '{}' to resolve to a header via a quote include.\nQuote includes: {}\nHeaders: {}".format(
                    include_path,
                    quote_includes,
                    header_paths.keys(),
                ),
            )

analysis_cc_info_quote_includes_test = make_provider_test_rule(
    provider = CcInfo,
    provider_fn = lambda _ctx, cc_info: cc_info.compilation_context,
    assertion_fn = _assert_headers_includable,
    attrs = {
        "expected_include_paths": attr.string_list(
            mandatory = True,
            doc = """
A list of paths that `#include "<path>"` should resolve to a header in the CcInfo compilation
context, relative to one of its quote include directories.""",
        ),
    },
)
