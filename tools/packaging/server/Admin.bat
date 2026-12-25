@echo off
rem Opens an admin> prompt. Type help for commands, invite for a friend's code.
cd /d "%~dp0"
title Thrice Owed admin
"Thrice Owed Server.console.exe" --headless -- admin %*
pause
