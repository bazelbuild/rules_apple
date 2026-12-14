#!/usr/bin/python3
# Copyright 2022 The Bazel Authors. All rights reserved.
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

import argparse
import contextlib
import fcntl
import hashlib
import json
import os
import pwd
import random
import shutil
import string
import subprocess
import sys
import time
from dataclasses import dataclass, field
from typing import Iterator, List, Optional


def _simctl(extra_args: List[str]) -> str:
    return subprocess.check_output(["xcrun", "simctl", *extra_args], text=True)


def _boot_simulator(simulator_id: str) -> None:
    # This private command boots the simulator if it isn't already, and waits
    # for the appropriate amount of time until we can actually run tests
    try:
        output = _simctl(["bootstatus", simulator_id, "-b"])
        print(output, file=sys.stderr)
    except subprocess.CalledProcessError as e:
        exit_code = e.returncode

        # When reusing simulators we may encounter the error:
        # 'Unable to boot device in current state: Booted'.
        #
        # This is because the simulator is already booted, and we can ignore it
        # if we check and the simulator is in fact booted.
        if exit_code == 149:
            devices = json.loads(
                _simctl(["list", "devices", "-j", simulator_id]),
            )["devices"]
            device = next(
                (
                    blob
                    for devices_for_os in devices.values()
                    for blob in devices_for_os
                    if blob["udid"] == simulator_id
                ),
                None
            )
            if device and device["state"].lower() == "booted":
                print(
                    f"Simulator '{device['name']}' ({simulator_id}) is already booted",
                    file=sys.stderr,
                )
                exit_code = 0

        # Both of these errors translate to strange simulator states that may
        # end up causing issues, but attempting to actually use the simulator
        # instead of failing at this point might still succeed
        #
        # 164: EBADDEVICE
        # 165: EBADDEVICESTATE
        if exit_code in (164, 165):
            print(
                f"Ignoring 'simctl bootstatus' exit code {exit_code}",
                file=sys.stderr,
            )
        elif exit_code != 0:
            print(f"'simctl bootstatus' exit code {exit_code}", file=sys.stderr)
            raise

    # Add more arbitrary delay before tests run. Even bootstatus doesn't wait
    # long enough and tests can still fail because the simulator isn't ready
    time.sleep(3)


@dataclass
class _Runtime:
    identifier: str
    platform: str
    version: str


def _selected_simulator_runtime(
    os_version: Optional[str], sdk_version: Optional[str]
) -> _Runtime:
    runtimes = json.loads(_simctl(["list", "runtimes", "-j"]))["runtimes"]
    available_runtimes = [
        runtime
        for runtime in runtimes
        if runtime["platform"] == "iOS" and runtime["isAvailable"]
    ]
    if not available_runtimes:
        raise RuntimeError("no available runtimes found")
    sdk_runtime_match = None
    if sdk_version:
        sdk_name = f"iphoneos{sdk_version}"
        sdk_runtime_matches = json.loads(_simctl(["runtime", "match", "list", "-j"]))
        if sdk_name not in sdk_runtime_matches:
            raise RuntimeError(
                f"no sdk build to runtime mapping found matching {sdk_name}"
            )
        sdk_runtime_match = sdk_runtime_matches[sdk_name]
    for runtime in available_runtimes:
        if os_version and runtime["version"] == os_version:
            return _Runtime(
                identifier=runtime["identifier"],
                platform=runtime["platform"],
                version=runtime["version"],
            )
        elif (
            sdk_runtime_match
            and runtime["buildversion"] == sdk_runtime_match["chosenRuntimeBuild"]
        ):
            return _Runtime(
                identifier=runtime["identifier"],
                platform=runtime["platform"],
                version=runtime["version"],
            )
    if sdk_version:
        # `chosenRuntimeBuild` is a preference and is not guaranteed to be
        # installed. Simulator runtimes can be patched independently from
        # Xcode, which changes their build and patch version while preserving
        # the SDK's OS version.
        for runtime in available_runtimes:
            runtime_version = runtime["version"]
            if runtime_version == sdk_version or runtime_version.startswith(f"{sdk_version}."):
                return _Runtime(
                    identifier=runtime["identifier"],
                    platform=runtime["platform"],
                    version=runtime["version"],
                )
    raise RuntimeError("no matching runtimes found")


class _SlimError(Exception):
    """Raised when a simulator can't be slimmed the way that was asked for."""


@dataclass
class _SlimConfig:
    """How to slim a simulator with https://github.com/MobAI-App/simslim."""

    binary: Optional[str] = None
    profile: Optional[str] = None
    except_categories: List[str] = field(default_factory=list)
    required_features: List[str] = field(default_factory=list)
    strict: bool = False

    def profile_args(self) -> List[str]:
        if self.profile:
            return ["--profile", self.profile]
        if self.except_categories:
            return ["--except", ",".join(self.except_categories)]
        return []

    def variant(self) -> str:
        """A short string that is different for each set of disabled daemons."""
        if self.profile:
            with open(self.profile, "rb") as profile:
                return "-" + hashlib.sha256(profile.read()).hexdigest()[:8]
        return "".join(f"+{category}" for category in self.except_categories)


def _default_device_name(
    device_type: str, os_version: str, slim: Optional[_SlimConfig] = None
) -> str:
    if not slim:
        return f"BAZEL_TEST_{device_type}_{os_version}"
    # The daemons simslim disables are stored in the device and survive
    # reboots, so slim simulators must not share a name (and therefore a reused
    # device) with stock ones, nor with slim ones that keep other daemons.
    return f"BAZEL_TEST_SLIM{slim.variant()}_{device_type}_{os_version}"


def _find_simslim() -> Optional[str]:
    found = shutil.which("simslim")
    if found:
        return found
    # Bazel runs tests with a minimal PATH (and possibly a fake HOME), so also
    # look in the places Homebrew and `go install` put the binary.
    home = pwd.getpwuid(os.getuid()).pw_dir
    for directory in ("/opt/homebrew/bin", "/usr/local/bin", f"{home}/go/bin"):
        candidate = os.path.join(directory, "simslim")
        if os.access(candidate, os.X_OK):
            return candidate
    return None


def _run_simslim(binary: str, args: List[str], quiet: bool = False) -> int:
    # stdout of this script is the simulator UDID, so simslim's output has to
    # go to stderr.
    try:
        return subprocess.run(
            [binary, *args],
            stdout=subprocess.DEVNULL if quiet else sys.stderr,
            stderr=sys.stderr,
            check=False,
        ).returncode
    except OSError as e:
        # Reported like any other failure to slim, instead of as a crash that
        # would leak the simulator that was just created.
        print(f"Unable to run '{binary}': {e}", file=sys.stderr)
        return 127


@contextlib.contextmanager
def _device_lock(device_name: str) -> Iterator[None]:
    """Serializes the tests that share a reused simulator while it is set up.

    Without it, concurrently starting tests would each create and slim their
    own device with the same name.
    """
    # Not the default temporary directory: Bazel gives every test its own.
    digest = hashlib.sha256(device_name.encode()).hexdigest()[:16]
    lock_path = f"/tmp/rules_apple_simulator_{os.getuid()}_{digest}.lock"
    with open(lock_path, "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def _slim_shutdown_simulator(simulator_id: str, slim: _SlimConfig) -> None:
    """Slims a simulator that has never been booted, and boots it.

    On the runtimes that support it simslim configures a shutdown simulator
    before booting it, so the daemons are never started at all. This is much
    cheaper than booting a stock simulator and stopping them afterwards.
    Failures are ignored: `_ensure_slim` runs after the boot and reports them.
    """
    if slim.binary:
        _run_simslim(slim.binary, ["on", simulator_id, *slim.profile_args()])


def _ensure_slim(simulator_id: str, slim: _SlimConfig) -> None:
    """Makes sure that a booted simulator is slim, slimming it if needed."""

    def _fail(message: str) -> bool:
        if slim.strict:
            raise _SlimError(message)
        print(
            f"warning: {message}; continuing with the simulator as is",
            file=sys.stderr,
        )
        return False

    def _slim() -> bool:
        if not slim.binary:
            return _fail(
                "a slim simulator was requested but 'simslim' was not found. "
                "Provide it with the 'simslim' attribute of "
                "'slim_simulator_creator' or SIMSLIM_BINARY, or install it "
                "with 'brew install mobai-app/tap/simslim'"
            )
        profile_args = slim.profile_args()
        # `verify` lists every daemon that drifted, which for a stock device is
        # all of them, so don't forward that.
        verify_args = ["verify", simulator_id, *profile_args]
        if _run_simslim(slim.binary, verify_args, quiet=True) == 0:
            print(f"Simulator {simulator_id} is slim", file=sys.stderr)
            return True
        # Either an existing device that was never slimmed (or erased), or a
        # runtime that can't persist the disabled daemons across boots.
        start = time.monotonic()
        exit_code = _run_simslim(
            slim.binary, ["on", simulator_id, "--no-reboot", *profile_args]
        )
        elapsed = time.monotonic() - start
        if exit_code != 0:
            return _fail(
                f"'simslim on' exited with {exit_code} after {elapsed:.1f}s"
            )
        print(
            f"Slimmed simulator {simulator_id} in {elapsed:.1f}s", file=sys.stderr
        )
        return True

    if _slim() and slim.required_features:
        # Not subject to `strict`: these are features the tests were declared
        # to need, so running them without is only a slower way of failing.
        requires = ",".join(slim.required_features)
        doctor_args = ["doctor", simulator_id, "--requires", requires]
        if _run_simslim(slim.binary, doctor_args) != 0:
            raise _SlimError(
                f"the slim simulator doesn't provide the required features "
                f"({requires}); leave the categories they need enabled"
            )


def _create_and_boot_simulator(
    device_name: str,
    device_type: str,
    runtime_identifier: str,
    reuse_simulator: bool,
    slim: Optional[_SlimConfig] = None,
) -> str:
    devices = json.loads(_simctl(["list", "devices", "-j"]))["devices"]
    existing_device = None

    if reuse_simulator:
        devices_for_os = devices.get(runtime_identifier) or []
        existing_device = next(
            (blob for blob in devices_for_os if blob["name"] == device_name), None
        )

    if existing_device:
        simulator_id = existing_device["udid"]
        name = existing_device["name"]
        # If the device is already booted assume that it was created with this
        # script and bootstatus has already waited for it to be in a good state
        # once
        state = existing_device["state"].lower()
        print(f"Existing simulator '{name}' ({simulator_id}) state is: {state}", file=sys.stderr)
        if state != "booted":
            _boot_simulator(simulator_id)
    else:
        if not reuse_simulator:
            # Simulator reuse is based on device name, therefore we must generate a unique name to
            # prevent unintended reuse.
            device_name_suffix = ''.join(random.choices(string.ascii_letters + string.digits, k=8))
            device_name += f"_{device_name_suffix}"

        simulator_id = _simctl(
            ["create", device_name, device_type, runtime_identifier]
        ).strip()
        print(f"Created new simulator '{device_name}' ({simulator_id})", file=sys.stderr)
        if slim:
            _slim_shutdown_simulator(simulator_id, slim)
        _boot_simulator(simulator_id)

    return simulator_id.strip()


class Namespace(argparse.Namespace):
    os_version: Optional[str]
    sdk_version: Optional[str]
    device_type: Optional[str]
    simulator_name: Optional[str]
    reuse_simulator: bool
    slim: Optional[bool]
    simslim: Optional[str]
    slim_profile: Optional[str]
    slim_except: Optional[str]
    slim_requires: Optional[str]
    slim_strict: Optional[bool]


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--os-version",
        required=False,
        default=None,
        help="The OS version to run the tests on, ex: 12.1",
    )
    parser.add_argument(
        "--sdk-version",
        required=False,
        default=None,
        help="The SDK version the tests were built for, ex: 12.1",
    )
    parser.add_argument(
        "--device-type",
        required=False,
        default=None,
        help="The iOS device to run the tests on, ex: iPhone 15",
    )
    parser.add_argument(
        "--name",
        required=False,
        default=None,
        help="The name to use for the device; default is 'BAZEL_TEST_[device_type]_[os_version]'",
    )
    parser.add_argument(
        "--reuse-simulator",
        action=argparse.BooleanOptionalAction,
        default=None,
        help="Toggle simulator reuse; default is True",
    )
    parser.add_argument(
        "--slim",
        action=argparse.BooleanOptionalAction,
        default=None,
        help="Disable the background daemons of the simulator that tests don't need with simslim; default is False",
    )
    parser.add_argument(
        "--simslim",
        required=False,
        default=None,
        help="The simslim binary to use; default is the one installed on the machine",
    )
    parser.add_argument(
        "--slim-profile",
        required=False,
        default=None,
        help="A simslim profile file with the categories and daemons to leave enabled",
    )
    parser.add_argument(
        "--slim-except",
        required=False,
        default=None,
        help="Comma-separated simslim categories to leave enabled, ex: store,icloud",
    )
    parser.add_argument(
        "--slim-requires",
        required=False,
        default=None,
        help="Comma-separated `simslim doctor` features that must work in the slim simulator, ex: push,storekit",
    )
    parser.add_argument(
        "--slim-strict",
        action=argparse.BooleanOptionalAction,
        default=None,
        help="Fail instead of using a stock simulator when it can't be slimmed; default is False",
    )
    return parser


def _split(value: Optional[str]) -> List[str]:
    return sorted({item.strip() for item in (value or "").split(",") if item.strip()})


def _env_flag(name: str) -> bool:
    return os.getenv(name, default="").lower() in ("1", "true")


def _slim_config(
    parser: argparse.ArgumentParser, args: Namespace
) -> Optional[_SlimConfig]:
    slim = args.slim if args.slim is not None else _env_flag("SIMULATOR_SLIM")
    if not slim:
        return None

    except_categories = _split(
        args.slim_except or os.getenv("SIMULATOR_SLIM_EXCEPT")
    )
    if args.slim_profile and except_categories:
        parser.error("A slim profile can't be combined with categories to leave enabled")

    binary = args.simslim or os.getenv("SIMSLIM_BINARY")
    if binary:
        binary = os.path.abspath(binary)
        if not os.access(binary, os.X_OK):
            parser.error(f"simslim binary '{binary}' is not an executable file")

    return _SlimConfig(
        binary=binary or _find_simslim(),
        profile=args.slim_profile,
        except_categories=except_categories,
        required_features=_split(args.slim_requires),
        strict=(
            args.slim_strict
            if args.slim_strict is not None
            else _env_flag("SIMULATOR_SLIM_STRICT")
        ),
    )


def _main() -> None:
    parser = _build_parser()

    args = parser.parse_args(namespace=Namespace())

    device_type = args.device_type or os.getenv("SIMULATOR_DEVICE_TYPE")
    if not device_type:
        parser.error(
            "Device type must be provided either as an argument or through the SIMULATOR_DEVICE_TYPE environment variable"
        )

    os_version = args.os_version or os.getenv("SIMULATOR_OS_VERSION")
    sdk_version = args.sdk_version or os.getenv("SIMULATOR_SDK_VERSION")
    reuse_simulator: bool = args.reuse_simulator if args.reuse_simulator is not None else (
        os.getenv("SIMULATOR_REUSE_SIMULATOR", default = "1").lower() in ("1", "true")
    )

    slim = _slim_config(parser, args)

    selected_runtime = _selected_simulator_runtime(os_version, sdk_version)
    device_name = args.name or _default_device_name(
        device_type, selected_runtime.version, slim
    )

    print("Selected simulator runtime", selected_runtime.identifier, file=sys.stderr)

    if not slim:
        simulator_id = _create_and_boot_simulator(
            device_name, device_type, selected_runtime.identifier, reuse_simulator
        )
        print(simulator_id.strip())
        return

    # Simulators that aren't reused have a unique name, nothing to serialize.
    lock = _device_lock(device_name) if reuse_simulator else contextlib.nullcontext()
    simulator_id = None
    try:
        with lock:
            simulator_id = _create_and_boot_simulator(
                device_name,
                device_type,
                selected_runtime.identifier,
                reuse_simulator,
                slim,
            )
            _ensure_slim(simulator_id, slim)
    except _SlimError as e:
        if simulator_id and not reuse_simulator:
            # The test runner only cleans up the simulators it is told about.
            _simctl(["delete", simulator_id])
        print(f"error: {e}", file=sys.stderr)
        sys.exit(1)

    print(simulator_id.strip())


if __name__ == "__main__":
    _main()
