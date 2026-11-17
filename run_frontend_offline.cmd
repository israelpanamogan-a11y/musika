@echo off
rem ============================================================
rem  Musika frontend launcher, no internet required
rem  - Serves the already-built app from frontend\build\web
rem  - Web on port 3000, same URL as run_frontend.cmd
rem  - Use this when "flutter run" fails with
rem    "Failed host lookup: 'pub.dev'"
rem ============================================================
setlocal
cd /d "%~dp0"

if not exist "frontend\build\web\index.html" (
  echo.
  echo ERROR: there is no build to serve yet.
  echo.
  echo A build is needed once, while you have internet:
  echo   cd frontend
  echo   flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
  echo.
  pause
  exit /b 1
)

set "PY=backend\.venv\Scripts\python.exe"
if not exist "%PY%" set "PY=python"

echo.
echo   Musika web   http://127.0.0.1:3000   ^(prebuilt, no Flutter needed^)
echo   API          http://127.0.0.1:8001/api/v1
echo   Press Ctrl+C to stop.
echo.

"%PY%" scripts\serve_web.py
