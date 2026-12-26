@echo off
cd /d "%~dp0Abendkueche"
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do (
 for %%G in ("%%~fD\Godot*_win64.exe") do if exist "%%~fG" (
  start "" "%%~fG" --path .
  exit /b
 )
)
godot --path .
if errorlevel 1 pause
