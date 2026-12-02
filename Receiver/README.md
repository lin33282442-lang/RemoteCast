# PC 接收端

## 依赖

- Python 3.10+
- ffmpeg 工具包中的 `ffplay.exe`（Windows）或 `ffplay`（macOS/Linux）

Windows 安装 ffmpeg：从 https://www.gyan.dev/ffmpeg/builds/ 下载 essentials 版，解压后把 `bin` 目录加入 PATH。

## 运行

```bash
python receiver.py
```

输出示例：

```
[就绪] 监听 0.0.0.0:8899，等待手机连接...
[连接] 手机 192.168.1.23:51344 已接入
[设备] Zhang's iPhone / iPhone / iOS 17.5.1 / 1179x2556 @ 30fps / hd
[统计] 已收 300 帧 / 关键帧 6 / 10.2s
```

## 参数

| 参数 | 说明 |
|---|---|
| `--port 8899` | 监听端口 |
| `--record out.h264` | 同时保存裸 H.264 流 |
| `--no-play` | 不启动 ffplay（配合 `--record` 使用） |
| `--ffplay PATH` | 指定 ffplay 完整路径 |

## 录制文件播放

```bash
ffplay out.h264
```

## 防火墙

Windows 首次运行会弹出防火墙授权，必须允许「专用网络」访问，否则手机连不上。
