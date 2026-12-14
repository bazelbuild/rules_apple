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

"""A simulator creator for the iOS test runners that slims the simulator."""

load("@bazel_skylib//lib:shell.bzl", "shell")

def _slim_simulator_creator_impl(ctx):
    if ctx.attr.except_categories and ctx.file.profile:
        fail("'except_categories' can't be combined with 'profile'; list the categories in the profile instead")

    creator = ctx.attr._simulator_creator[DefaultInfo]
    runfiles = ctx.runfiles().merge(creator.default_runfiles)

    # The test runners run the creator from the root of their runfiles, so
    # short paths are valid for everything it is passed.
    args = ["--slim", "--slim-strict" if ctx.attr.strict else "--no-slim-strict"]
    if ctx.executable.simslim:
        args.extend(["--simslim", ctx.executable.simslim.short_path])
        runfiles = runfiles.merge(ctx.runfiles([ctx.executable.simslim]))
        runfiles = runfiles.merge(ctx.attr.simslim[DefaultInfo].default_runfiles)
    if ctx.file.profile:
        args.extend(["--slim-profile", ctx.file.profile.short_path])
        runfiles = runfiles.merge(ctx.runfiles([ctx.file.profile]))
    if ctx.attr.except_categories:
        args.extend(["--slim-except", ",".join(ctx.attr.except_categories)])
    if ctx.attr.required_features:
        args.extend(["--slim-requires", ",".join(ctx.attr.required_features)])

    executable = ctx.actions.declare_file(ctx.label.name + ".sh")
    ctx.actions.write(
        output = executable,
        content = """\
#!/bin/bash
set -euo pipefail
exec {creator} {args} "$@"
""".format(
            creator = shell.quote(creator.files_to_run.executable.short_path),
            args = " ".join([shell.quote(arg) for arg in args]),
        ),
        is_executable = True,
    )

    return [DefaultInfo(executable = executable, runfiles = runfiles)]

slim_simulator_creator = rule(
    _slim_simulator_creator_impl,
    attrs = {
        "except_categories": attr.string_list(
            doc = """
The `simslim` categories to leave enabled, for tests that depend on them. E.g. `["store", "icloud"]` for tests that use push notifications, StoreKit or the keychain. `simslim profiles` lists the categories and what they disable. Can't be combined with `profile`.
""",
        ),
        "profile": attr.label(
            allow_single_file = [".json"],
            doc = """
A [`simslim` profile file](https://github.com/MobAI-App/simslim#profile-files) with the categories and the individual daemons to leave enabled. Can't be combined with `except_categories`.
""",
        ),
        "required_features": attr.string_list(
            doc = """
The features that the tests need, as known by `simslim doctor --list`. E.g. `["push", "storekit"]`. If any of them doesn't work in the slim simulator the tests fail before they run, with the list of disabled daemons that broke it.
""",
        ),
        "simslim": attr.label(
            cfg = "exec",
            executable = True,
            allow_files = True,
            doc = """
The `simslim` binary to use, e.g. one fetched with `http_archive` from a pinned release. If not set, the `simslim` installed on the machine running the tests is used: the one in `PATH`, `/opt/homebrew/bin`, `/usr/local/bin` or `~/go/bin`.
""",
        ),
        "strict": attr.bool(
            default = True,
            doc = """
Whether to fail the tests if the simulator can't be slimmed, e.g. because `simslim` isn't installed. If disabled a warning is printed and the tests run on the simulator as is, which then uses as much memory as a stock one.
""",
        ),
        "_simulator_creator": attr.label(
            default = Label("//apple/testing/default_runner:simulator_creator"),
            cfg = "exec",
            executable = True,
        ),
    },
    executable = True,
    doc = """
Creates the simulator that tests run on like the default `create_simulator_action` of the iOS test runners does, and then disables the background daemons of the simulator that tests usually don't need (Siri, Spotlight, iCloud sync, widgets, ...) with [simslim](https://github.com/MobAI-App/simslim). This substantially reduces the memory used by each booted simulator, and with it the number of simulators that fit in a machine.

Use it as the `create_simulator_action` of `ios_xctestrun_runner` or `ios_test_runner`:

```starlark
slim_simulator_creator(
    name = "slim_simulator_creator",
    except_categories = ["store"],
    required_features = ["push"],
)

ios_xctestrun_runner(
    name = "slim_runner",
    create_simulator_action = ":slim_simulator_creator",
)
```

Slimming is stored in the simulator, so slim simulators are created with a different name than stock ones (`BAZEL_TEST_SLIM...` instead of `BAZEL_TEST_...`), which also depends on `except_categories` and `profile`. With `reuse_simulator` a slim simulator is therefore never shared with tests that expect a stock one, and it is only slimmed the first time it is used. A new simulator is slimmed before its first boot, which takes about as long as booting a stock one.

`simslim` has timeouts that may need to be raised in slow machines, which can be done with `--test_env=SIMSLIM_BOOT_TIMEOUT=15m` and `--test_env=SIMSLIM_SPAWN_TIMEOUT=5m`.

To try slim simulators without changing any target, the default `create_simulator_action` also slims the simulator when tests run with `--test_env=SIMULATOR_SLIM=1`. `SIMULATOR_SLIM_EXCEPT`, `SIMULATOR_SLIM_STRICT` and `SIMSLIM_BINARY` are the equivalents of `except_categories`, `strict` and `simslim`; unlike with this rule, the default there is to not be strict.

Simulators that are no longer used, like the stock ones after switching to slim ones, can be listed and deleted with `bazel run @rules_apple//apple/testing/default_runner:simulator_pruner`.
""",
)
