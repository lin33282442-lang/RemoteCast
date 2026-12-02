@echo off
set PYTHONUTF8=1
title RemoteCast Receiver
cd /d "%~dp0"

where python >nul 2>nul
if %errorlevel%==0 (
    python -u start.py %*
    goto :end
)

where py >nul 2>nul
if %errorlevel%==0 (
    py -3 -u start.py %*
    goto :end
)

echo.
echo [ERROR] Python 3 not found.
echo         Install from https://www.python.org/downloads/
echo         Check "Add Python to PATH" during installation.
echo.

:end
echo.
echo [Done] Press any key to close this window...
pause >nul
