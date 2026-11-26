@echo off
rem RamenSlot uninstaller.
rem Usage: uninstall.bat [-DryRun] [-Yes]
setlocal
set "PS1=%~dp0ramen_slot_setup.ps1"
if not exist "%PS1%" set "PS1=%~dp0scripts\ramen_slot_setup.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" -Mode Uninstall %*
set "RC=%ERRORLEVEL%"
if not defined RSLOT_NOPAUSE pause
exit /b %RC%
