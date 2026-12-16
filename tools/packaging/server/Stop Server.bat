@echo off
cd /d "%~dp0"
"The Clearing Server.console.exe" --headless -- admin stop
timeout /t 5 >nul
