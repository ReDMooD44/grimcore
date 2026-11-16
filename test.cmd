@echo off
rem Uc test paketini ekransiz calistir; isi test.ps1 yapiyor (zaman asimi,
rem ozet satiri kontrolu). Biri bile kalirsa cikis kodu 1.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test.ps1" %*
exit /b %ERRORLEVEL%
