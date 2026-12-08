// Copyright 2026 The Bazel Authors. All rights reserved.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//    http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import AppIntents
import SwiftUI

private func rollDie() -> Int {
  Int.random(in: 1...6)
}

@available(iOS 27.3, *)
@AppIntent(.tool)
struct RollDieIntent: AppIntent {
  static let title: LocalizedStringResource = "Roll Die"
  static let description = IntentDescription("Rolls a six-sided die and returns the result.")

  func perform() async throws -> some IntentResult & ReturnsValue<Int> {
    .result(value: rollDie())
  }
}

@main
struct DiceGame: App {
  @State private var roll: Int?

  var body: some Scene {
    WindowGroup {
      VStack {
        if let roll {
          Text("You rolled a \(roll).")
        }
        Button("Roll Die") {
          roll = rollDie()
        }
      }
    }
  }
}
