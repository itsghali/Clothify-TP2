@echo off
setlocal
pushd "%~dp0" || exit /b 1

where node >nul 2>nul || goto :runtime
where npm >nul 2>nul || goto :runtime
where java >nul 2>nul || goto :runtime

call npm install --prefix security-tests --no-save --no-audit --no-fund
if errorlevel 1 goto :failed
if not exist "security-tests\node_modules\@firebase\rules-unit-testing\package.json" goto :dependencies
if not exist "security-tests\node_modules\firebase-tools\package.json" goto :dependencies

call npm --prefix security-tests run test:emulator
if errorlevel 1 goto :failed

popd
exit /b 0

:runtime
echo Node.js 24.12 or newer, npm, and Java must be installed and available on PATH.
goto :failed
:dependencies
echo Required security-test packages are missing after npm install.
:failed
popd
exit /b 1
