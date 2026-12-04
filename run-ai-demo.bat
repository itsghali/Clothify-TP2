@echo off
setlocal
if "%~1"=="" (
    powershell.exe -NoProfile -File "%~dp0scripts\start-ai-demo.ps1"
) else (
    powershell.exe -NoProfile -File "%~dp0scripts\start-ai-demo.ps1" -ResultsDirectory "%~1"
)
exit /b %errorlevel%
