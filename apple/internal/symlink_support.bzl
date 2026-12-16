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

"""Support for declarative bundle symlink generation in rules."""

load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)

visibility([
    "@build_bazel_rules_apple//apple/...",
    "@build_bazel_rules_apple//test/...",
])

def _relative_destination(*, link_source, target_path):
    """Computes the shortest relative symlink destination from `link_source` to `target_path`.

    Both `link_source` and `target_path` must be normalized relative paths rooted at the same
    directory (for example, both relative to the bundle root).

    Args:
      link_source: Normalized relative path where the symlink will be created.
      target_path: Normalized relative path of the target entry.

    Returns:
      The shortest relative symlink destination string from `link_source`'s parent directory to
      `target_path`.
    """
    source_parts = [p for p in link_source.split("/") if p]
    target_parts = [p for p in target_path.split("/") if p]
    source_dir_parts = source_parts[:-1]

    max_common = min(len(source_dir_parts), max(0, len(target_parts) - 1))
    common = 0
    for idx in range(max_common):
        if source_dir_parts[idx] != target_parts[idx]:
            break
        common = idx + 1

    parent_hops = [".."] * (len(source_dir_parts) - common)
    return "/".join(parent_hops + target_parts[common:])

def _macos_framework_versioned_symlinks(*, bundle_path, control_files, control_zips):
    """Returns canonical macOS versioned framework symlinks for entries under `Versions/A/`.

    Follows Apple's versioned framework layout:
      - `Versions/Current -> A`
      - `<entry> -> Versions/Current/<entry>` for every top-level entry under `Versions/A/`
        (excluding `Versions` and `_CodeSignature`).

    Args:
      bundle_path: Archive-relative path to the `.framework` root (or `""` for tree-artifact
          outputs).
      control_files: List of `struct(src, dest)` file merge entries.
      control_zips: List of `struct(src, dest)` zip merge entries.

    Returns:
      A `struct` with:
        - `control_symlinks`: List of `struct(link_source, link_destination,
          overwrite_file_at_destination)` entries prefixed with `bundle_path`.
        - `bundle_relative_symlinks`: Same entries with `link_source` relative to the framework
          root.
    """
    versions_a_dir = paths.normalize(paths.join(bundle_path, "Versions/A"))
    versions_a_prefix = versions_a_dir + "/"
    top_level_entries = {}

    for entry in control_files + control_zips:
        dest = paths.normalize(entry.dest)
        if dest == versions_a_dir:
            fail(
                "Internal Error: macOS framework cannot merge a directory or archive directly " +
                "into '%s' (%s) because top-level versioned symlinks cannot be statically " +
                "inferred; merge into a named subdirectory under '%s' instead." %
                (versions_a_dir, entry.src, versions_a_prefix),
            )
        if not dest.startswith(versions_a_prefix):
            continue
        rel = dest[len(versions_a_prefix):]
        if not rel:
            continue
        top_entry = rel.split("/")[0]
        if top_entry and top_entry != "Versions" and top_entry != "_CodeSignature":
            top_level_entries[top_entry] = True

    bundle_relative_symlinks = []
    if top_level_entries:
        bundle_relative_symlinks.append(struct(
            link_source = "Versions/Current",
            link_destination = "A",
            overwrite_file_at_destination = False,
        ))
        for top_entry in sorted(top_level_entries.keys()):
            bundle_relative_symlinks.append(struct(
                link_source = top_entry,
                link_destination = "Versions/Current/" + top_entry,
                overwrite_file_at_destination = False,
            ))

    control_symlinks = [
        struct(
            link_source = paths.join(bundle_path, symlink.link_source),
            link_destination = symlink.link_destination,
            overwrite_file_at_destination = symlink.overwrite_file_at_destination,
        )
        for symlink in bundle_relative_symlinks
    ]

    return struct(
        bundle_relative_symlinks = bundle_relative_symlinks,
        control_symlinks = control_symlinks,
    )

symlink_support = struct(
    macos_framework_versioned_symlinks = _macos_framework_versioned_symlinks,
    relative_destination = _relative_destination,
)
