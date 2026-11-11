# Traducción al inglés (provisional)

`en/` tiene la traducción al inglés del LEEME (`README.md`), de `Actualizar.cmd` (`Update.cmd`, llama al mismo `Actualizar.ps1`)
y del configurador (`Camera6DOF-Configurator.html`). No va en el zip de la Release. La versión completa en inglés queda para más adelante.

- `README.md` está traducido a mano: si cambia el LEEME, hay que cambiarlo a mano también.
- El configurador se genera desde el español: `apply.js` sustituye los textos de `es/Camera6DOF-Configurador.html` con las traducciones
  de `es_en.json` (texto en español → texto en inglés; los espacios del principio y del final se copian del original y el número de
  versión no cuenta) y avisa de los textos con acentos que no tienen traducción («FALTA»). Los textos sin acentos que no estén
  en el archivo se quedan en español: tras cambiar el configurador, abrir el resultado y repasarlo.
  `npm i acorn@8.12.1` (en una carpeta cualquiera, con `NODE_PATH`) y `node dev/en/apply.js`.
