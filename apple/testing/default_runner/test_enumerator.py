#!/usr/bin/python3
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

"""Enumerates the enabled tests in an xctestrun file for an Xcode destination.

Writes the selected "Class/method" test identifiers (one per line, target name
prefix stripped) to the output file, applying the optional shard selection.
Whole test classes are assigned to the shard with the fewest tests so far, so a
class is never split across shards and per-class setup is paid once. Tests
excluded by the filter sections in the xctestrun file (i.e. the user-provided
test filter) are dropped.
"""

import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from typing import Iterator, List, Optional, Tuple


class EnumerationError(Exception):
    """Raised when Xcode's test enumeration output cannot be used."""


def _iter_test_identifiers(
    nodes: List[dict], parent_path: Tuple[str, ...] = ()
) -> Iterator[str]:
    for node in nodes:
        # Xcode marks filter-excluded tests and their suites "disabled" instead
        # of omitting them.
        if node.get("disabled", False):
            continue
        name = node["name"]
        if not isinstance(name, str) or not name:
            raise EnumerationError(f"Invalid test identifier component: {name!r}")
        path = (*parent_path, name)
        if node["kind"] == "test":
            yield "/".join(path)
        else:
            yield from _iter_test_identifiers(node.get("children", []), path)


def _read_test_identifiers(path: Path) -> List[str]:
    """Returns sorted, unique identifiers for enabled test functions.

    The order is canonical (sorted) rather than xcodebuild's output order.
    """
    with path.open(encoding="utf-8") as output:
        try:
            enumeration = json.load(output)
        except json.JSONDecodeError as error:
            raise EnumerationError(
                f"Invalid test enumeration output: {error}"
            ) from error

    # Xcode can report enumeration errors in the JSON and still exit successfully.
    errors = enumeration["errors"]
    if errors:
        raise EnumerationError(
            f"Xcode reported test enumeration errors: {json.dumps(errors)}"
        )

    identifiers = set()
    for test_plan in enumeration["values"]:
        # Test identifiers start with the target name.
        identifiers.update(_iter_test_identifiers(test_plan.get("children", [])))

    if not identifiers:
        raise EnumerationError("Xcode did not enumerate any runnable tests")

    return sorted(identifiers)


def _slice_shard(identifiers: List[str], index: int, total: int) -> List[str]:
    """Returns the identifiers assigned to the given shard.

    Whole classes are assigned to the shard with the fewest tests so far, so a
    class is never split across shards: per-class setup is paid once, in the
    single shard that owns the class. Splitting classes across shards would make
    every shard pay per-class setup for nearly every class, and shard times
    approach the unsharded wall.
    """
    classes = {}
    for identifier in identifiers:
        classes.setdefault(identifier.partition("/")[0], []).append(identifier)
    shard_classes = [[] for _ in range(total)]
    shard_sizes = [0] * total
    for class_name, members in classes.items():
        shard = min(range(total), key=lambda shard: (shard_sizes[shard], shard))
        shard_classes[shard].append(class_name)
        shard_sizes[shard] += len(members)
    return [
        identifier
        for class_name in shard_classes[index]
        for identifier in classes[class_name]
    ]


def _strip_target_prefix(identifier: str) -> str:
    """Drops the target name prefix: "Target/Class/method" -> "Class/method"."""
    if "/" not in identifier:
        return identifier
    return identifier.partition("/")[2]


def _enumerate_tests(xctestrun: Path, destination: str) -> List[str]:
    # Xcode writes logs and a transient result bundle during enumeration.
    # Store them in the temporary directory so they are cleaned up on exit.
    with tempfile.TemporaryDirectory(prefix="test_enumerator.") as directory:
        work_directory = Path(directory)
        enumeration_path = work_directory / "enumeration.json"
        subprocess.run(
            [
                "xcrun",
                "xcodebuild",
                "test-without-building",
                "-xctestrun",
                str(xctestrun),
                # Xcode requires a concrete destination for enumeration.
                "-destination",
                destination,
                "-derivedDataPath",
                str(work_directory / "DerivedData"),
                "-enumerate-tests",
                "-test-enumeration-style",
                "hierarchical",
                "-test-enumeration-format",
                "json",
                "-test-enumeration-output-path",
                str(enumeration_path),
            ],
            check=True,
        )
        return _read_test_identifiers(enumeration_path)


def _write_identifiers(
    xctestrun: Path,
    destination: str,
    shard_index: Optional[int],
    shard_total: Optional[int],
    output: Path,
) -> None:
    """Enumerates the enabled tests and writes the selected ones to output.

    The shard selection is only applied when a shard index is given.
    """
    identifiers = _enumerate_tests(xctestrun, destination)
    identifiers = [_strip_target_prefix(identifier) for identifier in identifiers]
    if shard_index is not None:
        identifiers = _slice_shard(identifiers, shard_index, shard_total)
    output.write_text(
        "".join(f"{identifier}\n" for identifier in identifiers),
        encoding="utf-8",
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--xctestrun",
        required=True,
        type=Path,
        help="Path to the xctestrun file enumerating tests from.",
    )
    parser.add_argument(
        "--destination",
        required=True,
        help="Xcode destination to enumerate tests for (e.g. id=<simulator UDID>).",
    )
    parser.add_argument(
        "--output",
        required=True,
        type=Path,
        help="Path to write the selected test identifiers to, one per line.",
    )
    parser.add_argument(
        "--shard-index",
        type=int,
        help="Index of the shard to select tests for. Must be used with "
        "--shard-total.",
    )
    parser.add_argument(
        "--shard-total",
        type=int,
        help="Total number of shards to distribute tests across. Must be used "
        "with --shard-index.",
    )
    args = parser.parse_args()

    if (args.shard_index is None) != (args.shard_total is None):
        parser.error("--shard-index and --shard-total must be used together")
    if args.shard_index is not None:
        if args.shard_index < 0:
            parser.error("--shard-index must be non-negative")
        if args.shard_total < 1:
            parser.error("--shard-total must be positive")
        if args.shard_index >= args.shard_total:
            parser.error("--shard-index must be smaller than --shard-total")

    try:
        _write_identifiers(
            args.xctestrun,
            args.destination,
            args.shard_index,
            args.shard_total,
            args.output,
        )
    except subprocess.CalledProcessError as error:
        print(f"error: xcodebuild exited with status {error.returncode}", file=sys.stderr)
        return 1
    # KeyError covers malformed Xcode output (missing entries); OSError covers
    # unreachable paths. Everything else is a bug and must not be swallowed.
    except (EnumerationError, KeyError, OSError) as error:
        print(f"error: could not enumerate tests: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
