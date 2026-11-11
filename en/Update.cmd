@echo off
rem Camera6DOF: installs or updates the mod in your DCS folders (Saved Games). See README.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Actualizar.ps1" %*
pause
