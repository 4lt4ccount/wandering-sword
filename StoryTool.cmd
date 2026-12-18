@echo off
setlocal
cd /d "%~dp0" || exit /b 1
python -X utf8 storytool.py %*
if errorlevel 1 pause
