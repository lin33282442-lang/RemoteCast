# RemoteCast — iOS 投屏 App

一个功能类似「远控Pro」手机端的**屏幕镜像 App 源码工程**。手机端采集屏幕并编码为 H.264，通过自定义 TCP 协议推给电脑，电脑端实时预览。

> 本工程是**独立实现**，与 `RemotePro.exe` 的加密协议不兼容。协议定义见 [PROTOCOL.md](PROTOCOL.md)。

## 架构

```
iPhone (iOS 15+)                       PC (Windows / macOS / Linux)
┌────────────────────────┐            ┌──────────────────────────┐
│ RemoteCast 主 App       │            │ receiver.py              │
│  - 配置 IP/端口/画质     │            │  - TCP Server :8899      │
│  - 拉起系统广播选择器    │            │  - 解析 RCP1 包          │
└───────────┬────────────┘            │  - 写入 ffplay 实时预览    │
            │ App Group 共享配置       └──────────▲───────────────┘
┌───────────▼────────────┐                       │
│ Broadcast 扩展          │                       │ TCP
│  - ReplayKit 抓屏        │                       │
│  - VideoToolbox H.264   │───────────────────────┘
│  - AVCC → Annex-B       │
└────────────────────────┘
```

## 目录结构

| 路径 | 说明 |
|---|---|
| `RemoteCast.xcodeproj/` | Xcode 工程（由 `tools/generate_project.py` 生成） |
| `RemoteCast/` | 主 App：SwiftUI 界面、广播选择器 |
| `RemoteCastBroadcast/` | 广播上传扩展：抓屏 + H.264 编码 + 发送 |
| `Shared/` | 两端共享：配置、协议包、TCP 发送器、设备信息 |
| `Receiver/` | **电脑端**：双击 `start.bat` 即可（内含 `receiver.py`） |
| `.github/workflows/build-ipa.yml` | GitHub Actions 云端编译配置 |
| `tools/build_ipa.sh` | Mac 本地一键打包脚本 |
| `PROTOCOL.md` | 协议规范 |
| `BUILD.md` | 编译、签名、越狱安装说明 |

## 快速开始

### 1. 电脑端启动接收器

**Windows：双击 `Receiver/start.bat`**，保持黑窗口开着。首次运行会自动下载 ffplay（约 115 MB，只需一次），不需要手动装 ffmpeg。

窗口会直接打印手机该填的 IP：

```
[就绪] 监听 0.0.0.0:8899，等待手机连接...
[手机端] 请填写电脑 IP: 192.168.50.21  (端口 8899)
```

也可用命令行：`cd Receiver && python receiver.py`。详见 [Receiver/README.md](Receiver/README.md)。

> 首次运行 Windows 防火墙会弹窗，务必勾选允许「专用网络」。

### 2. 手机端编译安装

**不需要 Mac**：把本目录传到 GitHub，Actions 会自动云端编译并产出 IPA，下载后用 TrollStore 装到越狱手机。详见 [BUILD.md](BUILD.md) 方案 A。

本地 Mac 也可运行 `tools/build_ipa.sh` 一键打包。

### 3. 开始投屏

1. 打开手机上的「远控投屏」
2. 填入电脑 IP、端口（默认 8899），选择画质/帧率
3. 点「开始投屏」，在系统弹窗里选择 **RemoteCast**
4. 电脑端出现画面

## 功能

- 分辨率随系统屏幕，画质档位控制码率（0.8 / 1.5 / 2.5 / 4 Mbps）
- 帧率 15 / 24 / 30 fps
- H.264 Main Profile，实时编码，关键帧携带 SPS/PPS
- 自定义 TCP 包协议，断线后可重新连接
- PC 端可选录制裸 H.264 流

## 已知限制

1. **本机不能直接编译 IPA**：Windows 上无法运行 Xcode，但可用 GitHub Actions 云端编译（见 BUILD.md）。
2. **ReplayKit 限制**：受保护的应用（如银行类）可能禁止被录制；每次投屏需用户在系统弹窗确认。
3. **越狱全屏无提示采集**：若要像 RemotePro 那样由 App 主动抓取全屏、无需系统弹窗，需要注入 SpringBoard 的私有 API（如 `SBScreenRecordingManager`），本工程未实现，避免制作隐蔽采集工具。
4. **音频未实现**：协议预留了 `AUDIO` 类型，v1 只传视频。
5. **多设备/远程隧道/远控指令**未实现：这些属于 RemotePro 的完整群控能力，超出投屏范围。

## 合规说明

本工程仅用于你自己拥有或已获授权的设备做屏幕镜像。请勿用于未经同意的监控、窃听或绕过应用保护。
