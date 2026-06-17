#!/bin/bash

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

# Checks that ios_xctestrun_runner calls the simulator cleanup action exactly
# once for every simulator it creates, whichever way the runner exits.
#
# The runner template is filled in and run against stub tools and hooks, so
# this test needs neither Xcode nor a simulator.

source "$TEST_SRCDIR/$TEST_WORKSPACE/test/unittest.bash" || exit 1

readonly template="$TEST_SRCDIR/$TEST_WORKSPACE/apple/testing/default_runner/apple_xctestrun_runner.template.sh"
readonly udid="FAKE-SIMULATOR-UDID"

# Writes an executable script at $1 with body $2.
function write_script() {
  printf '#!/bin/bash\n%s\n' "$2" > "$1"
  chmod +x "$1"
}

# Sets up a fresh fixture directory in $work: stub tools on $work/bin, stub
# hooks, a zipped test bundle, and the runner with its substitutions filled in.
#
# Arguments are KEY=VALUE overrides for the fixture:
#   PRE_ACTION, POST_ACTION, CREATE: bodies of the hook scripts.
#   POST_ACTION_DETERMINES_EXIT_CODE: "true" or "false".
#   SIMCTL_SPAWN: body run by the stub `xcrun simctl spawn`.
#   LLVM_PROFDATA: body run by the stub `xcrun llvm-profdata`.
function set_up_runner() {
  local PRE_ACTION="exit 0"
  local POST_ACTION="exit 0"
  local CREATE="echo $udid"
  local POST_ACTION_DETERMINES_EXIT_CODE=false
  local SIMCTL_SPAWN="echo 'Executed 1 test, with 0 failures (0 unexpected)'"
  local LLVM_PROFDATA="exit 0"
  local override
  for override in "$@"; do
    local "$override"
  done

  work="$(mktemp -d "$TEST_TMPDIR/case.XXXXXX")"
  mkdir -p "$work/bin" "$work/tmp" "$work/outputs" "$work/bundle/Tests.xctest"
  cleanup_log="$work/cleanup.log"
  : > "$cleanup_log"

  write_script "$work/bin/arch" "echo arm64"
  write_script "$work/bin/file" "echo \"\$1: Mach-O 64-bit bundle arm64\""
  write_script "$work/bin/xcode-select" "echo $work/Developer"
  write_script "$work/spawn" "$SIMCTL_SPAWN"
  write_script "$work/llvm-profdata" "$LLVM_PROFDATA"
  write_script "$work/bin/xcrun" "
case \"\$1 \$2\" in
  'simctl spawn') exec $work/spawn ;;
  llvm-profdata*) exec $work/llvm-profdata ;;
  *) echo \"unexpected xcrun \$*\" >&2; exit 1 ;;
esac"

  write_script "$work/create" "$CREATE"
  write_script "$work/pre_action" "$PRE_ACTION"
  write_script "$work/post_action" "$POST_ACTION"
  write_script "$work/clean_up" "echo \"\$SIMULATOR_UDID\" >> $cleanup_log"

  touch "$work/bundle/Tests.xctest/Tests"
  (cd "$work/bundle" && zip -qr "$work/Tests.zip" Tests.xctest)

  local -a substitutions=(
    "attachment_lifetime=keepNever"
    "clean_up_simulator_action_binary=$work/clean_up"
    "command_line_args="
    "create_simulator_action_binary=$work/create"
    "create_xcresult_bundle=false"
    "destination_timeout="
    "device_type=iPhone 16"
    "disable_aggressive_symbolication=false"
    "os_version="
    "post_action_binary=$work/post_action"
    "post_action_determines_exit_code=$POST_ACTION_DETERMINES_EXIT_CODE"
    "pre_action_binary=$work/pre_action"
    "reuse_simulator=false"
    "screen_capture_format="
    "ios_sdk_version=18.0"
    "macos_sdk_version=15.0"
    "macos_xctestrun_insert_libraries="
    "test_platform_type=ios"
    "tvos_sdk_version=18.0"
    "visionos_sdk_version=2.0"
    "watchos_sdk_version=11.0"
    "test_bundle_path=$work/Tests.zip"
    "test_coverage_manifest="
    "test_env="
    "test_env_inherit=()"
    "test_filter="
    "test_host_path="
    "test_minimum_os_version=15.0"
    "test_order=ordered"
    "test_type=XCTEST"
    "xcodebuild_args="
    "xctestrun_template=unused"
    "xctrunner_entitlements_template=unused"
  )
  # Substitute with sed: bash 3.2's ${var//pattern/replacement} takes many
  # seconds on a string the size of the template.
  local -a sed_args=()
  local substitution value
  for substitution in "${substitutions[@]}"; do
    value="${substitution#*=}"
    if [[ "$value" == *[\\\&\|]* ]]; then
      fail "substitution value needs sed escaping: $value"
    fi
    sed_args+=(-e "s|%(${substitution%%=*})s|${value}|g")
  done
  sed "${sed_args[@]}" "$template" > "$work/runner.sh"
  if grep -q '%([a-z_]*)s' "$work/runner.sh"; then
    fail "unsubstituted placeholder in the runner template"
  fi
  chmod +x "$work/runner.sh"
}

# Runs the runner with a minimal test environment, plus any KEY=VALUE
# arguments, writing its output to $TEST_log.
function exec_runner() {
  exec env -i \
    HOME="$work" \
    PATH="$work/bin:/usr/bin:/bin" \
    TEST_PREMATURE_EXIT_FILE="$work/premature_exit" \
    TEST_SRCDIR="$work" \
    TEST_TMPDIR="$work/tmp" \
    TEST_UNDECLARED_OUTPUTS_DIR="$work/outputs" \
    XML_OUTPUT_FILE="$work/test.xml" \
    "$@" \
    "$work/runner.sh" > "$TEST_log" 2>&1
}

# Runs the runner to completion. Sets $status to its exit status.
function run_runner() {
  status=0
  (exec_runner "$@") || status=$?
}

function expect_status() {
  assert_equals "$1" "$status"
}

# Checks that the cleanup action ran once, for the created simulator.
function expect_one_cleanup() {
  assert_equals "$udid" "$(<"$cleanup_log")"
}

function test_passing_test_cleans_up() {
  set_up_runner
  run_runner
  expect_status 0
  expect_one_cleanup
}

function test_failing_test_cleans_up() {
  set_up_runner SIMCTL_SPAWN="echo 'Executed 1 test, with 1 failure'; exit 3"
  run_runner
  expect_status 3
  expect_one_cleanup
}

function test_failing_pre_action_cleans_up() {
  set_up_runner PRE_ACTION="exit 4"
  run_runner
  expect_status 4
  expect_one_cleanup
}

function test_failing_post_action_that_determines_exit_code_cleans_up() {
  set_up_runner POST_ACTION="exit 5" POST_ACTION_DETERMINES_EXIT_CODE=true
  run_runner
  expect_status 5
  expect_one_cleanup
}

function test_aborted_coverage_merge_cleans_up() {
  set_up_runner LLVM_PROFDATA="exit 6"
  run_runner COVERAGE=1 APPLE_COVERAGE=1
  expect_status 6
  expect_one_cleanup
}

function test_no_tests_ran_cleans_up() {
  set_up_runner SIMCTL_SPAWN="echo 'Executed 0 tests, with 0 failures (0 unexpected)'"
  run_runner
  expect_status 1
  expect_one_cleanup
}

function test_sigterm_during_test_cleans_up() {
  local spawned="$TEST_TMPDIR/spawned.pid"
  rm -f "$spawned"
  set_up_runner SIMCTL_SPAWN="echo \$\$ > $spawned; exec sleep 60"
  (exec_runner) &
  local runner_pid=$!
  local i
  for i in $(seq 1 100); do
    [[ -s "$spawned" ]] && break
    sleep 0.1
  done
  kill -TERM "$runner_pid"
  status=0
  wait "$runner_pid" || status=$?
  kill "$(<"$spawned")" 2> /dev/null || true
  expect_status 143
  expect_one_cleanup
}

function test_failed_simulator_creation_skips_cleanup() {
  set_up_runner CREATE="exit 7"
  run_runner
  expect_status 7
  assert_equals "" "$(<"$cleanup_log")"
}

run_suite "ios_xctestrun_runner simulator cleanup tests"
