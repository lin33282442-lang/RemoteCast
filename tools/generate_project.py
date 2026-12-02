#!/usr/bin/env python3
"""生成 RemoteCast.xcodeproj/project.pbxproj

修改源文件列表后重新运行本脚本即可。不依赖任何第三方库。
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
objects = {}
_counter = 0


def oid():
    global _counter
    _counter += 1
    return "A%023X" % _counter


def new(obj):
    key = oid()
    objects[key] = obj
    return key


def quote(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def dump(obj, indent=0):
    pad = "\t" * indent
    if isinstance(obj, dict):
        lines = ["{"]
        for k, v in obj.items():
            lines.append(pad + "\t" + quote(k) + " = " + dump(v, indent + 1) + ";")
        lines.append(pad + "}")
        return "\n".join(lines)
    if isinstance(obj, (list, tuple)):
        lines = ["("]
        for v in obj:
            lines.append(pad + "\t" + dump(v, indent + 1) + ",")
        lines.append(pad + ")")
        return "\n".join(lines)
    if isinstance(obj, bool):
        return "1" if obj else "0"
    if isinstance(obj, (int, float)):
        return str(obj)
    return quote(obj)


def file_ref(name, path):
    return new({"isa": "PBXFileReference", "lastKnownFileType": "sourcecode.swift",
                "path": name, "sourceTree": "<group>"})


def build_file(ref):
    return new({"isa": "PBXBuildFile", "fileRef": ref})


def group(name, path, children):
    return new({"isa": "PBXGroup", "children": children, "name": name,
                "path": path, "sourceTree": "<group>"})


# ---------- 文件引用 ----------
app_sources = [
    ("RemoteCastApp.swift", "RemoteCast/RemoteCastApp.swift"),
    ("ContentView.swift", "RemoteCast/ContentView.swift"),
    ("BroadcastPicker.swift", "RemoteCast/BroadcastPicker.swift"),
]
shared_sources = [
    ("CastProtocol.swift", "Shared/CastProtocol.swift"),
    ("CastConfig.swift", "Shared/CastConfig.swift"),
    ("CastSender.swift", "Shared/CastSender.swift"),
    ("DeviceInfo.swift", "Shared/DeviceInfo.swift"),
]
ext_sources = [
    ("BroadcastHandler.swift", "RemoteCastBroadcast/BroadcastHandler.swift"),
    ("H264Encoder.swift", "RemoteCastBroadcast/H264Encoder.swift"),
]

app_source_children = [file_ref(n, p) for n, p in app_sources]
shared_children = [file_ref(n, p) for n, p in shared_sources]
ext_source_children = [file_ref(n, p) for n, p in ext_sources]

app_plist_ref = new({"isa": "PBXFileReference", "lastKnownFileType": "text.plist.xml",
                     "path": "Info.plist", "sourceTree": "<group>"})
app_ent_ref = new({"isa": "PBXFileReference", "lastKnownFileType": "text.plist.entitlements",
                   "path": "RemoteCast.entitlements", "sourceTree": "<group>"})
ext_plist_ref = new({"isa": "PBXFileReference", "lastKnownFileType": "text.plist.xml",
                     "path": "Info.plist", "sourceTree": "<group>"})
ext_ent_ref = new({"isa": "PBXFileReference", "lastKnownFileType": "text.plist.entitlements",
                   "path": "RemoteCastBroadcast.entitlements", "sourceTree": "<group>"})

app_group = group("RemoteCast", "RemoteCast", app_source_children + [app_plist_ref, app_ent_ref])
shared_group = group("Shared", "Shared", shared_children)
ext_group = group("RemoteCastBroadcast", "RemoteCastBroadcast", ext_source_children + [ext_plist_ref, ext_ent_ref])

app_product_ref = new({"isa": "PBXFileReference", "explicitFileType": "wrapper.application",
                       "includeInIndex": 0, "path": "RemoteCast.app", "sourceTree": "BUILT_PRODUCTS_DIR"})
ext_product_ref = new({"isa": "PBXFileReference", "explicitFileType": "app-extension",
                       "includeInIndex": 0, "path": "RemoteCastBroadcast.appex", "sourceTree": "BUILT_PRODUCTS_DIR"})
products_group = new({"isa": "PBXGroup", "children": [app_product_ref, ext_product_ref],
                      "name": "Products", "sourceTree": "<group>"})

main_group = new({"isa": "PBXGroup", "children": [app_group, shared_group, ext_group, products_group],
                  "sourceTree": "<group>"})

# ---------- 构建阶段 ----------
app_sources_phase = new({"isa": "PBXSourcesBuildPhase", "buildActionMask": 2147483647,
                         "files": [build_file(r) for r in app_source_children + shared_children],
                         "runOnlyForDeploymentPostprocessing": 0})
app_frameworks_phase = new({"isa": "PBXFrameworksBuildPhase", "buildActionMask": 2147483647,
                            "files": [], "runOnlyForDeploymentPostprocessing": 0})
app_resources_phase = new({"isa": "PBXResourcesBuildPhase", "buildActionMask": 2147483647,
                           "files": [], "runOnlyForDeploymentPostprocessing": 0})

embed_file = new({"isa": "PBXBuildFile", "fileRef": ext_product_ref,
                  "settings": {"ATTRIBUTES": ["RemoveHeadersOnCopy"]}})
embed_phase = new({"isa": "PBXCopyFilesBuildPhase", "buildActionMask": 2147483647,
                   "dstPath": "", "dstSubfolderSpec": 13, "files": [embed_file],
                   "name": "Embed App Extensions", "runOnlyForDeploymentPostprocessing": 0})

ext_sources_phase = new({"isa": "PBXSourcesBuildPhase", "buildActionMask": 2147483647,
                         "files": [build_file(r) for r in ext_source_children + shared_children],
                         "runOnlyForDeploymentPostprocessing": 0})
ext_frameworks_phase = new({"isa": "PBXFrameworksBuildPhase", "buildActionMask": 2147483647,
                            "files": [], "runOnlyForDeploymentPostprocessing": 0})

# ---------- Target ----------
common_target = {
    "CODE_SIGN_STYLE": "Automatic",
    "CURRENT_PROJECT_VERSION": 1,
    "DEVELOPMENT_TEAM": "TEAMID1234",   # 编译时改成自己的 Team ID
    "GENERATE_INFOPLIST_FILE": "NO",
    "IPHONEOS_DEPLOYMENT_TARGET": "15.0",
    "MARKETING_VERSION": "1.0.0",
    "PRODUCT_NAME": "$(TARGET_NAME)",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1,2",
}

app_cfg_debug = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_target, CODE_SIGN_ENTITLEMENTS="RemoteCast/RemoteCast.entitlements",
    INFOPLIST_FILE="RemoteCast/Info.plist",
    PRODUCT_BUNDLE_IDENTIFIER="com.remotecast.app"), "name": "Debug"})
app_cfg_release = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_target, CODE_SIGN_ENTITLEMENTS="RemoteCast/RemoteCast.entitlements",
    INFOPLIST_FILE="RemoteCast/Info.plist",
    PRODUCT_BUNDLE_IDENTIFIER="com.remotecast.app"), "name": "Release"})
app_cfg_list = new({"isa": "XCConfigurationList", "buildConfigurations": [app_cfg_debug, app_cfg_release],
                    "defaultConfigurationIsVisible": 0, "defaultConfigurationName": "Release"})

ext_cfg_debug = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_target, CODE_SIGN_ENTITLEMENTS="RemoteCastBroadcast/RemoteCastBroadcast.entitlements",
    INFOPLIST_FILE="RemoteCastBroadcast/Info.plist",
    PRODUCT_BUNDLE_IDENTIFIER="com.remotecast.app.RemoteCastBroadcast"), "name": "Debug"})
ext_cfg_release = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_target, CODE_SIGN_ENTITLEMENTS="RemoteCastBroadcast/RemoteCastBroadcast.entitlements",
    INFOPLIST_FILE="RemoteCastBroadcast/Info.plist",
    PRODUCT_BUNDLE_IDENTIFIER="com.remotecast.app.RemoteCastBroadcast"), "name": "Release"})
ext_cfg_list = new({"isa": "XCConfigurationList", "buildConfigurations": [ext_cfg_debug, ext_cfg_release],
                    "defaultConfigurationIsVisible": 0, "defaultConfigurationName": "Release"})

ext_target = new({"isa": "PBXNativeTarget", "buildConfigurationList": ext_cfg_list,
                  "buildPhases": [ext_sources_phase, ext_frameworks_phase],
                  "buildRules": [], "dependencies": [],
                  "name": "RemoteCastBroadcast",
                  "productName": "RemoteCastBroadcast",
                  "productReference": ext_product_ref,
                  "productType": "com.apple.product-type.app-extension"})

project_ref_placeholder = oid()  # 稍后填入 PBXProject 的 ID

proxy = new({"isa": "PBXContainerItemProxy", "containerPortal": project_ref_placeholder,
             "proxyType": 1, "remoteGlobalIDString": ext_target, "remoteInfo": "RemoteCastBroadcast"})
dependency = new({"isa": "PBXTargetDependency", "target": ext_target, "targetProxy": proxy})

app_target = new({"isa": "PBXNativeTarget", "buildConfigurationList": app_cfg_list,
                  "buildPhases": [app_sources_phase, app_frameworks_phase, app_resources_phase, embed_phase],
                  "buildRules": [], "dependencies": [dependency],
                  "name": "RemoteCast", "productName": "RemoteCast",
                  "productReference": app_product_ref,
                  "productType": "com.apple.product-type.application"})

# ---------- Project 级配置 ----------
common_project = {
    "ALWAYS_SEARCH_USER_PATHS": 0,
    "CLANG_ENABLE_MODULES": 1,
    "CLANG_ENABLE_OBJC_ARC": 1,
    "CLANG_WARN_DOCUMENTATION_COMMENTS": 1,
    "CLANG_WARN_UNGUARDED_AVAILABILITY": "WARN",
    "COPY_PHASE_STRIP": 0,
    "GCC_NO_COMMON_BLOCKS": 1,
    "IPHONEOS_DEPLOYMENT_TARGET": "15.0",
    "SDKROOT": "iphoneos",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1,2",
}
proj_debug = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_project, DEBUG_INFORMATION_FORMAT="dwarf", ENABLE_TESTABILITY=1,
    GCC_OPTIMIZATION_LEVEL=0, GCC_PREPROCESSOR_DEFINITIONS=["DEBUG=1", "$(inherited)"],
    ONLY_ACTIVE_ARCH=1, SWIFT_ACTIVE_COMPILATION_CONDITIONS="DEBUG",
    SWIFT_OPTIMIZATION_LEVEL="-Onone"), "name": "Debug"})
proj_release = new({"isa": "XCBuildConfiguration", "buildSettings": dict(
    common_project, DEBUG_INFORMATION_FORMAT="dwarf-with-dsym",
    SWIFT_OPTIMIZATION_LEVEL="-O", SWIFT_COMPILATION_MODE="wholemodule"), "name": "Release"})
proj_cfg_list = new({"isa": "XCConfigurationList", "buildConfigurations": [proj_debug, proj_release],
                     "defaultConfigurationIsVisible": 0, "defaultConfigurationName": "Release"})

project = {
    "isa": "PBXProject",
    "attributes": {
        "BuildIndependentTargetsInParallel": 1,
        "LastUpgradeCheck": 1500,
        "TargetAttributes": {
            app_target: {"CreatedOnToolsVersion": "15.0"},
            ext_target: {"CreatedOnToolsVersion": "15.0"},
        },
    },
    "buildConfigurationList": proj_cfg_list,
    "compatibilityVersion": "Xcode 14.0",
    "developmentRegion": "en",
    "hasScannedForEncodings": 0,
    "knownRegions": ["en", "Base", "zh-Hans"],
    "mainGroup": main_group,
    "productRefGroup": products_group,
    "projectDirPath": "",
    "projectRoot": "",
    "targets": [app_target, ext_target],
}

# project_ref_placeholder 必须指向真正的 PBXProject ID：
# 先给 project 分配 ID，再修正 proxy
objects.pop(project_ref_placeholder, None) if project_ref_placeholder in objects else None
project_id = new(project)
proxy_obj = objects[proxy]
proxy_obj["containerPortal"] = project_id

# pbxproj 顶层结构：Xcode 要求 archiveVersion / objectVersion / objects / rootObject
# 缺这些字段会报 "Project file was written by an unsupported Xcode version (0)"
root = {
    "archiveVersion": 1,
    "classes": {},
    "objectVersion": 56,   # Xcode 14+
    "objects": objects,
    "rootObject": project_id,
}
header = "// !$*UTF8*$!\n"
output = header + dump(root) + "\n"
out_path = os.path.join(ROOT, "RemoteCast.xcodeproj", "project.pbxproj")
os.makedirs(os.path.dirname(out_path), exist_ok=True)
with open(out_path, "w", encoding="utf-8") as f:
    f.write(output)
print("已生成:", out_path)
print("对象数:", len(objects))
