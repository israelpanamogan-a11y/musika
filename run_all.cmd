@echo off
rem ============================================================
rem  Musika - one-click launcher.
rem  Starts the API, waits for it to be healthy, then opens the web app.
rem  Close this window (or press Ctrl+C in the API window) to stop.
rem ============================================================
setlocal EnableDelayedExpansion
cd /d "%~dp0"

echo.
echo   Musika - starting up
echo   ---------------------------------------------
echo.

rem --- 1. Database check -----------------------------------------------------
powershell -NoProfile -Command "if (Test-NetConnection -ComputerName 127.0.0.1 -Port 5432 -InformationLevel Quiet -WarningAction SilentlyContinue) { exit 0 } else { exit 1 }"
if errorlevel 1 (
  echo   [X] PostgreSQL is not reachable on port 5432.
  echo       Start PostgreSQL, then run this file again.
  echo.
  pause
  exit /b 1
)
echo   [1/3] PostgreSQL is running.

rem --- 2. API ----------------------------------------------------------------
powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue) { exit 1 } else { exit 0 }"
if errorlevel 1 (
  echo   [2/3] API already running on 8001 - reusing it.
) else (
  echo   [2/3] Starting the API on 8001 ...
  start "Musika API" cmd /k "cd /d "%~dp0backend" && call .venv\Scripts\activate.bat && uvicorn app.main:app --reload --host 0.0.0.0 --port 8001"

  rem Wait for the API to answer before opening the browser.
  set READY=0
  for /l %%i in (1,1,40) do (
    if !READY! EQU 0 (
      powershell -NoProfile -Command "try { if ((Invoke-WebRequest -UseBasicParsing -TimeoutSec 3 http://127.0.0.1:8001/health).StatusCode -eq 200) { exit 0 } else { exit 1 } } catch { exit 1 }"
      if !ERRORLEVEL! EQU 0 set READY=1
      if !READY! EQU 0 timeout /t 1 >nul
    )
  )
  if !READY! EQU 1 (
    echo         API is healthy.
  ) else (
    echo   [!] The API did not become healthy in time. Check the "Musika API" window.
  )
)

rem --- 3. Web ----------------------------------------------------------------
powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue) { exit 1 } else { exit 0 }"
if errorlevel 1 (
  echo   [3/3] Web already running on 3000 - reusing it.
) else (
  if exist "frontend\build\web\index.html" (
    rem A build is already there: serve it. Instant, and works with no internet.
    echo   [3/3] Starting the web app on 3000 ^(prebuilt^) ...
    start "Musika Web" cmd /k "cd /d "%~dp0" && call run_frontend_offline.cmd"
  ) else (
    rem Nothing built yet: the Flutter dev server has to compile once.
    echo   [3/3] Starting the web app on 3000 ^(first build - needs internet^) ...
    start "Musika Web" cmd /k "cd /d "%~dp0frontend" && flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1"
  )
)

rem Open the app as soon as the web server answers.
set WEBREADY=0
for /l %%i in (1,1,25) do (
  if !WEBREADY! EQU 0 (
    powershell -NoProfile -Command "try { if ((Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 http://127.0.0.1:3000/).StatusCode -eq 200) { exit 0 } else { exit 1 } } catch { exit 1 }"
    if !ERRORLEVEL! EQU 0 set WEBREADY=1
    if !WEBREADY! EQU 0 timeout /t 1 >nul
  )
)
start "" http://127.0.0.1:3000

echo.
echo   ---------------------------------------------
echo   Musika is starting.
echo     API      http://127.0.0.1:8001/docs
echo     Web      http://127.0.0.1:3000
echo     Log in   luna@musika.ph / password123
echo.
echo   Close the "Musika API" and "Musika Web" windows to stop.
echo.
pause
