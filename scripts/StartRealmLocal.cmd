@echo off
setlocal
cd /d "%~dp0"
if not exist "RadicalOrigins.exe" (
  echo Extract this launcher beside RadicalOrigins.exe.
  pause
  exit /b 1
)
echo Starting the private loopback realm on 127.0.0.1:24680.
echo Keep this window open. Check RealmServer.log for the "Realm ready" message.
echo Open RadicalOrigins.exe normally in another window, then Join dedicated realm.
echo The server does not accept connections from other computers in this mode.
start "" /wait "%~dp0RadicalOrigins.exe" --headless --log-file "%~dp0RealmServer.log" -- --realm-server=24680,127.0.0.1
echo Realm process ended. See RealmServer.log for details.
pause
