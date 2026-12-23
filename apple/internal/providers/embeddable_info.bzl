# Copyright 2021 The Bazel Authors. All rights reserved.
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

"""AppleEmbeddableInfo provider implementation for embeddable bundles propagation."""

visibility("@build_bazel_rules_apple//apple/internal/...")

AppleEmbeddableInfo = provider(
    doc = """
Internal provider used to propagate the different embeddable bundles that a
top-level bundling rule will need to package. For non Apple targets (e.g.
objc_library) this provider is propagated with by the embeddable_info_aspect.

Do not depend on this provider for non Apple rules.
""",
    fields = {
        "app_clips": """
A depset with the zipped archives of bundles that need to be expanded into the
AppClips section of the packaging bundle.""",
        "extensions": """
A depset with the zipped archives of bundles that need to be expanded into the
Extensions section of the packaging bundle.""",
        "frameworks": """
A depset with the zipped archives of bundles that need to be expanded into the
Frameworks section of the packaging bundle.""",
        "framework_bundle_names": """
A depset of canonical `<bundle_name><bundle_extension>` strings (for example, `Foo.framework`)
for framework bundles propagated for embedding, independent of code-signing status.""",
        "framework_bundle_symlinks": """
A depset of structs (`bundle_basename`, `link_source`, `link_destination`,
`overwrite_file_at_destination`) describing bundle-relative symlinks inside embedded framework
bundles (such as macOS versioned framework symlinks) that must be propagated to tree-artifact
parent dossiers.""",
        "plugins": """
A depset with the zipped archives of bundles that need to be expanded into the
PlugIns section of the packaging bundle.""",
        "signed_frameworks": """
A depset of strings referencing frameworks that have already been codesigned.""",
        "watch_bundles": """
A depset with the zipped archives of bundles that need to be expanded into the Watch section of
the packaging bundle. Only applicable for iOS applications.""",
        "xpc_services": """
A depset with the zipped archives of bundles that need to be expanded into the XPCServices section
of the packaging bundle. Only applicable for macOS applications.""",
    },
)
