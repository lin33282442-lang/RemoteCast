# 编译与安装

## 方案 A：GitHub Actions 云端编译（不需要 Mac，推荐）

即使你只有 Windows，也不用买 Mac。GitHub 提供免费的 macOS 云主机，把代码推上去就能自动产出 IPA。

### 步骤

1. 注册 GitHub 账号，新建一个仓库（建议公开，公开仓库 macOS runner 免费额度更大）
2. 把整个 `RemoteCast` 目录上传到仓库根目录（包含隐藏的 `.github/` 目录）
3.  push 后进入仓库的 **Actions** 页面，等待 `Build RemoteCast IPA` 运行完成
4. 在本次运行页面底部 **Artifacts** 下载 `RemoteCast-TrollStore.zip`
5. 解压得到 `RemoteCast.ipa`，传到 iPhone 用 TrollStore 安装

也可以在 Actions 页面点 **Run workflow** 手动触发。

### 原理

`.github/workflows/build-ipa.yml` 做的事：

1. 在 `macos-15-intel` 云主机上用 `xcodebuild` 编译归档，**跳过 Xcode 签名**（不需要开发者账号）
2. 用 `ldid` 给主程序和广播扩展注入 App Group entitlements 并做 ad-hoc 签名
3. 打包成标准 IPA 作为构建产物上传

> 使用 Intel runner 而非 ARM64（`macos-14/15`）：2026 年 11 月起 ARM64 池容量紧张，job 常在未执行任何步骤时就被取消。Intel 池更稳定。
>
> 公开仓库每月有 2000 分钟免费 macOS runner 额度，单次构建约 3-5 分钟，完全够用。

### 已实测验证（2026-12-02）

本仓库的构建已在 GitHub Actions 上跑通，产物 IPA 结构完整：
- `Payload/RemoteCast.app/RemoteCast`（主程序）
- `Payload/RemoteCast.app/PlugIns/RemoteCastBroadcast.appex`（广播扩展，已正确嵌入）
- 主程序与扩展均已注入 `group.com.remotecast.app` App Group entitlements
- 部署目标 iOS 15.0，最低系统要求满足

直接下载最新成功构建的 Artifact 即可使用，本目录也附带了一份 `RemoteCast.ipa`。

## 方案 B：云 Mac 按小时租用

如果想要交互式操作 Xcode：

- MacinCloud、MacStadium、Scaleway Mac 等，按小时计费
- 远程桌面连上去后按下方「方案 C」手动编译即可

## 方案 C：本地 Mac 手动编译

### 前置条件

- macOS 12+ 与 Xcode 14+（推荐 Xcode 15）
- `brew install ldid`
- 一台 iOS 15.0+ 的 iPhone
- 越狱设备推荐已安装 **TrollStore 2.x**

### 一键打包（不需要开发者账号）

```bash
chmod +x tools/build_ipa.sh
./tools/build_ipa.sh
```

产物是 `RemoteCast.ipa`，直接给 TrollStore 安装。

### 需要在 Xcode 里调试时

先修改 Team ID。`project.pbxproj` 中：

```
"DEVELOPMENT_TEAM" = "TEAMID1234";
```

改成你的 Apple Developer Team ID（Xcode → Signing & Capabilities 里选团队也可自动改）。

如果要改 Bundle ID 或 App Group，需同步修改：

| 位置 | 字段 |
|---|---|
| `project.pbxproj` | `PRODUCT_BUNDLE_IDENTIFIER` |
| `RemoteCast/RemoteCast.entitlements` | `com.apple.security.application-groups` |
| `RemoteCastBroadcast/RemoteCastBroadcast.entitlements` | 同上 |
| `Shared/CastConfig.swift` | `groupID` |
| `RemoteCast/ContentView.swift` | `broadcastExtensionID` |

> App Group 是主 App 与广播扩展共享 IP/画质配置的关键，两个 target 的 group 值必须一致。

然后用 Xcode 打开工程，选真机，`Cmd + R` 运行。

## 用 TrollStore 安装 IPA

1. 把 IPA 通过 AirDrop / 文件 App / 网页下载传到 iPhone
2. 在「文件」中长按 IPA → 共享 → 用 TrollStore 打开
3. TrollStore 安装并永久签名，不掉签
4. 桌面出现「远控投屏」

非越狱设备：用 Xcode 直接装（7 天需重签），或 AltStore / SideStore 自签，功能一致。

## 重新生成工程

新增/删除 Swift 文件后：

```bash
python tools/generate_project.py
```

注意：重新生成会覆盖手改的 `project.pbxproj`，Team ID 需重新设置。共享 scheme 在 `xcshareddata` 下不受影响。

## 常见问题

**Q: GitHub Actions 报 scheme 找不到？**
工程已包含共享 scheme `RemoteCast.xcscheme`。若改过 target ID，需同步更新其中的 `BlueprintIdentifier`。

**Q: 广播弹窗里没有 RemoteCast？**
确认扩展已嵌入主 App：Archive 产物中应有 `RemoteCast.app/PlugIns/RemoteCastBroadcast.appex`。构建脚本会检查并给出警告。

**Q: 投屏黑屏 / 电脑没画面？**
确认手机和电脑在同一局域网、防火墙放行 8899，电脑端先运行 `receiver.py`。

**Q: 为什么不用 Xcode 正常签名导出？**
正常签名需要 Apple Developer 账号和描述文件。用 ldid ad-hoc 签名 + TrollStore 可以完全绕开，更适合越狱设备分发。
