@echo off
cd /d "%~dp0"
"Thrice Owed Server.console.exe" --headless -- admin stop
timeout /t 5 >nul
