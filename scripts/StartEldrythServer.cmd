@echo off
setlocal
cd /d "%~dp0"
if not exist "Players\RadicalOrigins.exe" (
  echo Extract the entire archive first. Keep the Players folder beside this launcher.
  pause
  exit /b 1
)
echo Starting Eldryth. Keep the server running while people play.
echo Share the Players folder on your trusted LAN after Eldryth.server appears.
echo To play here too, open Players\RadicalOrigins.exe and click Start Game.
echo If prompted, allow the server on private networks only.
echo Server status is recorded in Eldryth.log.
start "" /wait "%~dp0Players\RadicalOrigins.exe" --headless --log-file "%~dp0Eldryth.log" -- --eldryth-host
if exist "Eldryth.log" type "Eldryth.log"
echo The server has stopped.
pause
