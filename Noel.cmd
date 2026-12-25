@echo off
setlocal
cd /d "%~dp0"
python -B -m noel_windows.app
if errorlevel 1 pause
