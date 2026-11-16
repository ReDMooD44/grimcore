@echo off
rem Oyunu dogrudan oynat (editoru acmadan).
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot.exe"
where /q godot && set "GODOT=godot"
"%GODOT%" --path "%~dp0." %*
