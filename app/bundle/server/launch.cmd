@echo off
rem Launcher of the Minion app plugin on Windows. The Claude app starts it as
rem "cmd.exe /d /c <bundle>\server\launch.cmd" and talks MCP on its stdin and
rem stdout. fetch.ps1 makes sure the program of the pinned Minion version is
rem in the state folder (downloaded once, accepted only when its SHA-256
rem equals the pinned checksums.txt) and prints its path, nothing else; then
rem the program runs here with the app's stdin and stdout.
setlocal EnableExtensions DisableDelayedExpansion
if not defined USERPROFILE (
  echo minion-app: USERPROFILE is not set 1>&2
  exit /b 1
)
set "MINION_MANAGED_HOST=claude"
set "MINION_STATE_DIR=%USERPROFILE%\.minion-claude-app"
set "MINION_APP_PROGRAM="
for /f "usebackq delims=" %%P in (`%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0fetch.ps1" ^<NUL`) do set "MINION_APP_PROGRAM=%%P"
if not defined MINION_APP_PROGRAM exit /b 1
"%MINION_APP_PROGRAM%" mcp --allow-writes
exit /b %ERRORLEVEL%
