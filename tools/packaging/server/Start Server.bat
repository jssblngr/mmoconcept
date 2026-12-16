@echo off
rem Runs The Clearing server in this window. Type stop and press Enter to
rem save everyone and close. Closing the window also works but skips the
rem final backup. World data lives in world-data beside this file.
cd /d "%~dp0"
title The Clearing server
"The Clearing Server.console.exe" --headless -- server %*
pause
