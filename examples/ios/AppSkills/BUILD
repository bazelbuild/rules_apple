load("@apple_support//xcode:xcode_version_at_least.bzl", "xcode_version_at_least")
load("@bazel_skylib//rules:build_test.bzl", "build_test")
load("@rules_swift//swift:swift.bzl", "swift_library")
load("//apple:apple_skills_bundle.bzl", "apple_skills_bundle")
load("//apple:ios.bzl", "ios_application")

licenses(["notice"])

xcode_version_at_least(
    name = "xcode_27_3_or_later",
    minimum_xcode_version = "27.3",
)

apple_skills_bundle(
    name = "game_skills",
    skills = ["Resources/choose-first-player/SKILL.md"],
)

swift_library(
    name = "GameSources",
    srcs = ["Sources/DiceGame.swift"],
    aspect_hints = [
        ":game_skills",
        "//apple/hints:app_intents_hint",
    ],
    linkopts = ["-Wl,-framework,AppIntents"],
    tags = ["manual"],
    target_compatible_with = select({
        ":xcode_27_3_or_later": [],
        "//conditions:default": ["@platforms//:incompatible"],
    }),
)

ios_application(
    name = "AppSkills",
    app_icons = ["//examples/resources:PhoneAppIcon.xcassets"],
    bundle_id = "com.example.app-skills",
    families = ["iphone"],
    infoplists = [":Info.plist"],
    minimum_os_version = "16.0",
    deps = [":GameSources"],
)

build_test(
    name = "ExamplesBuildTest",
    targets = [":AppSkills"],
)
