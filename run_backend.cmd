@echo off
rem Musika backend - starts the FastAPI dev server
cd /d "%~dp0backend"
call .venv\Scripts\activate.bat
echo Musika API starting at http://127.0.0.1:8000/docs  (Ctrl+C to stop)
uvicorn app.main:app --reload
