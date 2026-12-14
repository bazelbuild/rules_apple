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

"""Tests for the slim simulator support of simulator_creator."""

import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

from apple.testing.default_runner import simulator_creator

_RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-18-0"
_UDID = "11111111-2222-3333-4444-555555555555"


class _FakeSimulators:
    """Fakes `xcrun simctl` and `simslim`, recording how they are called."""

    def __init__(self, devices=None, verify=(0,), on=0, doctor=0):
        self.devices = list(devices or [])
        self.simctl_calls = []
        self.simslim_calls = []
        self._verify = list(verify)
        self._on = on
        self._doctor = doctor

    def simctl(self, args):
        self.simctl_calls.append(args)
        if args[:2] == ["list", "runtimes"]:
            return json.dumps({"runtimes": [{
                "identifier": _RUNTIME,
                "platform": "iOS",
                "isAvailable": True,
                "version": "18.0",
                "buildversion": "22A000",
            }]})
        if args[:2] == ["list", "devices"]:
            return json.dumps({"devices": {_RUNTIME: self.devices}})
        if args[0] == "create":
            self.devices.append(
                {"name": args[1], "udid": _UDID, "state": "Shutdown"}
            )
            return _UDID + "\n"
        return ""

    def simslim(self, binary, args, quiet=False):
        self.simslim_calls.append(args)
        if args[0] == "verify":
            # The last result repeats.
            return self._verify.pop(0) if len(self._verify) > 1 else self._verify[0]
        return {"on": self._on, "doctor": self._doctor}[args[0]]

    def simslim_commands(self):
        return [args[0] for args in self.simslim_calls]


class SimulatorCreatorSlimTest(unittest.TestCase):

    def setUp(self):
        super().setUp()
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.simslim_binary = os.path.join(self._tmp.name, "simslim")
        with open(self.simslim_binary, "w") as binary:
            binary.write("#!/bin/bash\n")
        os.chmod(self.simslim_binary, 0o755)

    def _run(self, fake, args, env=None, found_simslim="/host/simslim"):
        """Runs the creator, returns its exit code, stdout and stderr."""
        stdout, stderr = io.StringIO(), io.StringIO()
        argv = ["simulator_creator", "--device-type", "iPhone 16", "--os-version", "18.0"]
        patches = [
            mock.patch.object(sys, "argv", argv + args),
            mock.patch.dict(os.environ, env or {}, clear=True),
            mock.patch.object(simulator_creator, "_simctl", fake.simctl),
            mock.patch.object(simulator_creator, "_run_simslim", fake.simslim),
            mock.patch.object(
                simulator_creator, "_find_simslim", return_value=found_simslim
            ),
            mock.patch.object(simulator_creator, "_device_lock", contextlib.nullcontext),
            mock.patch.object(simulator_creator.time, "sleep"),
            contextlib.redirect_stdout(stdout),
            contextlib.redirect_stderr(stderr),
        ]
        exit_code = 0
        with contextlib.ExitStack() as stack:
            for patch in patches:
                stack.enter_context(patch)
            try:
                simulator_creator._main()
            except SystemExit as e:
                exit_code = e.code
        return exit_code, stdout.getvalue(), stderr.getvalue()

    def _device_names(self, fake):
        return [device["name"] for device in fake.devices]

    def test_stock_by_default(self):
        fake = _FakeSimulators()
        exit_code, stdout, _ = self._run(fake, [])
        self.assertEqual(exit_code, 0)
        self.assertEqual(stdout, _UDID + "\n")
        self.assertEqual(self._device_names(fake), ["BAZEL_TEST_iPhone 16_18.0"])
        self.assertEqual(fake.simslim_calls, [])

    def test_new_simulator_is_slimmed_before_it_boots(self):
        fake = _FakeSimulators()
        exit_code, stdout, _ = self._run(fake, ["--slim"])
        self.assertEqual(exit_code, 0)
        self.assertEqual(stdout, _UDID + "\n")
        self.assertEqual(self._device_names(fake), ["BAZEL_TEST_SLIM_iPhone 16_18.0"])
        self.assertEqual(fake.simslim_calls, [["on", _UDID], ["verify", _UDID]])
        commands = [args[0] for args in fake.simctl_calls]
        self.assertLess(commands.index("create"), commands.index("bootstatus"))

    def test_env_enables_slim(self):
        fake = _FakeSimulators()
        self._run(fake, [], env={
            "SIMULATOR_SLIM": "1",
            "SIMULATOR_SLIM_EXCEPT": "store, icloud",
            "SIMSLIM_BINARY": self.simslim_binary,
        })
        self.assertEqual(
            self._device_names(fake), ["BAZEL_TEST_SLIM+icloud+store_iPhone 16_18.0"]
        )
        self.assertEqual(
            fake.simslim_calls[-1], ["verify", _UDID, "--except", "icloud,store"]
        )

    def test_stock_simulator_is_not_reused_as_slim(self):
        fake = _FakeSimulators(devices=[
            {"name": "BAZEL_TEST_iPhone 16_18.0", "udid": "STOCK", "state": "Booted"},
        ])
        _, stdout, _ = self._run(fake, ["--slim"])
        self.assertEqual(stdout, _UDID + "\n")
        self.assertEqual(len(fake.devices), 2)

    def test_reused_slim_simulator_is_only_verified(self):
        fake = _FakeSimulators(devices=[
            {"name": "BAZEL_TEST_SLIM_iPhone 16_18.0", "udid": _UDID, "state": "Booted"},
        ])
        exit_code, _, _ = self._run(fake, ["--slim"])
        self.assertEqual(exit_code, 0)
        self.assertEqual(fake.simslim_calls, [["verify", _UDID]])

    def test_reused_simulator_that_drifted_is_slimmed_without_reboot(self):
        fake = _FakeSimulators(
            devices=[{
                "name": "BAZEL_TEST_SLIM_iPhone 16_18.0",
                "udid": _UDID,
                "state": "Shutdown",
            }],
            verify=(1,),
        )
        exit_code, _, _ = self._run(fake, ["--slim", "--slim-strict"])
        self.assertEqual(exit_code, 0)
        self.assertEqual(
            fake.simslim_calls, [["verify", _UDID], ["on", _UDID, "--no-reboot"]]
        )

    def test_profile_is_part_of_the_name(self):
        names = []
        for content in ('{"except": ["store"]}', '{"except": ["search"]}'):
            profile = os.path.join(self._tmp.name, "profile.json")
            with open(profile, "w") as f:
                f.write(content)
            fake = _FakeSimulators()
            self._run(fake, ["--slim", "--slim-profile", profile])
            self.assertEqual(
                fake.simslim_calls[-1], ["verify", _UDID, "--profile", profile]
            )
            names.extend(self._device_names(fake))
        self.assertRegex(names[0], r"^BAZEL_TEST_SLIM-[0-9a-f]{8}_iPhone 16_18\.0$")
        self.assertNotEqual(names[0], names[1])

    def test_profile_and_except_are_exclusive(self):
        fake = _FakeSimulators()
        exit_code, _, stderr = self._run(
            fake, ["--slim", "--slim-profile", "p.json", "--slim-except", "store"]
        )
        self.assertEqual(exit_code, 2)
        self.assertIn("can't be combined", stderr)
        self.assertEqual(fake.devices, [])

    def test_missing_simslim_warns(self):
        fake = _FakeSimulators()
        exit_code, stdout, stderr = self._run(fake, ["--slim"], found_simslim=None)
        self.assertEqual(exit_code, 0)
        self.assertEqual(stdout, _UDID + "\n")
        self.assertIn("warning: a slim simulator was requested", stderr)
        self.assertEqual(fake.simslim_calls, [])

    def test_missing_simslim_fails_when_strict(self):
        fake = _FakeSimulators()
        exit_code, stdout, stderr = self._run(
            fake, ["--slim", "--slim-strict", "--no-reuse-simulator"], found_simslim=None
        )
        self.assertEqual(exit_code, 1)
        self.assertEqual(stdout, "")
        self.assertIn("error: a slim simulator was requested", stderr)
        # The simulator that was created for this run doesn't leak.
        self.assertIn(["delete", _UDID], fake.simctl_calls)

    def test_strict_env(self):
        fake = _FakeSimulators()
        exit_code, _, _ = self._run(
            fake,
            [],
            env={"SIMULATOR_SLIM": "1", "SIMULATOR_SLIM_STRICT": "1"},
            found_simslim=None,
        )
        self.assertEqual(exit_code, 1)
        # Reused simulators are left for the next run.
        self.assertNotIn(["delete", _UDID], fake.simctl_calls)

    def test_failing_simslim_warns_or_fails(self):
        for strict, expected_exit_code in (("--no-slim-strict", 0), ("--slim-strict", 1)):
            fake = _FakeSimulators(verify=(1,), on=3)
            exit_code, _, stderr = self._run(fake, ["--slim", strict])
            self.assertEqual(exit_code, expected_exit_code)
            self.assertIn("'simslim on' exited with 3", stderr)

    def test_required_features(self):
        fake = _FakeSimulators()
        exit_code, _, _ = self._run(fake, ["--slim", "--slim-requires", "push,storekit"])
        self.assertEqual(exit_code, 0)
        self.assertEqual(
            fake.simslim_calls[-1], ["doctor", _UDID, "--requires", "push,storekit"]
        )

    def test_broken_required_features_fail_even_if_not_strict(self):
        fake = _FakeSimulators(doctor=1)
        exit_code, stdout, stderr = self._run(
            fake, ["--slim", "--no-slim-strict", "--slim-requires", "push"]
        )
        self.assertEqual(exit_code, 1)
        self.assertEqual(stdout, "")
        self.assertIn("required features (push)", stderr)

    def test_required_features_are_not_checked_on_a_stock_simulator(self):
        fake = _FakeSimulators()
        exit_code, _, _ = self._run(
            fake, ["--slim", "--slim-requires", "push"], found_simslim=None
        )
        self.assertEqual(exit_code, 0)
        self.assertEqual(fake.simslim_calls, [])

    def test_simslim_that_cant_be_executed_is_a_failure(self):
        # No shebang nor a binary format the kernel knows about.
        with open(self.simslim_binary, "w") as binary:
            binary.write("not a program")
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            exit_code = simulator_creator._run_simslim(self.simslim_binary, ["verify"])
        self.assertEqual(exit_code, 127)
        self.assertIn("Unable to run", stderr.getvalue())

    def test_simslim_binary_must_exist(self):
        fake = _FakeSimulators()
        exit_code, _, stderr = self._run(fake, ["--slim", "--simslim", "/nonexistent"])
        self.assertEqual(exit_code, 2)
        self.assertIn("is not an executable file", stderr)


if __name__ == "__main__":
    unittest.main()
