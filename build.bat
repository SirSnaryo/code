@echo off
setlocal
title Modrinth Launcher (ad-free fork) - Build
pushd "%~dp0"

echo ============================================================
echo  Modrinth App - ad-free / no-telemetry fork build
echo  Branch: arena/dc2fc173-code
echo ============================================================
echo.

where node >nul 2>nul
if errorlevel 1 (
  echo [!] Node.js 24.15.0 is missing. Get it from https://nodejs.org
  pause
  exit /b 1
)

where pnpm >nul 2>nul
if errorlevel 1 (
  echo [!] pnpm is missing. Run: npm install -g pnpm@12.11.2
  pause
  exit /b 1
)

where cargo >nul 2>nul
if errorlevel 1 (
  echo [!] Rust is missing. Install from https://rustup.rs then: rustup toolchain install 1.95.0
  pause
  exit /b 1
)

where java >nul 2>nul
if errorlevel 1 (
  echo [!] Java JDK 17 is missing. Get it from https://adoptium.net
  pause
  exit /b 1
)

set SQLX_OFFLINE=true
echo [i] SQLX_OFFLINE=%SQLX_OFFLINE%  (uses committed .sqlx cache; no DB needed)

if not exist packages\app-lib\.env (
  if exist packages\app-lib\.env.prod (
    copy /Y packages\app-lib\.env.prod packages\app-lib\.env >nul
    echo [i] Created packages\app-lib\.env from .env.prod
  ) else (
    echo [!] packages\app-lib\.env.prod not found
    pause
    exit /b 1
  )
)

if not exist node_modules (
  echo [i] Installing JS dependencies (pnpm install - first time takes a few minutes)...
  call pnpm install
  if errorlevel 1 (
    echo [!] pnpm install failed
    pause
    exit /b 1
  )
) else (
  echo [i] node_modules present - skipping pnpm install
)

echo [i] Building the app. FIRST Rust compile is slow (10-20 min); later builds are fast.
call pnpm app:build
if errorlevel 1 (
  echo [!] Build failed - read the messages above
  pause
  exit /b 1
)

echo.
echo ============================================================
echo  BUILD COMPLETE
echo  Installer: apps\app\target\release\bundle\nsis\*.exe
echo ============================================================
pause
