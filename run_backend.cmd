@echo off
rem Musika backend - starts the FastAPI dev server
rem Port 8001 (CabaGo uses 8000 on this machine).
cd /d "%~dp0backend"
call .venv\Scripts\activate.bat
echo Musika API starting at http://127.0.0.1:8001/docs  (Ctrl+C to stop)
uvicorn app.main:app --reload --host 0.0.0.0 --port 8001
