@echo off
rem Duman testini ekransiz calistir. Hata varsa cikis kodu 1 olur.
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot_console.exe"
where /q godot_console && set "GODOT=godot_console"
"%GODOT%" --headless --path "%~dp0." res://tests/smoke_test.tscn
exit /b %ERRORLEVEL%
