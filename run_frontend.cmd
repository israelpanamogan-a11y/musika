@echo off
rem Musika frontend (Flutter web) - runs in Chrome
rem API_BASE_URL points at the local Musika API on port 8001.
rem --web-port 3000 keeps the URL predictable (and matches PUBLIC_WEB_URL
rem in backend\.env, so password-reset links land on the right screen).
cd /d "%~dp0frontend"
echo Musika frontend starting in Chrome on http://127.0.0.1:3000 ... (r to hot reload, q to quit)
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
