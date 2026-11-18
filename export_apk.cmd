@echo off
rem Telefonda denemek icin hata ayiklama imzali Android APK uretir:
rem   build\grimcore-debug.apk
rem Godot'nun Android ayarlari (JDK, SDK, anahtar) duzenleyici ayarlarinda.
if not exist build mkdir build
godot_console --headless --path "%~dp0." --export-debug "Android" build/grimcore-debug.apk
exit /b %errorlevel%
