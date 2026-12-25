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

"""Tests for parsing Xcode's hierarchical test enumeration."""

import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

from apple.testing.default_runner import test_enumerator


def _node(kind, name, *children, disabled=False):
    node = {"kind": kind, "name": name}
    if disabled:
        node["disabled"] = True
    if children:
        node["children"] = list(children)
    return node


def _enumeration(*test_plans, errors=None):
    return json.dumps({"errors": errors or [], "values": list(test_plans)})


def _plan(*target_children, target_name="ExampleTests"):
    return _node("plan", "ExamplePlan", _node("target", target_name, *target_children))


class TestEnumeratorTest(unittest.TestCase):

    def test_reads_test_nodes_and_ignores_nested_empty_suite(self):
        plan = _node(
            "plan", "ExamplePlan",
            _node(
                "target", "ExampleTests",
                _node("class", "ObjCXCTests", _node("test", "testButton")),
                _node("class", "SwiftXCTests", _node("test", "testButton()")),
                _node("class", "QuickSpec", _node("test", "close_button_dismisses_sheet()")),
                _node(
                    "class", "SwiftTestingSuite",
                    _node("test", "parameterizedTest(_:)"),
                    _node("suite", "testEmptySuite"),
                    _node("suite", "NestedSuite", _node("test", "dismissesSheet()")),
                ),
                _node("test", "topLevelFunction()"),
            ),
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(json.dumps({"errors": [], "values": [plan]}), encoding="utf-8")
            self.assertEqual(
                test_enumerator._read_test_identifiers(path),
                [
                    "ExampleTests/ObjCXCTests/testButton",
                    "ExampleTests/QuickSpec/close_button_dismisses_sheet()",
                    "ExampleTests/SwiftTestingSuite/NestedSuite/dismissesSheet()",
                    "ExampleTests/SwiftTestingSuite/parameterizedTest(_:)",
                    "ExampleTests/SwiftXCTests/testButton()",
                    "ExampleTests/topLevelFunction()",
                ],
            )

    def test_reads_test_nodes_drops_disabled(self):
        plan = _node(
            "plan", "ExamplePlan",
            _node(
                "target", "ExampleTests",
                _node(
                    "class", "DisabledClass",
                    _node("test", "testButton"),
                    disabled=True,
                ),
                _node(
                    "class", "EnabledClass",
                    _node("test", "testEnabled"),
                    _node("test", "testDisabled", disabled=True),
                ),
            ),
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(json.dumps({"errors": [], "values": [plan]}), encoding="utf-8")
            self.assertEqual(
                test_enumerator._read_test_identifiers(path),
                ["ExampleTests/EnabledClass/testEnabled"],
            )

    def test_slice_shard_assigns_whole_classes_to_shards(self):
        identifiers = (
            [f"ClassA/test{i}" for i in range(3)]
            + [f"ClassB/test{i}" for i in range(2)]
            + [f"ClassC/test{i}" for i in range(4)]
        )

        shards = [
            test_enumerator._slice_shard(identifiers, index, 3)
            for index in range(3)
        ]

        self.assertEqual(shards[0], [f"ClassA/test{i}" for i in range(3)])
        self.assertEqual(shards[1], [f"ClassB/test{i}" for i in range(2)])
        self.assertEqual(shards[2], [f"ClassC/test{i}" for i in range(4)])
        self.assertEqual(
            sorted(id for shard in shards for id in shard),
            sorted(identifiers),
        )

    def test_slice_shard_never_splits_a_class(self):
        identifiers = [f"ClassA/test{i}" for i in range(6)]

        shards = [
            test_enumerator._slice_shard(identifiers, index, 3)
            for index in range(3)
        ]

        self.assertEqual(shards[0], identifiers)
        self.assertEqual(shards[1], [])
        self.assertEqual(shards[2], [])

    def test_slice_shard_balances_load_across_shards(self):
        identifiers = [f"BigClass/test{i}" for i in range(5)] + [
            f"SmallClass{i}/test" for i in range(5)
        ]

        shards = [
            test_enumerator._slice_shard(identifiers, index, 2)
            for index in range(2)
        ]

        self.assertEqual(len(shards[0]), 5)
        self.assertEqual(len(shards[1]), 5)
        self.assertEqual(
            sorted(id for shard in shards for id in shard),
            sorted(identifiers),
        )

    def test_slice_shard_with_more_shards_than_classes(self):
        identifiers = ["ClassA/testA", "ClassB/testB"]

        self.assertEqual(
            test_enumerator._slice_shard(identifiers, 0, 4),
            ["ClassA/testA"],
        )
        self.assertEqual(
            test_enumerator._slice_shard(identifiers, 1, 4),
            ["ClassB/testB"],
        )
        self.assertEqual(test_enumerator._slice_shard(identifiers, 2, 4), [])
        self.assertEqual(test_enumerator._slice_shard(identifiers, 3, 4), [])

    def test_strip_target_prefix(self):
        self.assertEqual(
            test_enumerator._strip_target_prefix("ExampleTests/ClassA/testButton"),
            "ClassA/testButton",
        )
        self.assertEqual(
            test_enumerator._strip_target_prefix(
                "ExampleTests/Suite/NestedSuite/dismissesSheet()"
            ),
            "Suite/NestedSuite/dismissesSheet()",
        )
        self.assertEqual(
            test_enumerator._strip_target_prefix("NoSlashIdentifier"),
            "NoSlashIdentifier",
        )

    def test_read_fails_when_no_tests_are_runnable(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(_enumeration(_plan()), encoding="utf-8")
            with self.assertRaisesRegex(
                test_enumerator.EnumerationError, "Xcode did not enumerate any runnable tests"
            ):
                test_enumerator._read_test_identifiers(path)

    def test_read_fails_when_all_tests_are_disabled(self):
        plan = _plan(
            _node("class", "ClassA", _node("test", "testA"), disabled=True),
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(_enumeration(plan), encoding="utf-8")
            with self.assertRaisesRegex(
                test_enumerator.EnumerationError, "Xcode did not enumerate any runnable tests"
            ):
                test_enumerator._read_test_identifiers(path)

    def test_read_fails_on_xcode_enumeration_errors(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(
                _enumeration(errors=["Could not find test bundle"]), encoding="utf-8"
            )
            with self.assertRaisesRegex(
                test_enumerator.EnumerationError, "Xcode reported test enumeration errors"
            ):
                test_enumerator._read_test_identifiers(path)

    def test_read_fails_on_invalid_node_name(self):
        plan = _node(
            "plan", "ExamplePlan", _node("target", "ExampleTests", _node("class", 123))
        )
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text(_enumeration(plan), encoding="utf-8")
            with self.assertRaisesRegex(test_enumerator.EnumerationError, "Invalid test identifier component"):
                test_enumerator._read_test_identifiers(path)

    def test_read_fails_on_invalid_json(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "enumeration.json"
            path.write_text("not json", encoding="utf-8")
            with self.assertRaisesRegex(
                test_enumerator.EnumerationError,
                "Invalid test enumeration output",
            ):
                test_enumerator._read_test_identifiers(path)

    def test_write_identifiers_strips_prefix_and_writes_all_tests(self):
        with tempfile.TemporaryDirectory() as directory:
            output_path = Path(directory) / "selected_tests.txt"
            with mock.patch.object(
                test_enumerator,
                "_enumerate_tests",
                return_value=[
                    "ExampleTests/ClassA/testA",
                    "ExampleTests/ClassB/testB",
                ],
            ) as enumerate_mock:
                test_enumerator._write_identifiers(
                    Path("tests.xctestrun"),
                    "id=SIMULATOR",
                    None,
                    None,
                    output_path,
                )
            enumerate_mock.assert_called_once_with(
                Path("tests.xctestrun"), "id=SIMULATOR"
            )
            self.assertEqual(
                output_path.read_text(encoding="utf-8"),
                "ClassA/testA\nClassB/testB\n",
            )

    def test_write_identifiers_selects_class_shard(self):
        with tempfile.TemporaryDirectory() as directory:
            output_path = Path(directory) / "selected_tests.txt"
            with mock.patch.object(
                test_enumerator,
                "_enumerate_tests",
                return_value=[
                    "ExampleTests/ClassA/testA",
                    "ExampleTests/ClassA/testB",
                    "ExampleTests/ClassB/testC",
                    "ExampleTests/ClassB/testD",
                ],
            ):
                test_enumerator._write_identifiers(
                    Path("tests.xctestrun"),
                    "id=SIMULATOR",
                    1,
                    2,
                    output_path,
                )
            self.assertEqual(
                output_path.read_text(encoding="utf-8"),
                "ClassB/testC\nClassB/testD\n",
            )


if __name__ == "__main__":
    unittest.main()
