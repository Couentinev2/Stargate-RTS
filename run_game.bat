@echo off
cd /d "%~dp0"
set GODOT=tools\godot\Godot_v4.8-stable_win64.exe
if not exist "%GODOT%" (
  echo Godot binary not found in tools\godot. Download Godot 4.8 stable for Windows from
  echo https://github.com/godotengine/godot/releases and unzip it into tools\godot\
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
