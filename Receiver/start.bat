@echo off
chcp 65001 >nul
title RemoteCast 投屏接收端
cd /d "%~dp0"

where python >nul 2>nul
if %errorlevel%==0 (
    python -u start.py %*
) else (
    where py >nul 2>nul
    if %errorlevel%==0 (
        py -3 -u start.py %*
    ) else (
        echo [错误] 未找到 Python，请先安装 Python 3 并勾选 "Add to PATH"
        echo         https://www.python.org/downloads/
    )
)

echo.
echo [已退出] 按任意键关闭窗口...
pause >nul
