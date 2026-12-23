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

"""Tests for platform-specific simulator runtime selection."""

import json
import unittest
from unittest import mock

from apple.testing.default_runner import simulator_creator


class SimulatorCreatorTest(unittest.TestCase):
    @mock.patch.object(simulator_creator, "_simctl")
    def test_visionos_selects_xros_runtime(self, simctl):
        simctl.return_value = json.dumps({
            "runtimes": [
                {
                    "identifier": "ios-runtime",
                    "platform": "iOS",
                    "version": "2.0",
                    "isAvailable": True,
                },
                {
                    "identifier": "xros-runtime",
                    "platform": "xrOS",
                    "version": "2.0",
                    "isAvailable": True,
                },
            ],
        })

        runtime = simulator_creator._selected_simulator_runtime(
            "visionos", "2.0", None
        )

        self.assertEqual(runtime.identifier, "xros-runtime")
        self.assertEqual(runtime.platform, "xrOS")
        simctl.assert_called_once_with(["list", "runtimes", "-j"])

    @mock.patch.object(simulator_creator, "_simctl")
    def test_visionos_matches_xros_sdk(self, simctl):
        simctl.side_effect = [
            json.dumps({
                "runtimes": [{
                    "identifier": "xros-runtime",
                    "platform": "xrOS",
                    "version": "2.1",
                    "buildversion": "runtime-build",
                    "isAvailable": True,
                }],
            }),
            json.dumps({
                "xros2.0": {"chosenRuntimeBuild": "runtime-build"},
            }),
        ]

        runtime = simulator_creator._selected_simulator_runtime(
            "visionos", None, "2.0"
        )

        self.assertEqual(runtime.identifier, "xros-runtime")
        self.assertEqual(simctl.call_args_list, [
            mock.call(["list", "runtimes", "-j"]),
            mock.call(["runtime", "match", "list", "-j"]),
        ])

    @mock.patch.object(simulator_creator, "_simctl")
    def test_unavailable_xros_runtime_is_rejected(self, simctl):
        simctl.return_value = json.dumps({
            "runtimes": [{
                "identifier": "xros-runtime",
                "platform": "xrOS",
                "version": "2.0",
                "isAvailable": False,
            }],
        })

        with self.assertRaisesRegex(RuntimeError, "no available xrOS runtimes"):
            simulator_creator._selected_simulator_runtime(
                "visionos", "2.0", None
            )


if __name__ == "__main__":
    unittest.main()
