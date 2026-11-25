@echo off
title Prompt Search Builder - Web Server
cd /d "%~dp0"

if not exist "build\web\index.html" (
    echo [INFO] Folder build\web belum ada. Menjalankan flutter build web...
    call flutter build web
    if errorlevel 1 (
        echo [ERROR] Gagal build web.
        pause
        exit /b 1
    )
)

echo.
echo ====================================================
echo  Prompt Search Builder Web Server aktif di:
echo  http://localhost:8080
echo  (Jangan tutup jendela ini selama website dipakai)
echo ====================================================
echo.

start "" "http://localhost:8080"
python -m http.server 8080 --directory "%~dp0build\web"
pause
