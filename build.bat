@echo off
setlocal
title Modrinth Launcher build
pushd "%~dp0"

for /f "delims=" %%b in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "BRANCH=%%b"
if "%BRANCH%"=="" set "BRANCH=unknown"

echo ============================================================
echo  Modrinth App - ad-free fork build
echo  Branch: %BRANCH%
echo ============================================================
echo.

where node >nul 2>nul
if errorlevel 1 (
  echo Node.js 24.15.0 is missing. Get it from nodejs.org
  pause
  exit /b 1
)

where pnpm >nul 2>nul
if errorlevel 1 (
  echo pnpm is missing. Run: npm install -g pnpm@12.11.2
  pause
  exit /b 1
)

where cargo >nul 2>nul
if errorlevel 1 (
  echo Rust is missing. Install from rustup.rs then: rustup toolchain install 1.95.0
  pause
  exit /b 1
)

where java >nul 2>nul
if errorlevel 1 (
  echo Java JDK 17 is missing. Get it from adoptium.net
  pause
  exit /b 1
)

set SQLX_OFFLINE=true
echo SQLX_OFFLINE set - using committed sqlx cache, no database needed

if not exist packages\app-lib\.env (
  copy /Y packages\app-lib\.env.prod packages\app-lib\.env >nul
  echo Created packages\app-lib\.env from .env.prod
)

if not exist node_modules (
  echo Installing JS dependencies - first time takes a few minutes
  call pnpm install
  if errorlevel 1 (
    echo pnpm install failed
    pause
    exit /b 1
  )
) else (
  echo node_modules present - skipping pnpm install
)

echo Building the app. First Rust compile is slow, 10 to 20 minutes. Later builds are fast.
call pnpm app:build
if errorlevel 1 (
  echo Build failed - read the messages above
  pause
  exit /b 1
)

echo.
echo ============================================================
echo  BUILD COMPLETE
echo  Installer: apps\app\target\release\bundle\nsis
echo ============================================================
pause
