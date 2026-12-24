# Copyright 2018 The Bazel Authors. All rights reserved.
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
"""Tests for xctoolrunner."""

import itertools
import os
import struct
import tempfile
import unittest

from unittest import mock

from tools.wrapper_common import execute
from tools.xctoolrunner import xctoolrunner


_UNHANDLED_DESTINATION_METRICS_MSG = (
    "2017-11-15 08:41:21.507 ibtoold[11658:7455845]"
    "WARNING: Unhandled destination metrics: (null)\n")
_CHANGE_PROPERTY_MSG = (
    "2018-08-07 13:23:26.386 ibtoold[51132:942471]"
    " <CATransformLayer: 0x7f8b000e2af0> - "
    "changing property masksToBounds in transform-only layer, "
    "will have no effect\n")
_MODEL_CHECKSUM_MSG = (
    "PersistentQueue.xcdatamodel: note: Model PersistentQueue "
    "version checksum: +liGtY4aOXak0pynyLB0+SQanU4nvQ3MLg5dwh2PE0o=\n")
_MODEL_FAILURE_MSG = (
    "CoreData: warning: no NSValueTransformer with class name "
    "'SomeTransformer' was found for attribute 'value' on entity "
    "'SomeEntity'\n")


_APPEARANCES = (
    (b"UIAppearanceAny", 0),
    (b"UIAppearanceDark", 1),
    (b"UIAppearanceLight", 4),
)

_LOCALIZATIONS = (
    (b"it", 1),
    (b"pt", 2),
)


def _align(n):
  return (n + 15) & ~15


def _make_car(insertion_order, var_name=b"APPEARANCEKEYS"):
  """Returns a minimal Assets.car BOM store with one key table, `var_name`.

  Block 1 is the tree and block 2 is its leaf. Then come the key (name) block
  and the value (identifier) block of each entry, in `insertion_order`. The
  blocks are one after the other and 16-byte aligned, as actool writes them.
  """
  blocks = {}
  data = bytearray(512)
  ids = {}
  next_id = 3
  for name, value in insertion_order:
    ids[name] = (next_id, next_id + 1)
    next_id += 2
  leaf = struct.pack(">HHII", 1, len(insertion_order), 0, 0)
  for name, _ in sorted(insertion_order):
    key_id, value_id = ids[name]
    leaf += struct.pack(">II", value_id, key_id)
  tree = b"tree" + struct.pack(">III", 1, 2, 4096) + bytes(9)
  for block_id, content in ((1, tree), (2, leaf)):
    blocks[block_id] = (len(data), len(content))
    data += content + bytes(_align(len(content)) - len(content))
  for name, value in insertion_order:
    key_id, value_id = ids[name]
    for block_id, content in ((key_id, name), (value_id,
                                               struct.pack("<H", value))):
      blocks[block_id] = (len(data), len(content))
      data += content + bytes(_align(len(content)) - len(content))
  index_offset = len(data)
  index = struct.pack(">I", next_id)
  for block_id in range(next_id):
    index += struct.pack(">II", *blocks.get(block_id, (0, 0)))
  data += index
  vars_offset = len(data)
  variables = struct.pack(">IIB", 1, 1, len(var_name)) + var_name
  data += variables
  struct.pack_into(">8sIIIIII", data, 0, b"BOMStore", 1, next_id,
                   index_offset, len(index), vars_offset, len(variables))
  return bytes(data)


class TestCanonicalCar(unittest.TestCase):

  def testEveryInsertionOrderGivesTheSameBytes(self):
    for count in (2, 3):
      orders = list(itertools.permutations(_APPEARANCES[:count]))
      raw = {_make_car(order) for order in orders}
      self.assertEqual(len(raw), len(orders))
      canonical = {xctoolrunner._canonical_car(car) for car in raw}
      self.assertEqual(canonical, {_make_car(sorted(_APPEARANCES[:count]))})

  def testLocalizationKeysAreOrderedToo(self):
    cars = {
        _make_car(order, b"LOCALIZATIONKEYS")
        for order in itertools.permutations(_LOCALIZATIONS)
    }
    self.assertEqual(len(cars), 2)
    self.assertEqual({xctoolrunner._canonical_car(car) for car in cars},
                     {_make_car(_LOCALIZATIONS, b"LOCALIZATIONKEYS")})

  def testIsIdempotent(self):
    car = xctoolrunner._canonical_car(_make_car(_APPEARANCES[::-1]))
    self.assertEqual(xctoolrunner._canonical_car(car), car)

  def testLeavesOtherFilesAlone(self):
    single = _make_car(_APPEARANCES[:1])
    self.assertEqual(xctoolrunner._canonical_car(single), single)
    self.assertEqual(xctoolrunner._canonical_car(b"not a car"), b"not a car")

  def testActoolKeepsItsOutputIfTheRewriteFails(self):
    with tempfile.TemporaryDirectory() as output_dir:
      car = os.path.join(output_dir, "Assets.car")
      with open(car, "wb") as f:
        f.write(b"BOMStore")  # Too short to parse.
      with mock.patch.object(
          xctoolrunner, "_execute_and_filter_with_retry", return_value=0):
        self.assertEqual(xctoolrunner.actool(None, ["--compile", output_dir]),
                         0)
      with open(car, "rb") as f:
        self.assertEqual(f.read(), b"BOMStore")


class TestIBTOOL(unittest.TestCase):

  def testFiltering(self):
    stdout = _UNHANDLED_DESTINATION_METRICS_MSG + _CHANGE_PROPERTY_MSG
    stderr = ""
    tool_exit_status = 0

    (tool_exit_status, out, _) = xctoolrunner.ibtool_filtering(
        tool_exit_status,
        stdout,
        stderr)

    self.assertEqual(out, _CHANGE_PROPERTY_MSG)


class TestACTOOL(unittest.TestCase):

  def testIconBundleRequiresPath(self):
    with mock.patch("sys.stderr"):
      with self.assertRaises(SystemExit) as result:
        xctoolrunner.main(["actool", "--icon-bundle"])
    self.assertEqual(result.exception.code, 2)

  def testStagesIconBundlesAcrossRetries(self):
    work_dir = tempfile.TemporaryDirectory()
    self.addCleanup(work_dir.cleanup)
    output_dir = os.path.join(work_dir.name, "out")
    source = os.path.join(work_dir.name, "source")
    with open(source, "wb") as f:
      f.write(b"contents")

    args = ["actool"]
    bundle_names = ["App Icon.icon", "-Alternate.icon"]
    for name in bundle_names:
      bundle = os.path.join(work_dir.name, name)
      os.makedirs(os.path.join(bundle, "Assets"))
      os.symlink(source, os.path.join(bundle, "icon.json"))
      os.symlink(source, os.path.join(bundle, "Assets", "layer.png"))
      args.extend(["--icon-bundle", bundle])
    args.extend(["--compile", output_dir, "Assets.xcassets"])

    calls = []

    def run_actool(argv, **kwargs):
      self.assertEqual(
          argv[:-2],
          ["xcrun", "actool", "--compile", output_dir, "Assets.xcassets"])
      staged = argv[-2:]
      self.assertEqual([os.path.basename(p) for p in staged], bundle_names)
      for bundle in staged:
        for leaf in ("icon.json", "Assets/layer.png"):
          path = os.path.join(bundle, leaf)
          self.assertFalse(os.path.islink(path))
          with open(path, "rb") as f:
            self.assertEqual(f.read(), b"contents")
      calls.append(staged)
      return (1 if len(calls) == 1 else 0, "", "")

    with mock.patch.object(
        execute, "execute_and_filter_output", autospec=True,
        side_effect=run_actool):
      with self.assertRaises(SystemExit) as result:
        xctoolrunner.main(args)
    self.assertEqual(result.exception.code, 0)
    self.assertEqual(len(calls), 2)
    self.assertEqual(calls[0], calls[1])
    for bundle in calls[0]:
      self.assertFalse(os.path.exists(bundle))

  def testFilteringHidesSpurious76x76Notice(self):
    for slots in ("[][][]", "[][][][]"):
      with self.subTest(slots=slots):
        stdout = (
            "/* com.apple.actool.document.notices */\n"
            f"[][ipad][76x76][][][1x]{slots}: notice: (null)\n"
            f"[][ipad][76x76][][][1x]{slots}: notice: 76x76@1x "
            "app icons only apply to iPad apps targeting releases of iOS "
            "prior to 10.0.\n"
        )

        (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
            0, stdout, "")

        self.assertEqual(tool_exit_status, 0)
        self.assertEqual(out, "")
        self.assertEqual(err, "")

  def testFilteringPromotesOther76x76NoticesToErrors(self):
    stdout = (
        "/* com.apple.actool.document.notices */\n"
        "[][ipad][76x76][][][2x][][][][]: notice: (null)\n"
    )

    (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
        0, stdout, "")

    self.assertEqual(tool_exit_status, 1)
    self.assertEqual(out, "[][ipad][76x76][][][2x][][][][]: error: (null)\n")
    self.assertEqual(err, "")

  def testFilteringHidesLegacyIphoneIconNotices(self):
    # Exact notice lines from Xcode 27.3 actool for 57x57 icon slots with
    # deployment target 15.0: 1x omits the scale suffix, 2x includes "@2x".
    for line in [
        "[][iphone][57x57][][][1x][][][][]: notice: 57x57 app icons only "
        "apply to iPhone apps targeting releases of iOS prior to 7.0",
        "[][iphone][57x57][][][2x][][][][]: notice: 57x57@2x app icons only "
        "apply to iPhone apps targeting releases of iOS prior to 7.0",
    ]:
      with self.subTest(line=line):
        stdout = "/* com.apple.actool.document.notices */\n" + line + "\n"

        (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
            0, stdout, "")

        self.assertEqual(tool_exit_status, 0)
        self.assertEqual(out, "")
        self.assertEqual(err, "")

  def testFilteringHidesLegacyIpadIconNotices(self):
    # Exact notice lines from Xcode 27.3 actool for 72x72 and 50x50 slots.
    for line in [
        "[][ipad][72x72][][][1x][][][][]: notice: 72x72 app icons only "
        "apply to iPad apps targeting releases of iOS prior to 7.0",
        "[][ipad][72x72][][][2x][][][][]: notice: 72x72@2x app icons only "
        "apply to iPad apps targeting releases of iOS prior to 7.0",
        "[][ipad][50x50][][][1x][][][][]: notice: 50x50 iPad spotlight icons "
        "only apply to iPad apps targeting releases of iOS prior to 7.0",
        "[][ipad][50x50][][][2x][][][][]: notice: 50x50 iPad spotlight icons "
        "only apply to iPad apps targeting releases of iOS prior to 7.0",
    ]:
      with self.subTest(line=line):
        stdout = "/* com.apple.actool.document.notices */\n" + line + "\n"

        (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
            0, stdout, "")

        self.assertEqual(tool_exit_status, 0)
        self.assertEqual(out, "")
        self.assertEqual(err, "")

  def testFilteringPromotesWarningsToErrors(self):
    stdout = (
        "/* com.apple.actool.document.warnings */\n"
        "star.imageset: warning: The image set has an unassigned child.\n"
    )

    (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
        0, stdout, "")

    self.assertEqual(tool_exit_status, 1)
    self.assertEqual(
        out,
        "star.imageset: error: The image set has an unassigned child.\n")
    self.assertEqual(err, "")

  def testFilteringPassesThroughStderrOnFailure(self):
    stderr = "error: The file \"star.png\" does not exist.\n"

    (tool_exit_status, out, err) = xctoolrunner.actool_filtering(
        1, "", stderr)

    self.assertEqual(tool_exit_status, 1)
    self.assertEqual(out, "")
    self.assertEqual(err, stderr)


class TestMomcTool(unittest.TestCase):

  def setUp(self):
    super().setUp()
    self.momc_input = tempfile.mkdtemp()
    self.momc_output = tempfile.mkdtemp()

    execute_patch = mock.patch.object(
        execute, "execute_and_filter_output", autospec=True)
    self.execute_patch = execute_patch.start()
    self.addCleanup(execute_patch.stop)

  def testFiltering(self):
    stderr = _MODEL_CHECKSUM_MSG + _MODEL_FAILURE_MSG
    tool_exit_status = 0

    (tool_exit_status, _, err) = xctoolrunner.momc_filtering(
        tool_exit_status, "", stderr)

    self.assertEqual(err, _MODEL_FAILURE_MSG)

  def testRaisesFileNotFoundError(self):
    args = [
        "momc",
        "--action",
        "generate",
        self.momc_input,
        self.momc_output,
        "--xctoolrunner_assert_nonempty_dir",
        self.momc_output,
    ]
    self.execute_patch.return_value = (0, None, None)

    with self.assertRaisesRegex(
        FileNotFoundError, "xcrun momc did not generate artifacts.*"):
      xctoolrunner.main(args)

  def testRaisesSystemExit(self):
    args = ["momc", "--action", "generate", self.momc_input, self.momc_output]
    self.execute_patch.return_value = (0, None, None)

    # empty directory
    with self.assertRaises(SystemExit):
      xctoolrunner.main(args)

    # non-empty directory
    args = [
        "momc",
        "--action",
        "generate",
        self.momc_input,
        self.momc_output,
        "--xctoolrunner_assert_nonempty_dir",
        self.momc_output,
    ]
    tempfile.mkstemp(dir=self.momc_output)
    with self.assertRaises(SystemExit):
      xctoolrunner.main(args)

if __name__ == "__main__":
  unittest.main()
