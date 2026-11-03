@echo off
rem Camera6DOF: instala o actualiza el mod en tus carpetas de DCS (Saved Games). Ver LEEME.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Actualizar.ps1" %*
pause
