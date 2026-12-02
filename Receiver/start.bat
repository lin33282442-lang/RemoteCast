@echo off
set PYTHONUTF8=1
title RemoteCast Receiver

set "RC_DIR=%~dp0"
if not exist "%RC_DIR%start.py" set "RC_DIR=C:/Users/Administrator/WorkBuddy/2026-12-02-15-15-26/RemoteCast/Receiver/"
cd /d "%RC_DIR%"

if not exist "start.py" goto :missing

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
goto :end

:missing
echo.
echo [ERROR] Cannot find start.py
echo         Put this bat inside the Receiver folder, or keep the project
echo         at its default location.
echo         Expected: C:/Users/Administrator/WorkBuddy/2026-12-02-15-15-26/RemoteCast/Receiver
echo.

:end
echo.
echo [Done] Press any key to close this window...
pause >nul
