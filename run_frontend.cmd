@echo off
rem ============================================================
rem  Musika frontend launcher (Flutter web -> Chrome)
rem  - Web dev server on port 3000 (matches PUBLIC_WEB_URL in backend\.env)
rem  - API_BASE_URL points at the local Musika API on port 8001
rem ============================================================
setlocal
cd /d "%~dp0frontend"

where flutter >nul 2>nul
if errorlevel 1 (
  echo.
  echo ERROR: "flutter" is not on your PATH.
  echo Install Flutter ^(https://docs.flutter.dev/get-started/install^) and reopen this window.
  pause
  exit /b 1
)

if not exist "pubspec.lock" (
  echo Restoring packages ...
  call flutter pub get
)

echo.
echo   Musika web   http://127.0.0.1:3000
echo   API          http://127.0.0.1:8001/api/v1
echo   Press Ctrl+C to stop.
echo.

call flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
