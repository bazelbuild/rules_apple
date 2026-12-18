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

"""Lists, and optionally deletes, the simulators created by the test runners.

Reused simulators are never deleted by the test runners, so the ones for device
types, OS versions or slim configurations that are no longer tested stay around
until they are deleted by hand, which is what this is for.
"""

import argparse
import json
import subprocess
from typing import Dict, List

_PREFIX = "BAZEL_TEST_"
_SLIM_PREFIX = "BAZEL_TEST_SLIM"


def _simctl(extra_args: List[str]) -> str:
    return subprocess.check_output(["xcrun", "simctl", *extra_args], text=True)


def _matching_devices(
    devices_by_runtime: Dict[str, List[dict]], kind: str, include_booted: bool
) -> List[dict]:
    matches = []
    for runtime, devices in sorted(devices_by_runtime.items()):
        for device in devices:
            name = device["name"]
            if not name.startswith(_PREFIX):
                continue
            is_slim = name.startswith(_SLIM_PREFIX)
            if (kind == "slim" and not is_slim) or (kind == "stock" and is_slim):
                continue
            if device["state"].lower() == "booted" and not include_booted:
                continue
            matches.append({**device, "runtime": runtime.split(".")[-1]})
    return matches


def _main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--kind",
        choices=["all", "slim", "stock"],
        default="all",
        help="Which of the simulators created by the test runners to match; default is all",
    )
    parser.add_argument(
        "--include-booted",
        action="store_true",
        help="Also match booted simulators, which tests may be running on",
    )
    parser.add_argument(
        "--delete",
        action="store_true",
        help="Delete the matching simulators instead of only listing them",
    )
    args = parser.parse_args()

    devices = _matching_devices(
        json.loads(_simctl(["list", "devices", "-j"]))["devices"],
        args.kind,
        args.include_booted,
    )
    for device in devices:
        action = "Deleting" if args.delete else "Would delete"
        print(
            f"{action} '{device['name']}' ({device['udid']}, "
            f"{device['runtime']}, {device['state']})"
        )
        if args.delete:
            _simctl(["delete", device["udid"]])
    if not devices:
        print("No matching simulators")
    elif not args.delete:
        print("Pass --delete to delete them")


if __name__ == "__main__":
    _main()
