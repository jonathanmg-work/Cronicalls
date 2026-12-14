@echo off
cd /d "%~dp0"
where py >nul 2>nul && (py server.py & goto :end)
where python >nul 2>nul && (python server.py & goto :end)
echo No encuentro Python. Instalalo desde python.org (marca "Add to PATH") y vuelve a abrir esto.
:end
pause
