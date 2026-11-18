@echo off
rem Tarayicida denemek icin web surumunu uretir: build\web\index.html
rem Tek is parcacikli (thread_support=false): ozel sunucu basligi gerekmiyor,
rem herhangi bir statik sunucu yeter:  python -m http.server 8060 -d build\web
cd /d "%~dp0"
if not exist export_presets.cfg copy export_presets.template.cfg export_presets.cfg >nul
if not exist build\web mkdir build\web
godot_console --headless --path . --export-debug "Web" build/web/index.html
exit /b %errorlevel%
