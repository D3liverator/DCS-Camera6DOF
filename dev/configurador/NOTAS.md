# Camera6DOF Configurador: notas de diseño

## Dirección
"Instrumento sobre carta": papel de carta gris-verdoso con tinta, y una pantalla MFD de cabina (fósforo turquesa sobre negro verdoso, también en modo claro) como único elemento memorable: ahí viven la curva de respuesta y el código Lua, enmarcados por un bisel con "teclas" (Generado/Actual/Copiar, selector de curva, sonda de entrada). Todo lo demás es plano y discreto: filas con filetes, sin tarjetas apiladas. Los deslizadores son faders (mando rectangular), referencia directa a los mandos de cabina.

## Tokens
- Claro: papel #E8ECE6, superficie #F4F6F1, tinta #15201C, atenuado #4D5C56, filete #BAC4BA, acento azul señal #0D5C9E, ámbar "modificado" #8A5000 (relleno #E2A11B), ok #1B7348.
- Oscuro: #0F1518 / #172025 / #E3EAE6 / #9DAFA8 / #33434A, acento #74B9F2, ámbar #F0B340.
- MFD (igual en ambos): fondo #07120F, fósforo #8CF0DC, atenuado #6FAE9F, rejilla #1B3832, ámbar #F2C45A, bisel #2A3530.
- Tipografía: títulos y etiquetas en Bahnschrift / DIN Alternate / Roboto Condensed (stack del sistema, tono DIN de aviación), con system-ui de respaldo; texto en system-ui; código en ui-monospace/Consolas. Escala: 25 (sección), 17 (subgrupo), 14.5 (etiqueta), 12.5 (ayuda). Sin mayúsculas en etiquetas ni numeración.
- Espaciado: base 4; filas 11px verticales, secciones separadas 38px, radios 5 (controles) y 8 (grupos), MFD 10.

## Layout
- >=1180 px: raíl de secciones (con punto ámbar = sección con cambios sin guardar) | columna de filas etiqueta/control | MFD fijo (curva arriba, código debajo, ocupa el alto). Cabecera fija con pestañas, estado y acciones.
- <1180 px: el raíl pasa a tira fija arriba con scroll-spy; el MFD pasa a cajón inferior (botón "Curva y código" en el dock, Esc cierra, a >=700 px se muestra en dos columnas); el dock fija estado y Guardar siempre a mano.
- Las filas de campo usan container queries (dos columnas si hay >=540 px, apiladas si no).
- Ejes: lista de filas plegables con icono de movimiento y resumen en una línea ("JOY_Y · invertido · 2 ajustes propios"); opciones avanzadas anidadas y overrides con conmutador "usar valor propio" que muestra el valor global como marcador.
- Pestaña DCS: bloque Archivo (conexión, selector, hechos, aviso fijo de solo lectura), buscador que filtra y abre grupos, grupos plegables con contador de modificados, lista de cambios con "orig -> nuevo" y volver al original.

## Qué mejora respecto a un formulario largo
- Navegación por secciones con indicador de cambios, en vez de scroll ciego.
- Curva y código siempre visibles (o a un toque), con líneas modificadas resaltadas frente a lo guardado; la curva se redibuja en vivo y permite probar una entrada.
- Los valores fuera del rango del deslizador pero dentro del rango duro se marcan en ámbar con una nota, en lugar de truncarse en silencio.
- Marcas de cambio por campo, por sección y por pestaña; deshacer en las acciones destructivas (restaurar, cargar, borrar perfil).
- Densidad pensada para ventanas pequeñas (dock, iconos en acciones a 390 px, resúmenes de una línea).

## Estructura JS
`state` con rutas 'speed.move' (y 'view/Clave.con.puntos' para los diccionarios planos de DCS), `get/set/bind`; controles `numField(path,label,smin,smax,step,ayuda,{unit,hard})`, `selField`, `boolField`, `textField`, `ovField`, `chipList`, `axisCard`, `accordion`; secciones `render*`; `derived()` refresca estado, raíl, curva y código tras cada cambio.

## Notas y limitaciones
- Datos de ejemplo; la conexión de carpetas y "Abrir archivo" están simulados (no se interpreta el Lua). Descargar sí genera el archivo.
- Bahnschrift solo existe en Windows; en Linux/macOS cae a system-ui y se pierde parte del carácter.
