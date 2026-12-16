@echo off
rem Opens an admin> prompt. Type help for commands, invite for a friend's code.
cd /d "%~dp0"
title The Clearing admin
"The Clearing Server.console.exe" --headless -- admin %*
pause
