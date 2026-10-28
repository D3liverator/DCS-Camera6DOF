@echo off
rem Camera6DOF (Deliverator) - vigilante de cambio de instancia de DCS.
rem Ejecutalo UNA vez (al encender el PC, o ponlo en la carpeta de Inicio: Win+R, shell:startup) y deja la ventana abierta
rem (puedes minimizarla). Cierrala para detenerlo. Sirve para todas las instancias de DCS a la vez.
title Camera6DOF - vigilante de cambio de instancia
echo Camera6DOF: vigilante de cambio de instancia de DCS. Deja esta ventana abierta (puedes minimizarla).
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0switch_instance.ps1" -Persistent -Trigger "%TEMP%\Camera6DOF_switch.trigger" -Alive "%TEMP%\Camera6DOF_switch.alive" -Log "%TEMP%\Camera6DOF_SwitchHelper.log"
echo.
echo El vigilante ha terminado. Si hay un error arriba, copialo y enviamelo (tambien %TEMP%\Camera6DOF_SwitchHelper.log).
pause
