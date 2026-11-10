@echo off
rem ============================================================
rem  Musika backend launcher
rem  - Creates backend\.venv on first run and installs deps
rem  - API on port 8001 (CabaGo uses 8000 on this machine)
rem ============================================================
setlocal
cd /d "%~dp0backend"

if not exist ".venv\Scripts\python.exe" (
  echo Creating virtual environment in backend\.venv ...
  python -m venv .venv
  if errorlevel 1 (
    echo.
    echo ERROR: could not create the virtual environment.
    echo Install Python 3.12+ from python.org and tick "Add to PATH", then run this again.
    pause
    exit /b 1
  )
)

call .venv\Scripts\activate.bat

.venv\Scripts\python.exe -c "import uvicorn" 2>nul
if errorlevel 1 (
  echo Installing backend dependencies ^(first run only^) ...
  python -m pip install --upgrade pip
  python -m pip install -r requirements.txt
  if errorlevel 1 (
    echo.
    echo ERROR: dependency install failed. See the output above.
    pause
    exit /b 1
  )
)

rem Warn (but don't fail) if something already listens on 8001
powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue) { exit 1 } else { exit 0 }"
if errorlevel 1 (
  echo.
  echo NOTE: something is already listening on port 8001.
  echo       If that is Musika, you can just use it. Otherwise stop it first.
  echo.
)

echo.
echo   Musika API    http://127.0.0.1:8001/docs
echo   Health        http://127.0.0.1:8001/health
echo   Press Ctrl+C to stop.
echo.

uvicorn app.main:app --reload --host 0.0.0.0 --port 8001
