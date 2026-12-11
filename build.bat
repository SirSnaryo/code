@echo off
setlocal EnableDelayedExpansion
title Modrinth Launcher (ad-free fork) - Build
cd /d "%~dp0"

echo ============================================================
echo  Modrinth App - ad-free / no-telemetry fork build
echo  Branch: arena/dc2fc173-code
echo ============================================================
echo.

REM ---- 0. Make sure we are on the right branch ----
for /f "tokens=*" %%b in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set CUR_BRANCH=%%b
if not "%CUR_BRANCH%"=="arena/dc2fc173-code" (
  echo [i] Current branch is "%CUR_BRANCH%". Switching to arena/dc2fc173-code...
  git checkout arena/dc2fc173-code || (echo [!] git checkout failed & goto :error)
)

REM ---- 1. Prerequisite checks ----
set "MISSING="
where node  >nul 2>nul || set "MISSING=%MISSING% Node.js"
where pnpm >nul 2>nul || set "MISSING=%MISSING% pnpm"
where cargo >nul 2>nul || set "MISSING=%MISSING% Rust"
where java  >nul 2>nul || set "MISSING=%MISSING% Java(JDK17)"

if defined MISSING (
  echo.
  echo [!] Missing required tool(s):%MISSING%
  echo.
  echo     Node.js 24.15.0 : https://nodejs.org  (matches .nvmrc)
  echo     pnpm 12.11.2    : npm install -g pnpm@12.11.2
  echo     Rust 1.95.0     : https://rustup.rs  then:  rustup toolchain install 1.95.0
  echo     Java JDK 17     : https://adoptium.net  (Gradle can also auto-download it)
  echo.
  echo     Also required:
  echo       - Visual Studio Build Tools with the "Desktop development with C++" workload
  echo       - WebView2 runtime (already present on Windows 11)
  goto :error
)

REM ---- 2. Required build env ----
set "SQLX_OFFLINE=true"
echo [i] SQLX_OFFLINE=%SQLX_OFFLINE%  (uses the committed .sqlx cache; no DB needed)

REM dotenvy reads packages/app-lib/.env at compile time for MODRINTH_API_BASE_URL.
REM It is gitignored, so create it from .env.prod (points at the real Modrinth API).
if not exist "packages\app-lib\.env" (
  if exist "packages\app-lib\.env.prod" (
    copy /Y "packages\app-lib\.env.prod" "packages\app-lib\.env" >nul
    echo [i] Created packages\app-lib\.env from .env.prod
  ) else (
    echo [!] packages\app-lib\.env.prod not found - MODRINTH_API_BASE_URL would be missing.
    goto :error
  )
)

REM ---- 3. Install JS dependencies (skip if already installed) ----
if not exist "node_modules" (
  echo.
  echo [i] Installing JS dependencies (pnpm install - first time takes a few minutes)...
  call pnpm install || goto :error
) else (
  echo [i] node_modules present - skipping pnpm install (delete it for a clean reinstall)
)

REM ---- 4. Build ----
echo.
echo [i] Building the app. The FIRST Rust compile is slow (10-20 min); later builds are fast.
echo.
call pnpm app:build
if errorlevel 1 goto :error

echo.
echo ============================================================
echo  BUILD COMPLETE
echo  Installer: apps\app\target\release\bundle\nsis\*.exe
echo ============================================================
goto :eof

:error
echo.
echo [!] Build failed - see the messages above.
pause
exit /b 1
