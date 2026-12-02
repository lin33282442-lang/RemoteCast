#!/usr/bin/env python3
"""RemoteCast 电脑端一键启动器（Windows 双击 start.bat 即可）

做三件事：
1. 检测 ffplay；没有则自动下载 ffmpeg essentials 构建并提取 ffplay.exe
2. 把 bin/ 加入 PATH，让 receiver.py 能找到 ffplay
3. 直接调用 receiver.main()（单进程，避免关闭窗口时残留子进程）

首次运行需下载约 115 MB，之后直接使用，不再联网。
"""
import os
import shutil
import sys
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.join(HERE, "bin")
FFPLAY = os.path.join(BIN, "ffplay.exe")
URL = "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip"
ZIP_PATH = os.path.join(HERE, "_ffmpeg_download.zip")


def ffplay_ready() -> bool:
    return os.path.isfile(FFPLAY) or shutil.which("ffplay") is not None


def _progress(downloaded: int, total: int) -> None:
    if total <= 0:
        return
    pct = downloaded * 100 / total
    mb = downloaded / 1024 / 1024
    sys.stdout.write(f"\r  下载中 {mb:6.1f} MB / {total / 1024 / 1024:.1f} MB ({pct:5.1f}%)")
    sys.stdout.flush()


def install_ffplay() -> bool:
    print("[首次运行] 未找到 ffplay，正在自动下载（约 115 MB，仅此一次）...")
    try:
        urllib.request.urlretrieve(URL, ZIP_PATH, reporthook=_progress)
        print("\n  下载完成，正在提取 ffplay.exe ...")
    except Exception as exc:
        print(f"\n[失败] 下载出错: {exc}")
        print("  可手动下载 https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip")
        print(f"  把 bin/ffplay.exe 及同目录 .dll 放到: {BIN}")
        return False

    os.makedirs(BIN, exist_ok=True)
    try:
        with zipfile.ZipFile(ZIP_PATH) as zf:
            names = zf.namelist()
            ff_entry = next(
                (n for n in names if n.lower().endswith("/bin/ffplay.exe")), None
            )
            if not ff_entry:
                print("[失败] 压缩包内未找到 bin/ffplay.exe")
                return False
            folder = ff_entry[: -len("ffplay.exe")]
            count = 0
            for name in names:
                if not name.startswith(folder):
                    continue
                if name.lower().endswith(("ffplay.exe", ".dll")):
                    target = os.path.join(BIN, os.path.basename(name))
                    with zf.open(name) as src, open(target, "wb") as dst:
                        shutil.copyfileobj(src, dst)
                    count += 1
            print(f"  已提取 {count} 个文件到 {BIN}")
    except (zipfile.BadZipFile, OSError) as exc:
        print(f"[失败] 解压出错: {exc}")
        return False
    finally:
        if os.path.isfile(ZIP_PATH):
            os.remove(ZIP_PATH)

    return os.path.isfile(FFPLAY)


def main() -> int:
    if not ffplay_ready():
        if not install_ffplay():
            print("\n[降级] 仍可运行，但不会显示画面（只接收数据）。")
        else:
            print("[完成] ffplay 已就绪\n")

    # 让 receiver.py 的 shutil.which 也能找到内置 ffplay
    os.environ["PATH"] = BIN + os.pathsep + os.environ.get("PATH", "")

    print("=" * 56, flush=True)
    print("  RemoteCast 投屏接收端 —— 保持本窗口开启", flush=True)
    print("  手机端填入窗口里显示的 IP，然后点「开始投屏」", flush=True)
    print("  按 Ctrl+C 结束", flush=True)
    print("=" * 56 + "\n", flush=True)

    # 单进程执行：透传命令行参数给 receiver.main()
    args = sys.argv[1:]
    sys.argv = [os.path.join(HERE, "receiver.py")] + args
    sys.path.insert(0, HERE)
    import receiver
    return receiver.main()


if __name__ == "__main__":
    sys.exit(main())
