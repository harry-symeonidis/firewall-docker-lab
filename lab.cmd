@echo off
rem firewall-docker-lab, for the Windows command prompt: runs lab.ps1 with the same arguments.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0lab.ps1" %*
exit /b %ERRORLEVEL%
