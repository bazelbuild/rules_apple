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

# Verifies that `sirimetadataanalyzer <bundle> --format json` discovers compiled
# skills from `Metadata.appintents/Skills.skillsc` inside the built bundle.

set -eu

if [[ -z "${EXPECTED_SKILL_IDENTIFIERS-}" ]]; then
  fail "EXPECTED_SKILL_IDENTIFIERS must be set."
fi

temp_json="$(mktemp "${TMPDIR:-/tmp}/sirimetadataanalyzer_output.XXXXXX")"
if ! xcrun sirimetadataanalyzer "$BUNDLE_ROOT" --format json > "$temp_json"; then
  if [[ -s "$temp_json" ]]; then
    cat "$temp_json" >&2
  fi
  rm -f "$temp_json"
  fail "xcrun sirimetadataanalyzer failed for bundle \"$BUNDLE_ROOT\""
fi

if ! /usr/bin/env python3 - "$temp_json" "${EXPECTED_SKILL_IDENTIFIERS[@]}" <<'EOF'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
  data = json.load(fh)

expected = sorted(sys.argv[2:])
skills = (data.get("toolbox") or {}).get("skills") or []
actual_ids = sorted(s.get("identifier", "") for s in skills)

if actual_ids != expected:
  sys.stderr.write(
      f"Unexpected sirimetadataanalyzer skills. "
      f"Expected: {expected}, actual: {actual_ids}\n"
  )
  sys.exit(1)
EOF
then
  rm -f "$temp_json"
  fail "sirimetadataanalyzer skill verification failed for \"$BUNDLE_ROOT\""
fi

rm -f "$temp_json"
