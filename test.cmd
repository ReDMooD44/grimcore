@echo off
rem Iki test paketini ekransiz calistir. Biri bile kalirsa cikis kodu 1.
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot_console.exe"
where /q godot_console && set "GODOT=godot_console"

"%GODOT%" --headless --path "%~dp0." res://tests/smoke_test.tscn
set "SMOKE=%ERRORLEVEL%"
"%GODOT%" --headless --path "%~dp0." res://tests/rpg_test.tscn
set "RPG=%ERRORLEVEL%"

if not "%SMOKE%"=="0" exit /b 1
if not "%RPG%"=="0" exit /b 1
exit /b 0
