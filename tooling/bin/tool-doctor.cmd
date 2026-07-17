@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\agent-reach\tool-doctor.ps1" %*
