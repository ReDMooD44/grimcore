@echo off
rem Projeyi Godot editorunde ac.
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot.exe"
where /q godot && set "GODOT=godot"
"%GODOT%" --editor --path "%~dp0." %*
