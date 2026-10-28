@echo off
rem Camera6DOF (Deliverator) - prueba del control remoto (el canal que usara el plugin de Touch Portal).
rem Arrancalo con DCS en una mision. Si usas otros puertos, cambia los numeros de -Ports (instancia 1, instancia 2).
rem Cierra Touch Portal antes: los dos escuchan el estado en el puerto 47700.
title Camera6DOF - prueba del control remoto
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0remote_test.ps1" -Ports 47713,47714 -NotifyPort 47700
echo.
echo La prueba ha terminado. Si hay un error arriba, copialo y enviamelo.
pause
