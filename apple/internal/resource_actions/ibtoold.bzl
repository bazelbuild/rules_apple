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

"""Shared execution helpers for `ibtoold`-backed resource actions (`ibtool`, `actool`)."""

load(
    "@build_bazel_rules_apple//apple/internal:shared_environment.bzl",
    "shared_environment",
)
load(
    "@build_bazel_rules_apple//apple/internal/utils:xctoolrunner.bzl",
    xctoolrunner_support = "xctoolrunner",
)

visibility("private")

# Minimum Xcode version where `ibtool` and `actool` no longer require CoreSimulator (`ibtool`
# compiles UIKit documents via in-process toolchain mode and `actool` compiles non-macOS asset
# catalogs via the bundled Lightweight Asset Runtime `AssetCatalogAgent-AssetRuntime`) and can run
# sandboxed when `ibtoold` pooling is disabled via `IBToolNeverDeque`.
_MIN_SANDBOXED_XCODE_VERSION = apple_common.dotted_version("27.0")

# Environment for sandboxed `ibtoold`-backed actions. `IBToolNeverDeque=1` prevents `IBCLIClient`
# (`ibtool` and `actool`) from dequeuing or daemonizing a pooled `ibtoold` via per-user POSIX
# shared memory, which would otherwise fail with Seatbelt denials across distinct per-action macOS
# sandboxes.
_SANDBOXED_ENV = shared_environment.default_env | {
    "IBToolNeverDeque": "1",
}

def _can_run_sandboxed(*, xcode_version_config):
    """Returns whether `ibtoold`-backed actions can run sandboxed for the given Xcode config."""
    return xcode_version_config.xcode_version() >= _MIN_SANDBOXED_XCODE_VERSION

def _action_env_and_execution_requirements(*, sandboxed = None, xcode_version_config = None):
    """Returns `(env, execution_requirements)` for `ibtoold`-backed actions.

    Exactly one of `sandboxed` or `xcode_version_config` must be provided. Callers that already
    computed `sandboxed` via `can_run_sandboxed` (for example, to pass into `path_arg` or
    `path_format`) can pass `sandboxed` directly; callers that only need the action environment and
    execution requirements can pass `xcode_version_config` directly.

    Args:
      sandboxed: Optional boolean indicating whether the action can run sandboxed. Mutually
        exclusive with `xcode_version_config`.
      xcode_version_config: Optional `XcodeVersionInfo` provider used to determine whether the
        action can run sandboxed. Mutually exclusive with `sandboxed`.

    Returns:
      A `(env, execution_requirements)` tuple for `apple_support.run`. `execution_requirements` is
      always a fresh mutable dictionary.
    """
    if sandboxed != None and xcode_version_config != None:
        fail("Can't specify both 'sandboxed' and 'xcode_version_config'.")
    if sandboxed == None and xcode_version_config == None:
        fail("Must specify one of 'sandboxed' or 'xcode_version_config'.")
    if sandboxed == None:
        sandboxed = _can_run_sandboxed(xcode_version_config = xcode_version_config)
    if sandboxed:
        return (_SANDBOXED_ENV, {})
    return (shared_environment.default_env, {"no-sandbox": "1"})

def _path_arg(path, *, sandboxed):
    """Returns `path`, prefixed with `[ABSOLUTE]` when `ibtoold` daemon pooling may be active.

    When `sandboxed` is True (Xcode 27.0+), `IBToolNeverDeque=1` disables `ibtoold` daemon pooling
    so `ibtool` and `actool` exec `ibtoold` directly in the action's working directory and can
    consume relative paths reliably without expanding them to full workspace paths. When
    `sandboxed` is False, pooled `ibtoold` daemons can retain a stale or deleted working directory
    across invocations, so paths must still be expanded via `[ABSOLUTE]`.
    """
    return path if sandboxed else xctoolrunner_support.prefixed_path(path)

def _path_format(*, sandboxed):
    """Returns a `format_each` pattern for `Args.add_all` on `ibtoold` path arguments."""
    return None if sandboxed else xctoolrunner_support.prefixed_path("%s")

ibtoold = struct(
    action_env_and_execution_requirements = _action_env_and_execution_requirements,
    can_run_sandboxed = _can_run_sandboxed,
    path_arg = _path_arg,
    path_format = _path_format,
)
