@echo off
rem Launcher of the Minion app plugin on Windows. The Claude app starts it as
rem "cmd.exe /d /c <bundle>\server\launch.cmd" and talks MCP on its stdin and
rem stdout. fetch.ps1 makes sure the program of the pinned Minion version is
rem in the state folder (downloaded once, accepted only when its SHA-256
rem equals the pinned checksums.txt) and fails otherwise; then the program
rem runs here with the app's stdin and stdout. Its path is built here, not
rem read from fetch.ps1's output, which would pass the console code page.
setlocal EnableExtensions DisableDelayedExpansion
if not defined USERPROFILE (
  echo minion-app: USERPROFILE is not set 1>&2
  exit /b 1
)
set "MINION_MANAGED_HOST=claude"
set "MINION_STATE_DIR=%USERPROFILE%\.minion-claude-app"
set "MINION_APP_VERSION="
for /f "usebackq delims=" %%V in ("%~dp0VERSION") do if not defined MINION_APP_VERSION set "MINION_APP_VERSION=%%V"
if not defined MINION_APP_VERSION (
  echo minion-app: the plugin's VERSION file is not usable 1>&2
  exit /b 1
)
rem The processor as fetch.ps1 names it: its folder is programs\<version>-<arch>.
set "MINION_APP_ARCH=%PROCESSOR_ARCHITECTURE%"
if defined PROCESSOR_ARCHITEW6432 set "MINION_APP_ARCH=%PROCESSOR_ARCHITEW6432%"
if /i "%MINION_APP_ARCH%"=="AMD64" set "MINION_APP_ARCH=amd64"
if /i "%MINION_APP_ARCH%"=="ARM64" set "MINION_APP_ARCH=arm64"
%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0fetch.ps1" <NUL >NUL
if errorlevel 1 exit /b 1
"%MINION_STATE_DIR%\programs\%MINION_APP_VERSION%-%MINION_APP_ARCH%\minion.exe" mcp --allow-writes
exit /b %ERRORLEVEL%
