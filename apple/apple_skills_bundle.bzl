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

"""Rule for App Intents skills bundles."""

load(
    "@build_bazel_rules_apple//apple/internal/resource_rules:apple_skills_bundle.bzl",
    _apple_skills_bundle = "apple_skills_bundle",
)

visibility("public")

apple_skills_bundle = _apple_skills_bundle
