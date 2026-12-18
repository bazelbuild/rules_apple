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

"""Minimal wrapper rule for an unloaded framework omitting AppleFrameworkBundleInfo."""

load(
    "@build_bazel_rules_apple//apple:providers.bzl",
    "AppleBundleInfo",
    "AppleResourceInfo",
    "AppleUnloadedFrameworkInfo",
)

visibility("//test/starlark_tests/...")

def _minimal_unloaded_framework_wrapper_impl(ctx):
    target = ctx.attr.target
    providers = [
        DefaultInfo(files = target[DefaultInfo].files),
    ]
    if AppleBundleInfo in target:
        providers.append(target[AppleBundleInfo])
    if AppleResourceInfo in target:
        providers.append(target[AppleResourceInfo])
    if AppleUnloadedFrameworkInfo in target:
        providers.append(target[AppleUnloadedFrameworkInfo])
    if OutputGroupInfo in target:
        providers.append(target[OutputGroupInfo])
    return providers

minimal_unloaded_framework_wrapper = rule(
    implementation = _minimal_unloaded_framework_wrapper_impl,
    attrs = {
        "target": attr.label(
            mandatory = True,
            doc = "The unloaded framework target to wrap.",
        ),
    },
    doc = """
Wraps an `ios_framework(requires_manual_loading = True)` target, forwarding `DefaultInfo`,
`AppleBundleInfo`, `AppleResourceInfo`, `AppleUnloadedFrameworkInfo`, and `OutputGroupInfo`,
while intentionally omitting `AppleFrameworkBundleInfo`.

This mimics an external wrapper rule that follows the `AppleUnloadedFrameworkInfo` provider doc
without forwarding `AppleFrameworkBundleInfo`.
""",
)
