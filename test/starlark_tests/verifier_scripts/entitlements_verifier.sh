#!/bin/bash

# Copyright 2019 The Bazel Authors. All rights reserved.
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

TEMP_OUTPUT="$(mktemp "${TMPDIR:-/tmp}/codesign_output.XXXXXX")"
TEMP_DER_OUTPUT="$(mktemp "${TMPDIR:-/tmp}/codesign_der_output.XXXXXX")"
TEMP_DER_KEYS="$(mktemp "${TMPDIR:-/tmp}/codesign_der_keys.XXXXXX")"

BINARY=$(eval echo ${BINARY_TEST_FILE:-$BINARY})
BUNDLE_ROOT=$(eval echo ${BUNDLE_TEST_ROOT:-$BUNDLE_ROOT})

# If ENTITLEMENT_KEYS, ENTITLEMENTS_KEY, ABSENT_ENTITLEMENT_KEYS, or
# ENTITLEMENT_VALUES was provided via the test's `env` attribute, check those
# keys/values. Otherwise fall back to the default entitlement key from
# third_party/bazel_rules/rules_apple/test/starlark_tests/resources/entitlements.plist.
if [[ -z "${ENTITLEMENT_KEYS[@]:-}" && -z "${ENTITLEMENTS_KEY[@]:-}" && -z "${ABSENT_ENTITLEMENT_KEYS[@]:-}" && -z "${ENTITLEMENT_VALUES[@]:-}" ]]; then
  ENTITLEMENT_KEYS=("${TEST_ENTITLEMENT_KEY:-test-an-entitlement}")
else
  ENTITLEMENT_KEYS=("${ENTITLEMENT_KEYS[@]:-${ENTITLEMENTS_KEY[@]:-}}")
fi
ABSENT_ENTITLEMENT_KEYS=("${ABSENT_ENTITLEMENT_KEYS[@]:-}")
ENTITLEMENT_VALUES=("${ENTITLEMENT_VALUES[@]:-}")

if [[ "$BUILD_TYPE" == "simulator" ]]; then
  # Extract the legacy xml plist section.
  xcrun llvm-objdump --macho --section=__TEXT,__entitlements "$BINARY" | \
      sed -e 's/^[0-9a-f][0-9a-f]*[[:space:]][[:space:]]*//' \
      -e 'tx' -e 'd' -e ':x' \
      -e 's/\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)/\4\3\2\1/g' | \
      xxd -r -p > "$TEMP_OUTPUT"

  # Extract the new DER encoded section.
  xcrun llvm-objdump --macho --section=__TEXT,__ents_der "$BINARY" | \
      sed -e 's/^[0-9a-f][0-9a-f]*[[:space:]][[:space:]]*//' \
      -e 'tx' -e 'd' -e ':x' \
      -e 's/\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)\([0-9a-f]\{2\}\)/\4\3\2\1/g' | \
      xxd -r -p > "$TEMP_DER_OUTPUT"

elif [[ "$BUILD_TYPE" == "device" ]]; then
  # Extract the legacy xml plist section.
  codesign --display --xml --entitlements "$TEMP_OUTPUT" "$BUNDLE_ROOT"

  # Extract the new DER encoded section.
  codesign --display --der --entitlements "$TEMP_DER_OUTPUT" "$BUNDLE_ROOT"
else
  fail "Unsupported BUILD_TYPE = $BUILD_TYPE for this test"
fi

# Decode exact dictionary keys from the DER entitlements blob so presence and
# absence assertions match full keys rather than arbitrary byte substrings
# (e.g. "enhanced-security-version" inside "enhanced-security-version-string").
/usr/bin/env python3 - "$TEMP_DER_OUTPUT" > "$TEMP_DER_KEYS" <<'EOF'
import sys

with open(sys.argv[1], "rb") as f:
    data = f.read()

if not data:
    sys.exit(0)

# Skip an optional 8-byte CSMAGIC_EMBEDDED_DER_ENTITLEMENTS header if present.
offset = 8 if data[:4] == b"\xfa\xde\x71\x72" else 0
if offset >= len(data):
    sys.exit(0)


def read_tlv(buf, pos):
    if pos >= len(buf):
        raise ValueError(f"Unexpected EOF at offset {pos}")
    tag = buf[pos]
    pos += 1
    if (tag & 0x1F) == 0x1F:
        tag_bytes = [tag]
        while True:
            if pos >= len(buf):
                raise ValueError(f"Unexpected EOF reading multi-byte tag at offset {pos}")
            next_byte = buf[pos]
            pos += 1
            tag_bytes.append(next_byte)
            if (next_byte & 0x80) == 0:
                break
        tag = tuple(tag_bytes)
    if pos >= len(buf):
        raise ValueError(f"Unexpected EOF reading length at offset {pos}")
    length_byte = buf[pos]
    pos += 1
    if length_byte < 0x80:
        length = length_byte
    else:
        num_octets = length_byte & 0x7F
        if num_octets == 0 or pos + num_octets > len(buf):
            raise ValueError(f"Invalid DER length at offset {pos}")
        length = int.from_bytes(buf[pos : pos + num_octets], "big")
        pos += num_octets
    end = pos + length
    if end > len(buf):
        raise ValueError(f"DER TLV extends past EOF: {end} > {len(buf)}")
    return tag, buf[pos:end], end


def collect_keys(buf, keys):
    pos = 0
    while pos < len(buf):
        tag, content, pos = read_tlv(buf, pos)
        if tag == 0x70:  # [APPLICATION 16] EntitlementsRoot (version + dict)
            _, _, inner_pos = read_tlv(content, 0)
            collect_keys(content[inner_pos:], keys)
        elif tag == 0xB0:  # [16] IMPLICIT EntitlementDictionary
            dict_pos = 0
            while dict_pos < len(content):
                pair_tag, pair_content, dict_pos = read_tlv(content, dict_pos)
                if pair_tag != 0x30:
                    raise ValueError(
                        f"Expected SEQUENCE (0x30) in dict, got {pair_tag!r}"
                    )
                key_tag, key_bytes, val_pos = read_tlv(pair_content, 0)
                if key_tag != 0x0C:
                    raise ValueError(
                        f"Expected UTF8String (0x0C) key, got {key_tag!r}"
                    )
                keys.append(key_bytes.decode("utf-8"))
                collect_keys(pair_content[val_pos:], keys)
        elif tag in (0x30, 0x31):  # SEQUENCE / SET container
            collect_keys(content, keys)


root_tag, _, root_end = read_tlv(data, offset)
if root_tag != 0x70:
    raise ValueError(
        f"Expected EntitlementsRoot (0x70) at root, got {root_tag!r}"
    )
keys = []
collect_keys(data[offset:root_end], keys)
for key in keys:
    print(f"<key>{key}</key>")
EOF

for key in "${ENTITLEMENT_KEYS[@]}"; do
  if [[ -n "$key" ]]; then
    assert_contains "<key>$key</key>" "$TEMP_OUTPUT"
    assert_contains "<key>$key</key>" "$TEMP_DER_KEYS"
  fi
done

for key in "${ABSENT_ENTITLEMENT_KEYS[@]}"; do
  if [[ -n "$key" ]]; then
    assert_not_contains "<key>$key</key>" "$TEMP_OUTPUT"
    assert_not_contains "<key>$key</key>" "$TEMP_DER_KEYS"
  fi
done

for kv in "${ENTITLEMENT_VALUES[@]}"; do
  if [[ -n "$kv" ]]; then
    key="${kv%%=*}"
    top_key="${key%%:*}"
    expected_value="${kv#*=}"
    assert_contains "<key>$top_key</key>" "$TEMP_OUTPUT"
    assert_contains "<key>$top_key</key>" "$TEMP_DER_KEYS"
    actual_value="$(/usr/libexec/PlistBuddy -c "Print :$key" "$TEMP_OUTPUT" 2>/dev/null || true)"
    assert_equals "$expected_value" "$actual_value"
  fi
done

rm -rf "$TEMP_OUTPUT"
rm -rf "$TEMP_DER_OUTPUT"
rm -rf "$TEMP_DER_KEYS"
