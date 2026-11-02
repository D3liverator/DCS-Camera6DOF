# Desarrollo

Todo lo que se publica está en `es/`. Aquí están las fuentes de lo que se genera y las pruebas.

| Carpeta | Qué es | Genera |
| --- | --- | --- |
| `configurador/src/` | piezas del configurador (HTML, CSS, JS); `NOTAS.md` = notas de diseño | `es/Camera6DOF-Configurador.html` con `configurador/build.sh` |
| `touchportal/Camera6DOF/` | plugin de Touch Portal (`entry.tp`, `plugin.ps1`, icono) | `es/TouchPortal/Camera6DOF.tpp` con `touchportal/build.sh` |
| `schema/` | esquema único de opciones (`opciones.py`: ruta, tipo, límites, valor de seguridad, texto) | con `python3 schema/build.py`: reglas de `sanitize()` en `shared.lua`, `configurador/src/schema_gen.js` y la «Referencia de opciones» del LEEME |
| `tests/` | pruebas del mod (Lua 5.1 simulado con `lupa`) y del configurador (Playwright) | — |
| `release.sh` | comprueba la versión, regenera, pasa las pruebas y crea `dist/Camera6DOF_v<versión>_ES.zip` | — |
| `notas_release.py` | notas de una Release: la sección `## vX.Y.Z` de `CHANGELOG.md` con cada párrafo en una línea (lo usa el workflow) | — |

La página `es/TouchPortal/Camera6DOF-Airshow.tpz2` no tiene fuente: es una exportación de Touch Portal (zip con
`data.json`, que lleva cada página como JSON dentro de una cadena). Se edita con un script que la abre, cambia y vuelve a
empaquetar conservando el formato (los `…` van escapados como `…`).

## Pruebas

```sh
pip install lupa playwright && python3 -m playwright install chromium   # una vez
python3 dev/tests/run_tests.py -j 4                 # todas; compara con dev/tests/baseline.txt
python3 dev/tests/run_tests.py t_groupfit test_bm   # solo las que contengan esos textos
python3 dev/tests/run_tests.py --update-baseline    # tras un cambio de comportamiento aceptado
```

Las pruebas del mod usan `tests/harness_*.lua`, que imitan las API de DCS (`Input`, `DCS.*`, `LoGetCameraPosition`,
`LoGetWorldObjects`…), y `tests/harness_net.lua`, una red UDP local simulada (`BUS`) por la que van el canal hook ↔ Export y el
control remoto: `BUS.send(puerto, texto)` manda un datagrama y `BUS.msgs('tgt')` da los mensajes de ese tipo que envió Export.
`t_canal.py` es el contrato de la fase 1 de la refactorización (lo que tiene que seguir funcionando en un jugador y en
multijugador) y `diag/` guarda scripts de medida que no se ejecutan solos. Cada prueba recibe una copia de `es/Saved Games/DCS/` cuyo `shared.lua` carga
antes `tests/fixtures/test_base.lua` (los valores por defecto de la v0.3.44), de modo que solo fija lo que le importa.
`baseline.txt` guarda el resultado esperado de cada prueba (desde la fase 0 de la refactorización no hay fallos conocidos).
Lo que cuenta es no empeorar.
