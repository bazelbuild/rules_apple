load(
    "@bazel_skylib//rules:write_file.bzl",
    "write_file",
)
load(
    "@build_bazel_rules_swift//swift:swift_library.bzl",
    "swift_library",
)
load("@rules_cc//cc:cc_binary.bzl", "cc_binary")
load("@rules_cc//cc:objc_library.bzl", "objc_library")
load(
    "//apple:resources.bzl",
    "apple_bundle_import",
    "apple_resource_bundle",
    "apple_resource_group",
    "apple_resource_locales",
)
load(
    "//test/starlark_tests:common.bzl",
    "common",
)
load(
    "//test/starlark_tests/rules:dummy_apple_resource_info.bzl",
    "dummy_apple_resource_info",
)

licenses(["notice"])

package(
    default_visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
)

# Exports all files in this package as targets to make it easier to depend on them.
# Because these are for Starlark tests, we can scope the visibility to just this
# package.
exports_files(
    glob(["**"]),
    visibility = [
        "//test/starlark_tests:__subpackages__",
    ],
)

filegroup(
    name = "mergeable_strings_resources",
    srcs = glob(["mergeable_strings/**/*.mergeable.strings"]),
)

filegroup(
    name = "mergeable_strings_failure_resources",
    srcs = glob(["mergeable_strings_failure/**/*.mergeable.strings"]),
)

filegroup(
    name = "mergeable_strings_bundle_resources",
    srcs = glob(["mergeable_strings_bundle/**/*.mergeable.strings"]),
)

filegroup(
    name = "mergeable_strings_missing_default_locale_resources",
    srcs = [
        "mergeable_strings/projectA/en.lproj/m1.mergeable.strings",
        "mergeable_strings/projectA/fr.lproj/m1.mergeable.strings",
        "mergeable_strings/projectA/fr.lproj/m2.mergeable.strings",
    ],
)

# --------------------------------------------------------------------------------
# Objective-C common.h libraries

objc_library(
    name = "objc_common_lib",
    srcs = ["common.m"],
    hdrs = ["common.h"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_common_lib_with_structured_resources",
    srcs = ["common.m"],
    hdrs = ["common.h"],
    data = [":structured_image_resources"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_common_lib_with_structured_images",
    srcs = [
        ":common.h",
        ":common.m",
    ],
    data = [":structured_image_resources"],
    tags = common.fixture_tags,
)

# --------------------------------------------------------------------------------
# Objective-C shared.h libraries

objc_library(
    name = "objc_shared_lib",
    srcs = ["shared.m"],
    hdrs = ["shared.h"],
    tags = common.fixture_tags,
    deps = [
        ":objc_common_lib",
    ],
)

objc_library(
    name = "objc_lib_with_no_srcs_and_structured_resources",
    data = [
        ":structured_resources",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_shared_lib_with_resources",
    srcs = [
        "shared.h",
        "shared.m",
    ],
    data = [
        ":structured_resources",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_shared_lib_with_transitive_resources",
    srcs = ["shared.m"],
    hdrs = ["shared.h"],
    tags = common.fixture_tags,
    deps = [
        ":objc_common_lib_with_structured_resources",
    ],
)

objc_library(
    name = "another_objc_shared_lib_with_transitive_resources",
    srcs = ["shared.m"],
    hdrs = ["shared.h"],
    tags = common.fixture_tags,
    deps = [
        ":objc_common_lib_with_structured_resources",
    ],
)

objc_library(
    name = "objc_shared_lib_with_transitive_structured_resources",
    srcs = [
        "shared.h",
        "shared.m",
    ],
    deps = [":objc_common_lib_with_structured_images"],
    alwayslink = 1,
)

objc_library(
    name = "objc_shared_lib_with_resource_bundles",
    srcs = [
        "shared.h",
        "shared.m",
    ],
    data = [
        "//test/testdata/resources:basic_bundle",
        "//test/testdata/resources:simple_bundle_library",
    ],
)

# --------------------------------------------------------------------------------
# Objective-C main.m libraries

objc_library(
    name = "objc_main_lib",
    srcs = ["main.m"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_main_lib_with_common_lib",
    srcs = ["main.m"],
    tags = common.fixture_tags,
    deps = [
        ":objc_common_lib",
    ],
)

objc_library(
    name = "objc_main_lib_with_common_lib_referencing_app_intent",
    srcs = ["main.m"],
    tags = common.fixture_tags,
    deps = [
        ":hinted_app_intent",
        ":objc_common_lib",
    ],
)

objc_library(
    name = "objc_main_lib_with_structured_images",
    srcs = ["main.m"],
    data = [":structured_image_resources"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_main_lib_with_transitive_structured_images",
    srcs = ["main.m"],
    tags = common.fixture_tags,
    deps = [":objc_common_lib_with_structured_images"],
)

objc_library(
    name = "objc_main_lib_with_transitive_resource_bundles",
    srcs = ["main.m"],
    tags = common.fixture_tags,
    deps = [
        ":objc_shared_lib_with_resource_bundles",
    ],
)

swift_library(
    name = "swift_main_lib",
    srcs = ["//test/testdata/sources:main.swift"],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_concurrency_main_lib",
    srcs = ["concurrency_main.swift"],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_span_main_lib",
    srcs = ["span_main.swift"],
    tags = common.fixture_tags,
)

swift_library(
    name = "watchkit_ext_main_lib",
    srcs = ["WatchKitExtMain.swift"],
    tags = common.fixture_tags,
)

swift_library(
    name = "watchkit_single_target_app_main_lib",
    srcs = ["WatchKitAppMain.swift"],
    tags = common.fixture_tags,
)

swift_library(
    name = "watchkit_single_target_app_main_lib_referencing_app_intent",
    srcs = ["WatchKitAppMain.swift"],
    tags = common.fixture_tags,
    deps = [
        ":hinted_app_intent",  # keep
    ],
)

objc_library(
    name = "objc_test_lib",
    testonly = True,
    srcs = ["test.m"],
    tags = common.fixture_tags,
    deps = [
    ],
)

objc_library(
    name = "objc_swift_depending_test_lib",
    testonly = True,
    srcs = ["test.m"],
    tags = common.fixture_tags,
    deps = [
        ":swift_uikit_appdelegate",  # keep
    ],
)

swift_library(
    name = "swift_uikit_appdelegate",
    srcs = ["AppDelegate.swift"],
    tags = common.fixture_tags,
)

apple_bundle_import(
    name = "settings_bundle_ios",
    bundle_imports = [":settings_bundle_ios_files"],
    tags = common.fixture_tags,
)

filegroup(
    name = "settings_bundle_ios_files",
    srcs = glob(["settings_ios.bundle/**"]),
)

genrule(
    name = "generate_strings",
    outs = ["generated.strings"],
    cmd = "echo '\"generated_string\" = \"I like turtles!\";' > $@",
    tags = common.fixture_tags,
)

genrule(
    name = "generate_structured_strings",
    outs = ["structured/generated.strings"],
    cmd = "echo '\"generated_structured_string\" = \"I like turtles too!\";' > $@",
    tags = common.fixture_tags,
)

dummy_apple_resource_info(
    name = "custom_apple_resource_info",
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "SharedStaticFrameworkResources",
    resources = ["sample.plist"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "resource_bundle",
    infoplists = ["Another.plist"],
    resources = [":custom_apple_resource_info"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "resource_bundle_with_structured_resource_group",
    resources = [":structured_resources"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "localization",
    resources = [
        "en.lproj/files.stringsdict",
        "en.lproj/greetings.strings",
    ],
    tags = common.fixture_tags,
)

write_file(
    name = "dynamic_fmwk_depending_swift_lib_file",
    out = "foo_sim.txt",
    content = ["""
import iOSDynamicFramework

func dynamic_fmwk_depending_swift_lib_function() {
  let sharedClass = SharedClass()
  sharedClass.doSomethingShared()
}
"""],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_ios_device_text_file",
    out = "ios_foo_device.txt",
    content = ["ios_foo_device"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_ios_sim_text_file",
    out = "ios_foo_sim.txt",
    content = ["ios_foo_sim"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_tvos_device_text_file",
    out = "tvos_foo_device.txt",
    content = ["tvos_foo_device"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_tvos_sim_text_file",
    out = "tvos_foo_sim.txt",
    content = ["tvos_foo_sim"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_visionos_device_text_file",
    out = "visionos_foo_device.txt",
    content = ["visionos_foo_device"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_visionos_sim_text_file",
    out = "visionos_foo_sim.txt",
    content = ["visionos_foo_sim"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_watchos_device_text_file",
    out = "watchos_foo_device.txt",
    content = ["watchos_foo_device"],
    tags = common.fixture_tags,
)

write_file(
    name = "foo_watchos_sim_text_file",
    out = "watchos_foo_sim.txt",
    content = ["watchos_foo_sim"],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "ios_device_dependent_text_file",
    resources = select({
        "@build_bazel_apple_support//constraints:device": ["ios_foo_device.txt"],
        "@build_bazel_apple_support//constraints:simulator": ["ios_foo_sim.txt"],
        "//conditions:default": [],
    }),
)

objc_library(
    name = "ios_device_dependent_resources",
    srcs = ["dummy.m"],
    data = select({
        "@platforms//os:ios": [":ios_device_dependent_text_file"],
        "//conditions:default": [],
    }),
)

apple_resource_bundle(
    name = "tvos_device_dependent_text_file",
    resources = select({
        "@build_bazel_apple_support//constraints:device": ["tvos_foo_device.txt"],
        "@build_bazel_apple_support//constraints:simulator": ["tvos_foo_sim.txt"],
        "//conditions:default": [],
    }),
)

objc_library(
    name = "tvos_device_dependent_resources",
    srcs = ["dummy.m"],
    data = select({
        "@platforms//os:tvos": [":tvos_device_dependent_text_file"],
        "//conditions:default": [],
    }),
)

apple_resource_bundle(
    name = "visionos_device_dependent_text_file",
    resources = select({
        "@build_bazel_apple_support//constraints:device": ["visionos_foo_device.txt"],
        "@build_bazel_apple_support//constraints:simulator": ["visionos_foo_sim.txt"],
        "//conditions:default": [],
    }),
)

objc_library(
    name = "visionos_device_dependent_resources",
    srcs = ["dummy.m"],
    data = select({
        "@platforms//os:visionos": [":visionos_device_dependent_text_file"],
        "//conditions:default": [],
    }),
)

apple_resource_bundle(
    name = "watchos_device_dependent_text_file",
    resources = select({
        "@build_bazel_apple_support//constraints:device": ["watchos_foo_device.txt"],
        "@build_bazel_apple_support//constraints:simulator": ["watchos_foo_sim.txt"],
        "//conditions:default": [],
    }),
)

objc_library(
    name = "watchos_device_dependent_resources",
    srcs = ["dummy.m"],
    data = select({
        "@platforms//os:watchos": [":watchos_device_dependent_text_file"],
        "//conditions:default": [],
    }),
)

write_file(
    name = "arch_dependent_swift_impl",
    out = "arch_dependent.swift",
    content = ["#if arch(arm64)\npublic func FooArm64() {}\n#else\npublic func FooX86_64() {}\n#endif\n"],
    tags = common.fixture_tags,
)

swift_library(
    name = "arch_dependent_swift",
    srcs = ["arch_dependent.swift"],
    library_evolution = True,
    module_name = "arch_dependent_swift",
    tags = common.fixture_tags,
)

filegroup(
    name = "example_filegroup",
    srcs = [
        ":Another.plist",
    ],
)

filegroup(
    name = "all_nested",
    srcs = [
        "nested/nested.txt",
        "non_nested.txt",
    ],
)

apple_resource_group(
    name = "resources_with_resource_bundle",
    resources = [":resource_bundle"],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "structured_resources",
    structured_resources = [
        "Another.plist",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "structured_resources_duplicate",
    structured_resources = [
        "Another.plist",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "structured_resources_in_resources",
    structured_resources = [
        "Resources/some.file",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "resource_group_referencing_resource_deps",
    resources = [
        ":Another.plist",
        ":resource_bundle",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_resource_group_referencing_resource_deps",
    srcs = ["dummy.m"],
    data = [
        ":resource_group_referencing_resource_deps",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_with_resources",
    srcs = ["dummy.m"],
    data = [
        ":structured_resources",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "structured_resources_in_resources_lib",
    data = [
        ":structured_resources_in_resources",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "processed_resources_in_structured_resources",
    structured_resources = [
        ":localization",
    ],
)

objc_library(
    name = "processed_resources_in_structured_resources_lib",
    data = [
        ":processed_resources_in_structured_resources",
    ],
)

filegroup(
    name = "localized_plists",
    srcs = glob(["*.lproj/*.plist"]),
)

filegroup(
    name = "assets_ios",
    srcs = glob(["assets_ios.xcassets/**"]),
)

filegroup(
    name = "icon_bundle_assets",
    srcs = glob(["app_icon.icon/**"]),
)

filegroup(
    name = "icon_bundle_assets_alternative",
    srcs = glob(["app_icon-bazel.icon/**"]),
)

filegroup(
    name = "icon_bundle_assets_mismatched_with_xcassets_alternative",
    srcs = glob(["app_icon-dupe.icon/**"]),
)

filegroup(
    name = "app_icons_ios",
    srcs = glob(["app_icons_ios.xcassets/**"]),
)

filegroup(
    name = "app_icons_with_alts_ios",
    srcs = glob(["app_icons_with_alts_ios.xcassets/**"]),
)

filegroup(
    name = "dark_and_tinted_app_icons_ios",
    srcs = glob(["dark_and_tinted_app_icons_ios.xcassets/**"]),
)

filegroup(
    name = "basic_bundle_files",
    srcs = glob(["basic.bundle/**"]),
)

filegroup(
    name = "localized_storyboards_ios",
    srcs = glob(["*.lproj/*.storyboard"]),
)

filegroup(
    name = "localized_strings",
    srcs = glob(["*.lproj/*.strings"]),
)

filegroup(
    name = "localized_xibs_ios",
    srcs = glob(["*.lproj/*.xib"]),
)

filegroup(
    name = "mapping_model",
    srcs = glob(["mapping_model.xcmappingmodel/**"]),
)

filegroup(
    name = "localized_generic_resources",
    srcs = glob(["*.lproj/*.txt"]),
)

apple_bundle_import(
    name = "basic_bundle",
    bundle_imports = [":basic_bundle_files"],
    tags = common.fixture_tags,
)

objc_library(
    name = "basic_bundle_lib",
    srcs = ["dummy.m"],
    data = [
        ":basic_bundle",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "another_basic_bundle_lib",
    srcs = ["dummy.m"],
    data = [
        ":basic_bundle",
    ],
    tags = common.fixture_tags,
)

apple_bundle_import(
    name = "nested_bundle",
    bundle_imports = glob(["nested_bundle/nested.bundle/**"]),
    tags = common.fixture_tags,
)

objc_library(
    name = "nested_bundle_lib",
    data = [
        ":nested_bundle",
    ],
    tags = common.fixture_tags,
)

write_file(
    name = "generated_basic_bundle_file",
    out = "basic.bundle/generated_bundle_file.txt",
    content = ["generated_bundle_file"],
    tags = common.fixture_tags,
)

apple_bundle_import(
    name = "basic_bundle_with_generated_file",
    bundle_imports = [
        ":basic_bundle_files",
        ":generated_basic_bundle_file",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "basic_bundle_with_generated_file_lib",
    srcs = ["dummy.m"],
    data = [
        ":basic_bundle_with_generated_file",
    ],
    tags = common.fixture_tags,
)

apple_bundle_import(
    name = "multiple_bundles_import",
    bundle_imports = [
        ":basic_bundle_files",
    ] + glob(["nested_bundle/nested.bundle/**"]),
    tags = common.fixture_tags,
)

objc_library(
    name = "multiple_bundles_import_lib",
    srcs = ["dummy.m"],
    data = [
        ":multiple_bundles_import",
    ],
    tags = common.fixture_tags,
)

apple_bundle_import(
    name = "similarly_named_bundles_import",
    bundle_imports = [
        ":basic_bundle_files",
        "//test/testdata/resources:basic_bundle_files",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "similarly_named_bundles_import_lib",
    srcs = ["dummy.m"],
    data = [
        ":similarly_named_bundles_import",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "ios_non_localized_assets_lib",
    data = [
        ":assets_ios",
        ":mapping_model",
        ":nonlocalized.plist",
        ":nonlocalized.strings",
        ":sample.png",
        ":storyboard_ios.storyboard",
        ":unversioned_datamodel",
        ":versioned_datamodel",
        ":view_ios.xib",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "ios_localized_assets_lib",
    data = [
        ":localized_generic_resources",
        ":localized_plists",
        ":localized_storyboards_ios",
        ":localized_strings",
        ":localized_xibs_ios",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "apple_non_localized_assets_lib",
    data = [
        ":mapping_model",
        ":nonlocalized.plist",
        ":nonlocalized.strings",
        ":sample.png",
        ":unversioned_datamodel",
        ":versioned_datamodel",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "apple_localized_assets_lib",
    data = [
        ":localized_generic_resources",
        ":localized_plists",
        ":localized_strings",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "empty_strings_file_lib",
    data = [
        "empty.strings",
    ],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "bundle_library_ios",
    infoplists = [
        "Info-template.plist",
    ],
    resources = [
        "generated.strings",
        "nonlocalized.plist",
        "nonlocalized.strings",
        "nonlocalized_resource.txt",
        "sample.png",
        "storyboard_ios.storyboard",
        "view_ios.xib",
        ":assets_ios",
        ":basic_bundle",
        ":localized_generic_resources",
        ":localized_plists",
        ":localized_storyboards_ios",
        ":localized_strings",
        ":localized_xibs_ios",
        ":mapping_model",
        ":unversioned_datamodel",
        ":versioned_datamodel",
    ],
    structured_resources = [
        ":generate_structured_strings",
        ":structured",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "bundle_library_ios_lib",
    data = [
        ":bundle_library_ios",
    ],
    tags = common.fixture_tags,
)

apple_resource_bundle(
    name = "bundle_library_apple",
    infoplists = [
        "Info-template.plist",
    ],
    resources = [
        "generated.strings",
        "nonlocalized.plist",
        "nonlocalized.strings",
        "nonlocalized_resource.txt",
        "sample.png",
        ":basic_bundle",
        ":localized_generic_resources",
        ":localized_plists",
        ":localized_strings",
        ":mapping_model",
        ":unversioned_datamodel",
        ":versioned_datamodel",
    ],
    structured_resources = [
        ":generate_structured_strings",
        ":structured",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "bundle_library_apple_lib",
    data = [
        ":bundle_library_apple",
    ],
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "swift_structured_resources",
    structured_resources = [
        "//test/testdata/resources:structured",
    ],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_lib_with_resources",
    srcs = ["AppDelegate.swift"],
    data = [
        ":swift_structured_resources",
        "//test/testdata/resources:assets_ios",
        "//test/testdata/resources:localized_generic_resources",
        "//test/testdata/resources:localized_storyboards_ios",
        "//test/testdata/resources:localized_strings",
        "//test/testdata/resources:localized_xibs_ios",
        "//test/testdata/resources:nonlocalized.strings",
        "//test/testdata/resources:nonlocalized_resource.txt",
        "//test/testdata/resources:storyboard_ios.storyboard",
        "//test/testdata/resources:unversioned_datamodel",
        "//test/testdata/resources:versioned_datamodel",
        "//test/testdata/resources:view_ios.xib",
    ],
    module_name = "EasyToSearchForModuleName",
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_lib_with_transitive_resources",
    srcs = ["Dummy.swift"],
    tags = common.fixture_tags,
    deps = [
        ":swift_lib_with_resources",
    ],
)

swift_library(
    name = "swift_lib_with_storyboard_a",
    srcs = ["AppDelegate.swift"],
    data = [
        "//test/testdata/resources:localized_storyboards_ios",
    ],
    tags = common.fixture_tags,
    deps = [
        ":swift_lib_with_storyboard_b",  # keep
    ],
)

swift_library(
    name = "swift_lib_with_storyboard_b",
    srcs = ["Dummy.swift"],
    data = [
        "//test/testdata/resources:storyboard_ios.storyboard",
    ],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_lib_with_asset_catalog_a",
    srcs = ["AppDelegate.swift"],
    data = [
        "//test/testdata/resources:assets_ios",
    ],
    tags = common.fixture_tags,
    deps = [
        ":swift_lib_with_asset_catalog_b",  # keep
    ],
)

swift_library(
    name = "swift_lib_with_asset_catalog_b",
    srcs = ["Dummy.swift"],
    data = [
        "//test/testdata/resources:assets2_ios",
    ],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_lib_with_storyboard_copy",
    srcs = ["Dummy.swift"],
    data = [
        "//test/testdata/resources:generate_storyboard_copy",
    ],
    tags = common.fixture_tags,
    deps = [":swift_lib_with_resources"],
)

genrule(
    name = "DummySwiftFile",
    outs = ["Dummy.swift"],
    cmd = "echo 'struct Dummy {}' > $@",
    tags = common.fixture_tags,
)

filegroup(
    name = "structured",
    srcs = glob(["structured/**"]),
)

filegroup(
    name = "unversioned_datamodel",
    srcs = glob(["unversioned_datamodel.xcdatamodel/**"]),
)

filegroup(
    name = "versioned_datamodel",
    srcs = glob(["versioned_datamodel.xcdatamodeld/**"]),
)

filegroup(
    name = "single_file_datamodel",
    srcs = glob(["single_file_datamodel.xcdatamodeld/**"]),
)

objc_library(
    name = "single_file_datamodel_lib",
    data = [":single_file_datamodel"],
    tags = common.fixture_tags,
)

objc_library(
    name = "framework_resources_lib",
    data = [
        "framework_resources/nonlocalized.plist",
    ],
    tags = common.fixture_tags,
)

genrule(
    name = "generate_structured_image",
    srcs = [":sample.png"],
    outs = ["Images/foo.png"],
    cmd = "cp $(execpath :sample.png) $@",
    tags = common.fixture_tags,
)

apple_resource_group(
    name = "structured_image_resources",
    structured_resources = [":generate_structured_image"],
)

filegroup(
    name = "MacAppIcon.xcassets",
    srcs = glob(["MacAppIcon.xcassets/**"]),
)

filegroup(
    name = "TVBrandAssets.xcassets",
    srcs = glob(["TVBrandAssets.xcassets/**"]),
)

filegroup(
    name = "VisionAppIcon.xcassets",
    srcs = glob(["VisionAppIcon.xcassets/**"]),
)

filegroup(
    name = "WatchAppIcon.xcassets",
    srcs = glob(["WatchAppIcon.xcassets/**"]),
)

cc_binary(
    name = "cc_test_binary",
    srcs = ["main.cc"],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_uikit_appdelegate_referencing_app_intent",
    srcs = ["AppDelegate.swift"],
    tags = common.fixture_tags,
    deps = [
        ":hinted_app_intent",  # keep
    ],
)

swift_library(
    name = "hinted_app_intent",
    srcs = ["app_intent.swift"],
    aspect_hints = ["//apple/hints:app_intents_hint"],
    tags = common.fixture_tags,
)

objc_library(
    name = "objc_lib_referencing_app_intent",
    tags = common.fixture_tags,
    deps = [
        ":hinted_app_intent",
        ":swift_uikit_appdelegate_referencing_app_intent",
    ],
)

swift_library(
    name = "widget_configuration_intent",
    srcs = ["widget_configuration_intent.swift"],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    module_name = "FavoriteSoup",
    tags = common.fixture_tags,
)

swift_library(
    name = "unhinted_cross_module_app_intent_extension",
    srcs = ["cross_module_app_intent_extension.swift"],
    module_name = "CrossModuleAppIntentExtension",
    tags = common.fixture_tags,
    deps = [
        ":widget_configuration_intent",
    ],
)

swift_library(
    name = "shared_library_widget_configuration_intent",
    srcs = ["shared_library_widget_configuration_intent.swift"],
    aspect_hints = ["//apple/hints:shared_library_app_intents_hint"],
    module_name = "FavoriteSoup",
    tags = common.fixture_tags,
)

swift_library(
    name = "StaticLibraryAppIntentsWithWidgetConfigurationDependency",
    srcs = ["StaticLibraryAppIntentsWithWidgetConfigurationDependency.swift"],
    aspect_hints = ["//apple/hints:shared_library_app_intents_hint"],
    module_name = "StaticLibraryAppIntentsWithWidgetConfigurationDependency",
    tags = common.fixture_tags,
    deps = [
        ":shared_library_widget_configuration_intent",
    ],
)

swift_library(
    name = "StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
    srcs = ["StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency.swift"],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    module_name = "StaticLibraryAppIntentsWithTransitiveWidgetConfigurationDependency",
    tags = common.fixture_tags,
    deps = [
        ":StaticLibraryAppIntentsWithWidgetConfigurationDependency",
    ],
)

swift_library(
    name = "framework_defined_app_intent",
    srcs = [
        "framework_defined_app_intent.swift",
        "framework_defined_app_intent_package_without_dependencies.swift",
    ],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    module_name = "FrameworkDefinedHelloWorldIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "framework_app_intent_dependent_main",
    srcs = [
        "framework_app_intent_dependent_main.swift",
        "framework_app_intent_dependent_main_package.swift",
    ],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    tags = common.fixture_tags,
    deps = [
        ":framework_defined_app_intent",
    ],
)

swift_library(
    name = "StaticLibraryAppIntents",
    srcs = ["StaticLibraryAppIntents.swift"],
    aspect_hints = ["//apple/hints:shared_library_app_intents_hint"],
    module_name = "StaticLibraryAppIntents",
    tags = common.fixture_tags,
)

swift_library(
    name = "StaticLibraryAppIntentsWithDependency",
    srcs = ["StaticLibraryAppIntentsWithDependency.swift"],
    aspect_hints = ["//apple/hints:shared_library_app_intents_hint"],
    module_name = "StaticLibraryAppIntentsWithDependency",
    tags = common.fixture_tags,
    deps = [
        ":StaticLibraryAppIntents",
    ],
)

swift_library(
    name = "framework_defined_app_intent_with_dependency",
    srcs = [
        "framework_defined_app_intent.swift",
        "framework_defined_app_intent_package_with_dependency.swift",
    ],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    module_name = "FrameworkDefinedHelloWorldIntents",
    tags = common.fixture_tags,
    deps = [
        ":StaticLibraryAppIntents",
        ":StaticLibraryAppIntentsWithDependency",
    ],
)

swift_library(
    name = "framework_app_intent_dependent_main_with_dependency",
    srcs = [
        "framework_app_intent_dependent_main.swift",
        "framework_app_intent_dependent_main_package_with_shared_library_dependency.swift",
    ],
    aspect_hints = [
        "//apple/hints:app_intents_hint",
    ],
    tags = common.fixture_tags,
    deps = [
        ":StaticLibraryAppIntents",
        ":StaticLibraryAppIntentsWithDependency",
        ":framework_defined_app_intent_with_dependency",
    ],
)

objc_library(
    name = "Framework",
    srcs = ["Framework.m"],
)

objc_library(
    name = "FrameworkDependent",
    srcs = ["FrameworkDependent.m"],
)

apple_resource_locales(
    name = "locales_it",
    default_locale = "it",
    locales_to_include = [],
)

apple_resource_locales(
    name = "locales_it_and_sw",
    default_locale = "it",
    locales_to_include = ["sw"],
)

apple_resource_locales(
    name = "locales_all_and_sw",
    default_locale = "en",
    locales_to_include = [
        "fr",
        "it",
        "sw",
    ],
)

objc_library(
    name = "fmwk_structured_resources_lib",
    data = [":structured_resources"],
    tags = common.fixture_tags,
)

objc_library(
    name = "app_structured_resources_lib",
    data = [":structured_resources_duplicate"],
    tags = common.fixture_tags,
)

objc_library(
    name = "fmwk_lib",
    srcs = [
        ":shared.h",
        ":shared.m",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "lib_with_structured_resources",
    data = [
        ":structured_resources",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "shared_lib",
    data = [
        ":basic_bundle",
    ],
    tags = common.fixture_tags,
)

objc_library(
    name = "another_plist_lib",
    data = [":Another.plist"],
    tags = common.fixture_tags,
)

swift_library(
    name = "swift_fmwk_lib",
    srcs = ["//test/testdata/sources:main.swift"],
    library_evolution = True,
    module_name = "swift_static_fmwk",
    tags = common.fixture_tags,
)

swift_library(
    name = "hinted_enhanced_security_extension",
    srcs = ["enhanced_security_extension.swift"],
    aspect_hints = ["//apple/hints:extension_foundation_hint"],
    tags = common.fixture_tags,
)

swift_library(
    name = "hinted_enhanced_security_extension_point",
    srcs = ["enhanced_security_extension_point.swift"],
    aspect_hints = ["//apple/hints:app_extension_point_hint"],
    module_name = "hinted_enhanced_security_extension_point",
    tags = common.fixture_tags,
)

swift_library(
    name = "second_hinted_enhanced_security_extension",
    srcs = ["second_enhanced_security_extension.swift"],
    aspect_hints = ["//apple/hints:extension_foundation_hint"],
    tags = common.fixture_tags,
)

swift_library(
    name = "second_hinted_enhanced_security_extension_point",
    srcs = ["second_enhanced_security_extension_point.swift"],
    aspect_hints = ["//apple/hints:app_extension_point_hint"],
    module_name = "second_hinted_enhanced_security_extension_point",
    tags = common.fixture_tags,
)
