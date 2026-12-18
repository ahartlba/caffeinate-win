@echo off
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0lib\caffeinate.ps1" %*
exit /b %ERRORLEVEL%
