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

set -euo pipefail

python3 - "$BUNDLE_ROOT/Metadata.appintents" <<'PYTHON'
import json
import sys
from pathlib import Path

metadata = Path(sys.argv[1])
if not (metadata / "version.json").is_file():
    sys.exit("Missing App Intents version.json")
actions = json.loads((metadata / "extract.actionsdata").read_text())["actions"]
if "FavoriteSoup" not in actions:
    sys.exit("Missing FavoriteSoup in the app's actions")

# Xcode may emit an empty includes list for the app's own AppIntentsPackage.
package = metadata / "extract.packagedata"
if package.exists():
    includes = json.loads(package.read_text())["includes"]
    if includes != []:
        sys.exit(f"Expected no included packages for a shared Swift library, found {includes!r}")
PYTHON
