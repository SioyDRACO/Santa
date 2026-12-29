@echo off
setlocal
title Bad Day to be Santa
set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.8-stable_win64.exe"
if exist "%GODOT%\" set "GODOT="
if not exist "%GODOT%" (
  echo.
  echo   This game needs Godot 4.8, and it isn't in your Downloads folder.
  echo   Get it from https://godotengine.org/download, unzip it there, and try again.
  echo.
  pause
  exit /b 1
)
if not exist "%~dp0.godot\imported" (
  echo.
  echo   One moment. The toys are being painted. This happens only once.
  echo.
  start "" /wait "%GODOT%" --headless --path "%~dp0." --import
)
start "" "%GODOT%" --path "%~dp0." %*
