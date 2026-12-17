# App Skills

This iOS app exposes a Roll Die intent. Its `choose-first-player` skill tells
Siri how to use the intent to pick a starting player and break ties. On an
iPhone with the Siri AI Developer Preview, open the app and ask “Who goes
first, Alice, Ben, or Cam?”

With Xcode 27.3 or later selected, run this command from the repository root.

```sh
bazel build //examples/ios/AppSkills
```

The app bundle contains the compiled skill at `Metadata.appintents/Skills.skillsc`.
