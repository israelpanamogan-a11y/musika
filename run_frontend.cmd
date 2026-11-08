@echo off
rem Musika frontend (Flutter web) - runs in Chrome
cd /d "%~dp0frontend"
echo Musika frontend starting in Chrome... (r to hot reload, q to quit)
flutter run -d chrome
