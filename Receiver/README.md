# PC 接收端（电脑端文件）

手机端投屏时，电脑上需要运行的就是这个目录里的程序。

## 文件都是干什么的

| 文件 | 作用 |
|---|---|
| **`start.bat`** | 双击这个就行。自动检查/下载 ffplay 并启动接收端 |
| `start.py` | 启动器：首次运行自动下载 ffplay，之后直接启动 |
| `receiver.py` | 真正的接收程序：TCP 服务端，收包、解码显示、可选录制 |
| `bin/ffplay.exe` | 视频播放器（自动下载，约 109 MB，不上传到 GitHub） |

> **一句话**：电脑上只需要 **`start.bat`** 这一个入口，其他文件它会自动调用。

## 运行（Windows）

双击 **`start.bat`**，保持黑窗口开着。首次运行会自动下载 ffplay（约 115 MB，只需一次），之后秒开。

窗口会直接显示手机该填的 IP：

```
========================================================
  RemoteCast 投屏接收端 —— 保持本窗口开启
  手机端填入窗口里显示的 IP，然后点「开始投屏」
  按 Ctrl+C 结束
========================================================

[播放] 已启动 ffplay: ...\bin\ffplay.EXE
[就绪] 监听 0.0.0.0:8899，等待手机连接...
[手机端] 请填写电脑 IP: 192.168.50.21  (端口 8899)
[连接] 手机 192.168.50.35:51344 已接入
[设备] Zhang's iPhone / iPhone / iOS 17.5.1 / 1179x2556 @ 30fps / hd
[统计] 已收 300 帧 / 关键帧 6 / 10.2s
```

然后手机打开「远控投屏」，填入窗口里的 IP 和端口 8899，点开始投屏，在系统弹窗选 **RemoteCast**。

## 依赖

- Python 3.10+（安装时勾选 "Add to PATH"）
- ffplay：**不用手动装**，`start.bat` 首次运行会自动下载到 `bin/`

如果自动下载失败（网络受限），手动下载
https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip ，
把解压后 `bin/` 里的 `ffplay.exe` 放到本目录的 `bin/` 下即可。

## 直接用 receiver.py（可选）

```bash
python receiver.py                      # 实时预览
python receiver.py --record out.h264    # 同时录制
python receiver.py --no-play            # 只接收，不弹画面
python receiver.py --ffplay "C:\path\ffplay.exe"
```

| 参数 | 说明 |
|---|---|
| `--port 8899` | 监听端口（改了手机端也要改） |
| `--record out.h264` | 同时保存裸 H.264 流 |
| `--no-play` | 不启动 ffplay |
| `--ffplay PATH` | 指定 ffplay 完整路径 |

录制文件可用 `ffplay out.h264` 播放，或转成 mp4：

```bash
ffmpeg -r 30 -i out.h264 -c copy out.mp4
```

## 防火墙

Windows 首次运行会弹出防火墙授权，必须勾选允许「**专用网络**」访问，否则手机连不上。

## 连不上的排查

1. 手机和电脑在**同一个 Wi-Fi**（不要连访客网络/不同网段）
2. 窗口里显示的 IP 填对，端口 8899
3. 电脑防火墙放行 Python / ffplay
4. 先开着接收端窗口，再在手机上点开始投屏
