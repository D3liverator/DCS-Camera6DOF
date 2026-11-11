# Traducción al inglés (v0.14.1, provisional)

`en/` tiene la traducción al inglés del LEEME (`README.md`), de `Actualizar.cmd` (`Update.cmd`, llama al mismo `Actualizar.ps1`)
y del configurador (`Camera6DOF-Configurator.html`). No va en el zip de la Release. La versión completa en inglés queda para más adelante.

- `README.md` está traducido a mano: si cambia el LEEME, hay que cambiarlo a mano también.
- El configurador se genera desde el español: `ext.js` saca los textos de `es/Camera6DOF-Configurador.html` (`uniq.txt`, índice y
  texto) y `apply.js` los sustituye con las traducciones de `t1.tsv` / `t2.tsv` (`índice<TAB>texto`; `X:<texto español><TAB>texto`
  para los que no tienen índice). Los espacios del principio y del final se copian del original.
  `npm i acorn@8.12.1` y `node dev/en/apply.js es/Camera6DOF-Configurador.html en/Camera6DOF-Configurator.html`.
  Si el configurador cambia, los índices de `uniq.txt` dejan de valer: volver a sacar `uniq.txt` con `ext.js` y revisar los textos nuevos.
