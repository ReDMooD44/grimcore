@echo off
rem Telefonda denemek icin hata ayiklama imzali Android APK uretir:
rem   build\grimcore-debug.apk
rem Godot'nun Android ayarlari (JDK, SDK, anahtar) duzenleyici ayarlarinda.
cd /d "%~dp0"
rem export_presets.cfg git disinda (ileride sifre icerebilir); yoksa sablondan.
if not exist export_presets.cfg copy export_presets.template.cfg export_presets.cfg >nul
if not exist build mkdir build
godot_console --headless --path . --export-debug "Android" build/grimcore-debug.apk
exit /b %errorlevel%
