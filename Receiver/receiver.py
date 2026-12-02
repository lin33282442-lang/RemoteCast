#!/usr/bin/env python3
"""RemoteCast PC 接收端

用法:
    python receiver.py                      # 监听 8899，实时预览
    python receiver.py --record out.h264    # 同时录制
    python receiver.py --no-play            # 不启动 ffplay，仅接收/录制

需要 ffmpeg 工具包中的 ffplay；可用 --ffplay 指定完整路径。
协议见 ../PROTOCOL.md
"""
import argparse
import json
import os
import shutil
import socket
import struct
import subprocess
import sys
import time

MAGIC = b"RCP1"
HEADER = struct.Struct(">4sBBBBIIQ")  # 4+1+1+1+1+4+4+8 = 24

TYPE_NAMES = {
    0x01: "HELLO",
    0x02: "VIDEO",
    0x03: "AUDIO",
    0x04: "PING",
    0x05: "PONG",
    0x06: "GOODBYE",
}


def recv_exact(sock: socket.socket, size: int) -> bytes:
    chunks = []
    remaining = size
    while remaining > 0:
        part = sock.recv(min(remaining, 65536))
        if not part:
            raise ConnectionError("连接已关闭")
        chunks.append(part)
        remaining -= len(part)
    return b"".join(chunks)


def find_ffplay(explicit: str | None) -> str | None:
    if explicit:
        return explicit if os.path.isfile(explicit) else None
    return shutil.which("ffplay")


def main() -> int:
    parser = argparse.ArgumentParser(description="RemoteCast 投屏接收端")
    parser.add_argument("--port", type=int, default=8899)
    parser.add_argument("--record", default=None, help="保存 H.264 裸流到文件")
    parser.add_argument("--no-play", action="store_true", help="不启动 ffplay 窗口")
    parser.add_argument("--ffplay", default=None, help="ffplay 可执行文件完整路径")
    args = parser.parse_args()

    ffplay = None if args.no_play else find_ffplay(args.ffplay)
    proc = None
    if args.no_play and not ffplay:
        print("[提示] 未找到 ffplay，仅保存裸流（可用 --ffplay 指定路径）")
    elif ffplay:
        cmd = [
            ffplay,
            "-f", "h264",
            "-probesize", "32768",
            "-analyzeduration", "0",
            "-fflags", "nobuffer",
            "-flags", "low_delay",
            "-framedrop",
            "-i", "pipe:0",
        ]
        try:
            proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
            print(f"[播放] 已启动 ffplay: {ffplay}")
        except OSError as exc:
            print(f"[警告] 启动 ffplay 失败: {exc}")
            proc = None

    record_file = open(args.record, "wb") if args.record else None

    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("0.0.0.0", args.port))
    server.listen(1)
    print(f"[就绪] 监听 0.0.0.0:{args.port}，等待手机连接...")

    frame_count = 0
    keyframe_count = 0
    start = time.time()

    try:
        while True:
            conn, addr = server.accept()
            print(f"[连接] 手机 {addr[0]}:{addr[1]} 已接入")
            try:
                while True:
                    raw = recv_exact(conn, HEADER.size)
                    magic, ver, typ, flags, reserved, length, seq, pts = HEADER.unpack(raw)
                    if magic != MAGIC:
                        print(f"[错误] 非法 magic: {magic!r}，重置连接")
                        break
                    payload = recv_exact(conn, length) if length else b""

                    if typ == 0x01:  # HELLO
                        try:
                            info = json.loads(payload.decode("utf-8"))
                            print(
                                "[设备] {deviceName} / {model} / iOS {os} / "
                                "{width}x{height} @ {fps}fps / {quality}".format(**info)
                            )
                        except Exception:
                            print("[设备] HELLO 解析失败")

                    elif typ == 0x02:  # VIDEO
                        frame_count += 1
                        if flags & 0x01:
                            keyframe_count += 1
                        if proc and proc.stdin:
                            try:
                                proc.stdin.write(payload)
                                proc.stdin.flush()
                            except (BrokenPipeError, OSError):
                                print("[警告] ffplay 已退出，停止画面推送")
                                proc = None
                        if record_file:
                            record_file.write(payload)

                    elif typ == 0x06:  # GOODBYE
                        print(f"[断开] 手机端结束投屏: {payload.decode('utf-8', 'ignore')}")
                        break

                    elif typ == 0x04:  # PING
                        # 简单回 PONG（手机端目前不读取，保留扩展）
                        pass

                    if frame_count and frame_count % 300 == 0:
                        elapsed = time.time() - start
                        print(f"[统计] 已收 {frame_count} 帧 / 关键帧 {keyframe_count} / {elapsed:.1f}s")
            except (ConnectionError, OSError) as exc:
                print(f"[断开] {exc}")
            finally:
                conn.close()
                print("[等待] 继续监听下一个连接...")
    except KeyboardInterrupt:
        print("\n[退出] 用户中断")
    finally:
        server.close()
        if record_file:
            record_file.close()
            print(f"[录制] 已保存 {args.record}")
        if proc and proc.poll() is None:
            proc.terminate()
    return 0


if __name__ == "__main__":
    sys.exit(main())
