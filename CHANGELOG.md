# Historial de cambios

Versiones del mod Camera6DOF (paquete en español, `es/`). Las versiones desde la v0.3.49 se publican como
[Releases](../../releases) con su tag `vX.Y.Z`.

## v0.46.1

**Modo cabina: los topes se vuelven a medir también en los aviones cuyas vistas no están en `Views.lua`.**

- El mod recuerda los topes de la cabeza de cada avión (`Config\Camera6DOF_Cabinas.lua`) y los mide de nuevo si cambian los archivos de los que salen. Solo miraba `Server.lua` y un archivo llamado exactamente `Views.lua` en la carpeta del avión; hay mods que reparten sus vistas en otros archivos (el F-104: `ViewsF104A.lua` y `ViewsF104Cmn.lua`), y al ampliar ahí los límites el mod seguía con los topes antiguos hasta borrarlos a mano. Ahora cuentan todos los `Views*.lua` de la carpeta del avión.
- En los aviones con solo `Views.lua` no cambia nada: lo ya medido se conserva. En los que tienen más archivos de vistas, los topes se miden de nuevo una vez (la primera vez que tomes su cabina con esta versión); la escala y los desfases se conservan.

**Qué instalar:** `Actualizar.cmd` (cambia `Scripts`). Los plugins, las páginas y la DLL no cambian.

**Qué probar:** con el F-104 y sus límites ampliados, tomar la cabina sin borrar nada de `Camera6DOF_Cabinas.lua`: en el log debe salir que los topes se miden de nuevo y la cabeza debe llegar hasta los límites nuevos.

## v0.46.0

**Sin tirón al elegir o editar un recorrido largo, y una medida de lo que tarda el mod en tu DCS.**

- **Recorridos largos sin tirón:** calcular la curva de un recorrido de 20-40 keyframes tarda 10-25 ms, más que un fotograma a 90 fps, y se hacía de golpe al elegirlo o al cambiarle algo (añadir un keyframe, cambiar una velocidad). Ahora se hace a trozos de menos de 1 ms, uno por fotograma: en un cuarto de segundo está, y entonces salen en Touch Portal la duración y la velocidad del tramo. Si pulsas Play antes de que termine, se acaba en ese momento (como antes). La curva es exactamente la misma.
- **Medir lo que tarda el mod** (`debug.timing`; en el configurador, *Avanzado* → *Grabador* → *Medir lo que tarda el mod*): cada 30 s el mod anota en `Logs\Camera6DOF_Hook.log` una línea `tiempos en 30 s:` con la media y el peor fotograma del hook (mandos, control remoto, modo cabina) y del motor (la cámara), y cuántos fotogramas pasaron de 1 y de 3 ms. El configurador enseña el resumen de la última sesión en *Primeros pasos* («Lo que tarda el mod»). Sirve para saber, con datos de tu PC y no de mis pruebas, si queda algo que valga la pena optimizar. Viene apagado.
- **`c6input.dll`** lleva una función nueva, un reloj preciso para esa medida. No cambia nada de la lectura de los mandos y lo ya comprobado de tus mandos se conserva. Sin la DLL (`input_source = 'dcs'`) se mide con el reloj de Lua, que va de 1 ms en 1 ms: vale la media, no el peor fotograma.

**Qué instalar:** `Actualizar.cmd` **con DCS cerrado** (cambia la DLL; si DCS la tiene abierta no se puede sustituir y la medida usaría el reloj de 1 ms). Los plugins y las páginas no cambian.

**Qué probar:** (1) elegir y editar un recorrido largo: no debe notarse ningún tirón y la duración aparece un instante después; reproducirlo debe ir igual que antes. (2) Encender *Medir lo que tarda el mod*, guardar, volar una sesión normal (seguimiento, vista de avión, recorridos, las dos instancias si quieres) y mandarme `Logs\Camera6DOF_Hook.log`, o decirme lo que pone el configurador en «Lo que tarda el mod».

## v0.45.2

**Revisión de todo el mod** (hook, motor, lectura de mandos, plugins de Touch Portal y de Stream Deck, vigilante de cambio de ventana, instalador y configurador), no solo de lo último. Salen seis fallos pequeños y dos mejoras; no cambia nada de cómo se usa.

- **Touch Portal y Stream Deck: los nombres del recorrido anterior y del siguiente** (los de las flechas de la página de recorridos) salían con los espacios y los acentos codificados («Pasada%20baja»). Ya salen bien. **Plugin de Touch Portal v42 y de Stream Deck 1.5: hay que reimportarlos.**
- **Plugin de Touch Portal, menos trabajo:** recalculaba todos los estados diez veces por segundo aunque no hubiera cambiado nada. Ahora solo cuando llega un estado distinto del mod, cambia la instancia de destino o la ventana activa, y de todos modos cada medio segundo. En la tablet debería notarse en el uso de procesador de PowerShell con DCS parado o en el menú.
- **Modo cabina:** si se apagaba estando fuera (en la vista onboard) y se volvía a tomar, en la salida siguiente no se ponía el zoom de la cabina y la vista onboard se quedaba con el que tuviera F11.
- **Seguimiento tomado y modo grupo al cambiar de misión:** si DCS empezaba una misión sin avisar del final de la anterior, los botones de «tomar seguimiento» y del modo grupo seguían encendidos en Touch Portal sin estarlo.
- **Configurador, varias instancias:** con un `remote.port` escrito a mano en el archivo, al guardar se copiaba el mismo puerto a todas las instancias y la segunda no podía abrir su control remoto. Ahora cada una lleva el suyo, a la misma distancia de su `udp_port`.
- **Vigilante de cambio de ventana:** olvida lo aprendido de un DCS que se ha cerrado (Windows reutiliza los números de proceso y, con mala suerte, otro DCS se podía tomar por la instancia anterior); su registro (`%TEMP%\Camera6DOF_SwitchHelper.log`) ya no crece sin fin (se empieza de cero al pasar de 1 MB) y una línea suya que salía cortada sale entera. Va también dentro de los dos plugins.
- **Control remoto:** un error inesperado al atender sus órdenes ya no puede dejar a la cámara sin órdenes en ese fotograma (se anota en el log y se sigue).
- **Seguimiento, algo menos de trabajo por fotograma:** la firma del grupo seguido se calculaba (ordenando sus aviones) en cada fotograma; ahora, una vez por cambio de grupo.

Revisado sin encontrar nada que cambiar: el motor de la cámara libre y de la vista de avión, los marcadores, el grabador, la lectura directa de los mandos (`c6input.dll`, que no cambia) y el instalador. Dos cosas que se quedan como están, por si interesan: `Actualizar` guarda una copia de la versión anterior en `Saved Games\Camera6DOF_copias` cada vez y nunca borra las antiguas (se pueden borrar a mano), y con un mando desenchufado la DLL intenta recuperarlo en cada fotograma (no se ha podido medir aquí si eso cuesta algo).

**Qué instalar:** `Actualizar.cmd` (cambian `Scripts`) y **reimportar el plugin de Touch Portal** (`Camera6DOF.tpp`, v42) o el de Stream Deck (1.5). El configurador es el del paquete. Las páginas de Touch Portal no cambian.

**Qué probar:** en la página de recorridos, con recorridos cuyo nombre tenga espacios, los rótulos de las flechas de recorrido anterior / siguiente. Lo demás debe ir igual que en la v0.45.1.

## v0.45.1

**Revisión del código: fallos en recorridos en bucle y menos trabajo con muchos aviones.** No cambia nada de cómo se usa el mod.

- **Recorrido en bucle con el último keyframe en el sitio del primero** (para acabar la vuelta girando donde empezó): la cámara se paraba a girar en el keyframe anterior, lejos de allí, y después hacía el último tramo. Ahora llega hasta el sitio, para, gira y sigue la vuelta.
- **Recorrido en bucle con todos los keyframes en el mismo sitio** (una panorámica que solo gira, tres keyframes o más): no se reproducía (la cámara se quedaba quieta y el recorrido figuraba «en marcha»). Ahora gira pasando por la orientación de cada keyframe.
- **Sin tirón al pulsar Play en un recorrido largo:** la curva ya no se vuelve a calcular al reproducir (en un recorrido de 20-40 keyframes eran 10-25 ms en ese fotograma); se usa la que ya está calculada para el estado.
- Si el archivo de recorridos no se puede escribir, el cambio que no se guardó ya no se queda «hecho» en memoria.
- **Misiones con muchos aviones:** la lista de aviones ordenada por nombre (para Touch Portal y para el foco de DCS-Depth-of-Field) se hace una sola vez por fotograma y, si los aviones son los mismos, sin volver a ordenarla. Antes se ordenaba entre dos y seis veces por segundo. Medido en pruebas con 360 aviones: los fotogramas más cargados del mod bajan de ~1,7 a ~1,3 ms, y con DCS-Depth-of-Field de ~2,4 a ~1,3 ms (el resto de fotogramas, ~0,1 ms). Con pocos aviones no se nota.
- La prueba de órdenes al azar incluye las órdenes nuevas de recorridos y se ha pasado con 12 semillas (18 600 órdenes): ni un error ni una cámara no válida.

**Qué instalar:** solo el mod (`Actualizar.cmd`). Los plugins de Touch Portal y Stream Deck no cambian.

**Qué probar:** nada en especial; si usas recorridos en bucle que terminan donde empiezan, comprueba que el final de la vuelta va como esperas.

## v0.45.0

**Ir a un recorrido: dejar uno preparado en cada instancia.** Acción nueva *Route: go to route number* (Touch Portal, plugin v41; Stream Deck 1.4, *Go to route*), con dos números: recorrido y keyframe.

- **Elige el recorrido para esa instancia** y lleva la cámara a ese keyframe (dos pulsaciones seguidas = sin viaje), **sin reproducirlo**. Después, *Play* reproduce el elegido.
- Los recorridos son los mismos en las dos instancias (comparten el archivo de `Bookmarks`), pero cada instancia tiene su recorrido elegido: puedes dejar uno preparado en cada una y lanzarlos con *Play* en cada instancia.
- Si el keyframe no existe, elige el recorrido igual y avisa; si el recorrido no existe, no cambia nada. Desde otra vista de DCS entra en F11 y va al keyframe sin viaje.

**Qué instalar:** el mod (`Actualizar.cmd`); reimportar el plugin de Touch Portal (`TouchPortal\Camera6DOF.tpp`). Si usas Stream Deck, reinstala su plugin. El configurador solo cambia de número de versión.

**Qué probar:** en Touch Portal, un botón *Route: go to route number* con el recorrido 1 en la instancia 1 y otro con el recorrido 2 en la instancia 2. Pulsa cada uno: cada instancia debe ir al keyframe pedido de su recorrido y quedarse quieta; luego *Play* en cada instancia reproduce el suyo.

## v0.44.0

**Recorridos con velocidad por tramo y curva redondeada.** Antes cada keyframe se alcanzaba en sus segundos y la cámara pasaba exactamente por él, y el movimiento se veía «elástico». Ahora:

- **Forma siempre redondeada** (B-spline): empieza en el primer keyframe y acaba en el último; por los de en medio **no pasa exactamente**, se acerca a ellos sin picos ni lazos (en una esquina de 90°, corta un sexto de la diagonal). Cuanto más juntos los keyframes, más se ciñe a ellos.
- **Velocidad por tramo en m/s:** cada keyframe guarda la del tramo que llega a él, y la cámara la mantiene constante en todo el tramo.
- **Transición suave entre tramos:** la velocidad pasa de la de un tramo a la del siguiente poco a poco, en los segundos de **transición** del recorrido (por defecto `bookmarks.route_blend` = 3 s; cada recorrido puede llevar la suya). Sin bucle, también arranca y frena en ese tiempo.
- **Paradas:** si la trayectoria da la vuelta (ida y vuelta, bucle de dos keyframes) la cámara frena hasta parar ahí y vuelve a arrancar; dos keyframes en el mismo sitio = la cámara para, gira sin moverse durante los segundos del segundo y sigue. El giro y el zoom llegan a los de cada keyframe cuando la cámara pasa por su sitio.
- **Touch Portal (plugin v40):** órdenes *Speed: faster / slower (leg to the chosen keyframe)*, por escalones (… 20, 25, 30, 40, 50, 60 … m/s), y estado con la velocidad del tramo al keyframe elegido. La página de recorridos pasa a **8 × 5**: fila nueva con *más despacio · VELOCIDAD · más deprisa*. **Stream Deck 1.3:** las mismas órdenes.
- **Configurador:** cada keyframe tiene su **velocidad** (m/s) y sus segundos («viaje inicial» en el primero; «si solo gira» en los demás); cada recorrido, su **transición**. Ajustes nuevos: velocidad de un keyframe nuevo (`bookmarks.route_speed`, 30 m/s) y transición (`bookmarks.route_blend`).
- **Recorridos guardados antes:** sin velocidad, cada tramo toma la que daban sus segundos (distancia / tiempo). Al cambiar una velocidad se guarda ya en m/s.

**Qué instalar:** el mod (`Actualizar.cmd`) y el configurador nuevo; reimportar el plugin de Touch Portal (`TouchPortal\Camera6DOF.tpp`) y la página `TouchPortal\Camera6DOF-Recorridos.tpz2` (borra antes la anterior). Si usas Stream Deck, reinstala su plugin.

**Qué probar:** haz un recorrido de 4 o 5 keyframes, ponle velocidades distintas a dos tramos (por ejemplo 30 y 80 m/s) con los botones de la página y reprodúcelo: cada tramo debe ir a su velocidad, el cambio debe notarse suave y sin bucle debe arrancar y frenar sin tirón. Prueba también el bucle y cambiar la transición en el configurador.

## v0.43.0

**Página de recorridos como la de elegir y tomar** (Touch Portal, plugin v39).

- **Las flechas eligen y el centro toma**, como en la página Airshow con los aviones y los marcadores:
  - **Recorridos:** ◀ / ▶ eligen el recorrido y muestran el **nombre** del que elegirían; el botón central (nombre, posición, keyframes y duración del elegido) lo **reproduce** al pulsarlo (dos veces = corte), y se pone verde mientras va.
  - **Keyframes:** ◀ / ▶ eligen el keyframe **sin mover la cámara** y muestran cuál elegirían (2/5); el central dice cuál está elegido y, al pulsarlo, **lleva la cámara** a él (dos veces = sin viaje).
- Fuera los botones *▶ RECORRIDO 1 … 8* y *KEYFRAME 1 … 8*: la página queda en 8 × 4. Añadir, insertar, sustituir y borrar trabajan sobre el keyframe elegido.
- **Mod:** órdenes nuevas *Choose: next / previous keyframe* (`rt_kf_sel_next`, `rt_kf_sel_prev`) y *Take: chosen keyframe* (`rt_kf_take`); el estado lleva los nombres de los recorridos anterior y siguiente. Las órdenes de antes (*Next / previous keyframe*, que van al keyframe directamente) siguen igual.
- **Plugin de Touch Portal v39:** esas órdenes y los estados *Previous / Next route* y *Previous / Next keyframe to choose*. **Plugin de Stream Deck 1.2:** las mismas órdenes; las teclas de recorrido anterior / siguiente muestran el nombre del que elegirían.

**Qué instalar:** el mod (`Actualizar.cmd`); reimportar el plugin de Touch Portal (`TouchPortal\Camera6DOF.tpp`) y la página `TouchPortal\Camera6DOF-Recorridos.tpz2` (borra antes la anterior). Si usas Stream Deck, reinstala su plugin.

**Qué probar:** en la página de recorridos, las flechas de recorrido deben mostrar los nombres de al lado y el centro reproducir; las de keyframe deben cambiar el número sin mover la cámara, y el centro llevarla al elegido.

## v0.42.0

**Recorridos sin efecto «elástico»** y **página de Touch Portal para los recorridos** (con el plugin v38).

### Recorridos: curva nueva

Con keyframes mal repartidos (dos juntos y uno lejos) la curva de antes **se pasaba del keyframe y volvía**: en una prueba con keyframes a 0, 10 y 1000 m, se iba 67 m más allá del primero y del último y retrocedía. Además, como cada tramo dura lo mismo sea largo o corto, la cámara aceleraba y frenaba en cada keyframe. Ahora la **forma** y el **ritmo** se calculan aparte:

- **Forma:** Catmull-Rom centrípeta con las tangentes recortadas. Pasa exactamente por cada keyframe, sin lazos, sin picos y **sin salirse nunca del tramo**.
- **Ritmo:** la distancia recorrida avanza con una interpolación monótona: **llega a cada keyframe en sus segundos**, **nunca retrocede ni se pasa** y la velocidad cambia **sin saltos** de un tramo a otro. Sin bucle, arranca y acaba parada.
- **Giro y zoom:** llegan a cada keyframe a la vez que la posición y **tampoco se pasan**.
- Si la trayectoria da la vuelta en un keyframe (ir y volver), la cámara llega a él parada; dos keyframes en el mismo sitio = gira o hace zoom sin moverse.
- No cambia nada en cómo se crean: los mismos keyframes, con los mismos segundos.

### Página de Touch Portal para los recorridos y plugin v38

Página nueva `TouchPortal\Camera6DOF-Recorridos.tpz2` (8 × 5).

- **Página nueva** para crear, editar y previsualizar recorridos desde la tableta, siempre en la instancia activa (vale con una o dos instancias): elegir recorrido y crear uno nuevo; ir al keyframe anterior / siguiente / 1 … 8 (la cámara viaja a él); añadir, insertar detrás, sustituir y borrar keyframes; reproducir (dos pulsaciones = corte), parar, bucle, y reproducir el recorrido 1 … 8. El botón del recorrido muestra su nombre, posición, keyframes y duración; el del keyframe actual, cuál es; *REPRODUCIR* se pone verde mientras va y dice por qué keyframe pasa; *BUCLE*, verde si está puesto.
- **Plugin v38:** eventos nuevos *Route playing changes*, *Route loop changes* y *Refresh text: route data* (grupo *Routes*), que usa la página. Las páginas anteriores siguen igual.

**Qué instalar:** el mod (`Actualizar.cmd`); el plugin de Touch Portal (`TouchPortal\Camera6DOF.tpp`, reimportarlo) y la página `TouchPortal\Camera6DOF-Recorridos.tpz2` (*Importar página*; si ya la importaste, bórrala antes: la primera que te mandé no se dibujaba entera). El configurador solo cambia de número de versión.

**Qué probar:** en F11, con la página de recorridos: *NUEVO RECORRIDO*, mueve la cámara y *AÑADIR* tres o cuatro veces, a distancias muy distintas (dos keyframes cerca y uno lejos); *REPRODUCIR*: la cámara no debe pasarse de ningún keyframe ni volver atrás, ni acelerar y frenar a tirones en cada uno. *◀ / ▶ KEYFRAME* deben llevar la cámara a cada uno y el botón central decir cuál es; *REPRODUCIR* debe ponerse verde y contar los keyframes; *BUCLE* debe cambiar de color. La curva está probada aquí con keyframes simulados (sin pasarse, sin retroceder, velocidad sin saltos, bucle continuo); la página no la he podido abrir en Touch Portal.

## v0.41.3

**Configurador: `Saved Games\DCS` ya no se confunde con la instalación de DCS.** Al conectar `Saved Games\DCS`, si dentro había una carpeta `bin` o `CoreMods` (las crean algunos mods y programas), el configurador decía «"DCS" es la carpeta de instalación de DCS» y no la aceptaba. Ahora mira primero lo que solo tiene Saved Games (su `Config` con `options.lua` o los archivos del mod, o la carpeta `Logs`) y la reconoce. La carpeta de instalación de verdad se sigue rechazando.

**Qué instalar:** solo el configurador nuevo (`Camera6DOF-Configurador.html`, va en el zip). El mod no cambia salvo el número de versión.

**Qué probar:** «Conectar carpeta» → `Saved Games\DCS`: debe decir «DCS\Config conectada» y cargar tu configuración.

## v0.41.2

**Ir a marcador N: dos pulsaciones = corte.** El botón *Bookmark → Go to number* de Touch Portal (y su tecla de Stream Deck) funciona ahora como los botones de tomar: **pulsado dos veces seguidas (menos de 1 s) con el mismo número, la cámara salta al marcador sin transición**, también a mitad de un viaje. Una pulsación sigue siendo la transición suave de siempre; dos números distintos seguidos, o el mismo con más de 1 s entre pulsaciones, también.

**Qué instalar:** el mod (`Actualizar.cmd`). Los plugins de Touch Portal y Stream Deck no cambian (no hay que reimportarlos); el configurador solo cambia de número de versión.

**Qué probar:** un botón *Go to number* en F11: una pulsación = viaje suave; dos rápidas = corte al marcador. Con el viaje ya empezado, una segunda pulsación del mismo botón debe cortar en el acto.

## v0.41.1

**De la órbita libre a onboard: otra vez viaje a la cámara del avión, y ahora sin tirón.**

- **Vuelve el viaje al marcador.** Lo de la v0.41.0 (la cámara se quedaba donde estaba y se enganchaba al avión) está quitado: *Take: onboard* desde la órbita libre lleva siempre la cámara, con una transición suave, a la cámara elegida del avión, a cualquier distancia. Ya no hace falta pulsar dos veces.
- **El viaje ya no da un tirón al salir si el avión está virando.** El destino (la cámara del avión) se mueve con el avión y además gira con él, y al calcular la salida del viaje no se contaba ese giro: la cámara pasaba de golpe de estar quieta respecto al avión a moverse (4,6 m/s en un fotograma con una cámara a 15 m de un avión que vira; más con un tonel). Ahora sale desde cero y acelera poco a poco. Pasaba desde siempre en este cambio, no solo en la v0.41.0.
- Lo demás de la v0.41.0 (las dos instancias desde el configurador, «Soltar ejes colgados») y la suelta gradual de onboard a órbita libre de la v0.40.1 siguen igual.

**Qué instalar:** el mod (`Actualizar.cmd`). El configurador solo cambia de número de versión; la DLL y los plugins no cambian.

**Qué probar:** órbita libre junto a un avión que vira o hace un tonel y *Take: onboard*: la cámara debe ir a la cámara elegida del avión en 10 s, arrancando suave, sin salto.

## v0.41.0

**Órbita libre → onboard sin viaje, las dos instancias se guardan a la vez desde el configurador, y «Soltar ejes colgados» desaparece con la lectura directa.**

- **De la órbita libre a onboard, la cámara se queda donde está.** Si está a menos de 300 m del avión, *Take: onboard* (o el botón de onboard) ya no la hace viajar 10 s a la cámara del avión: la deja donde está y la **engancha al avión poco a poco** (en `chase.speed_blend` segundos, 3, empieza a girar con él; es lo contrario de la suelta de la v0.40.1, sin saltos de posición ni de velocidad). Esa posición pasa a ser la cámara onboard, y los ejes siguen como iban. **Para ir a la cámara elegida del avión, pulsa *Take: onboard* otra vez** (viaje de siempre; dos pulsaciones seguidas = corte a esa cámara). A más de 300 m, o desde la órbita o la cámara libre, todo como antes.
- **Configurador: varias instancias a la vez.** Conecta `Saved Games` (la carpeta que contiene `DCS` y `DCS.instancia1`) en vez de una de ellas: el configurador las reconoce todas, enseña y edita la de `DCS` y, **al guardar, escribe la misma configuración en todas, cada una con su puerto** (`udp_port`, lo único distinto). *Primeros pasos* lista las instancias, su puerto y si alguna tiene una configuración distinta (al guardar se iguala). Con una sola carpeta de DCS, o conectando `Saved Games\DCS` como hasta ahora, nada cambia. Los perfiles, los mandos y los archivos de vistas (`View.lua` / `Server.lua`) siguen siendo los de `DCS`; los marcadores ya los compartes por el *junction*.
- **«Soltar ejes colgados» (`axis_release`) ya no aparece en Movimiento.** Con la lectura directa no hace nada en los ejes leídos del mando. Solo se enseña en Avanzado → El mod, bajo «Lectura de los mandos», cuando esta no es «Directa». El mod lo conserva y lo sigue aplicando a un eje que vaya por DCS (un mando que la DLL no encuentre), así que no pierdes esa red.

**Qué instalar:** el mod (`Actualizar.cmd`) y el configurador nuevo (va en el zip). La DLL y los plugins no cambian.

**Qué probar:** (1) Órbita libre cerca de un avión que vira, y *Take: onboard*: la cámara no debe moverse de sitio y en unos 3 s queda girando con el avión; otro *Take: onboard* la lleva a la cámara elegida. (2) En el configurador, «Conectar carpeta» → `Saved Games`: deben salir las dos instancias con 47613 y 47614; cambia algo, guarda y comprueba que los dos `Camera6DOF.lua` son iguales salvo `udp_port`. **Antes de guardar la primera vez, mira si dice que la de `DCS.instancia1` es distinta:** si tenía algo propio a propósito, se perdería.

## v0.40.1

**De onboard a órbita libre sin tirón.** Lo que notabas como un salto de la cámara al cambiar era esto: en onboard la cámara va rígida con el avión (gira con él) y en la órbita libre solo se lleva su desplazamiento. En el fotograma del cambio la cámara dejaba de girar alrededor del avión de golpe: a 15 m de un avión que vira, 4,5 m/s que se paraban en seco; con un tonel, mucho más.

- **La cámara se suelta del avión poco a poco.** Durante `chase.speed_blend` segundos (3) sigue acompañando los giros del avión, cada vez menos, hasta quedarse libre; sin saltos de posición ni de velocidad, ni al empezar ni al acabar. La distancia al avión no cambia. Con el nivelado puesto, la orientación solo acompaña el rumbo (como hacía onboard). Con `chase.speed_blend = 0`, de golpe como antes.
- **Con un eje empujado la cámara ya no se para un instante al cambiar:** los ejes suavizados de onboard pasan a la órbita libre tal como iban (antes empezaban de cero).
- La transición de la velocidad de los ejes de la v0.40.0 sigue igual; las tres cosas duran lo mismo.

**Qué instalar:** el mod (`Actualizar.cmd`). La DLL, el configurador (salvo el número de versión) y los plugins no cambian.

**Qué probar:** onboard en un avión que esté virando o haciendo un tonel, y *Take: free orbit* sobre ese mismo avión, sin tocar los ejes y con uno empujado: la imagen no debe dar ningún tirón; la cámara deja de girar con el avión suavemente en unos 3 s. Probado aquí con un avión simulado que vira; con alabeos y cabeceos rápidos de verdad, solo en tu DCS.

## v0.40.0

**Los botones también se leen del mando, lo comprobado se recuerda entre sesiones, transición de velocidad entre onboard y órbita libre, el configurador dice cómo fue la última sesión, y menos ruido en los logs.**

- **Botones por la lectura directa.** Como los ejes: cada botón (y cada dirección de la seta) se da por comprobado cuando, al pulsarlo dos veces, la DLL lo ve pulsado a la vez que DCS (`entrada directa: JOY_BTN5 de …: boton comprobado`). Desde entonces la pulsación llega por DCS o por el mando, lo que llegue antes, y **cuándo se suelta lo dice el mando**: un botón mantenido (el modificador, la velocidad aumentada, subir / bajar) ya no se puede quedar puesto porque DCS no avise de que se soltó (si pasa, el log anota `DCS no aviso de que se solto … (boton colgado…)`). Con otra ventana delante, los botones mantenidos se sueltan. `c6input.dll` no cambia.
- **Lo comprobado se recuerda.** Ejes y botones comprobados se guardan en `Config\Camera6DOF_Mandos.lua` (por mando); en las sesiones siguientes van por la lectura directa desde el primer momento, sin el primer movimiento por DCS (`…; ya comprobados: JOY_X JOY_Y …`). Si un eje guardado deja de coincidir con DCS (otro mando, otro reparto de ejes), vuelve a DCS y se olvida. Cada instancia tiene su archivo. Borrarlo = volver a comprobar todo.
- **Si la lectura directa da un error en marcha**, se apaga sola para esa sesión, suelta los ejes y botones que llevaba y todo vuelve a DCS (antes un eje podía quedarse con su último valor).
- **Onboard ↔ órbita libre: la velocidad ya no salta.** Onboard se mueve a `chase.onboard_speed` (5 m/s) y la órbita libre a la de la cámara libre (`speed.move`, 100 m/s en tu configuración): al cambiar de una a otra con el eje empujado, la velocidad daba un salto de 20 veces. Ahora pasa de una a otra en **3 s**, sin tirón al empezar ni al acabar. Opción nueva `chase.speed_blend` (configurador → Vista de avión → más ajustes; 0 = como antes).
- **«La cámara se mueve sola»: fuera la falsa alarma.** El aviso del log saltaba con giros breves que no eran una asignación de DCS (el arranque de F11, mirar casi en vertical). Ahora solo se anota si dura: más de 0,8 °/s durante dos tramos seguidos de 3 s, pasados 3 s desde la entrada en F11 y sin mirar casi en vertical.
- **Log más corto.** Cada entrada en F11 escribía la capa entera (una línea por eje y botón de cada mando). Ahora es una línea (`capa construida (…): 3 mando(s), lo mismo que antes -> OK`) y el detalle solo sale la primera vez y cuando cambia lo asignado.
- **Configurador: última sesión de DCS con el mod.** Con `Saved Games\DCS` conectada, *Primeros pasos* enseña, sacado de `Logs\Camera6DOF_Hook.log`: la versión que cargó DCS (y si no es la instalada), si la lectura directa está en marcha y con qué mandos, cuántos ejes y botones se leen del mando, cuántas veces dejó DCS algo colgado y el último aviso o error del log.

Sobre la velocidad de onboard, que preguntabas: es más lenta a propósito. Es una opción aparte (`chase.onboard_speed` y `chase.onboard_turn`) porque a centímetros del avión los 100 m/s de la cámara libre son inmanejables. No se ha tocado.

**Qué instalar:** el mod (`Actualizar.cmd`, con DCS cerrado) y el configurador nuevo (va en el zip). La DLL y los plugins de Touch Portal y Stream Deck no cambian.

**Qué probar:** (1) Pulsa un par de veces cada botón del mando que uses en F11 y mira en `Camera6DOF_Hook.log` las líneas `boton comprobado`; el modificador, la velocidad aumentada y la seta deben ir como siempre, también al cambiar de instancia con uno pulsado. (2) Cierra DCS, vuelve a abrirlo: el log debe decir `ya comprobados: …` y los ejes ir por la lectura directa sin moverlos antes. (3) De onboard a órbita libre y vuelta con un eje empujado: la velocidad debe cambiar poco a poco en unos 3 s. (4) Abre el configurador, conecta `Saved Games\DCS` y mira «Última sesión de DCS con el mod» en *Primeros pasos*. Los botones por la DLL y el archivo de lo comprobado están probados aquí con un mando simulado, no con DirectInput de verdad: si algún botón hace algo raro, `input_source = "compare"` lo deja todo por DCS, y manda el log.

## v0.39.1

**Entrar en una vista de avión apaga el seguimiento, los logs del mod ya no acaban en `.alt1.log` y los ejes pasan antes a la lectura directa.** Lo segundo y lo tercero salen de tus logs de las dos instancias con la v0.39.0.

- **Al entrar en onboard, órbita u órbita libre se apaga el seguimiento** (petición tuya: tan cerca del avión, seguirlo daba movimientos raros). Pasa cada vez que entras en una vista: al encenderla, al cambiar de modo o al pasar a otro avión con *Tomar*; un seguimiento tomado se apaga con su fijo. Después puedes encenderlo con el botón de seguimiento o con *Tomar seguimiento* y se queda encendido hasta la próxima entrada. Encender o apagar el modo grupo no lo toca. Sin seguimiento, el enfoque dentro de la vista lo lleva el autofoco de LensDOF (como ya pasaba al entrar sin seguimiento). En el log: `vista de avion: seguimiento de objetivo -> desactivado (al entrar en onboard)`.
- **Logs «bloqueados por otro proceso»: era el propio mod.** Para saber si un log había crecido demasiado, el mod lo abría un momento en lectura, al primer uso y al empezar cada misión. En DCS eso deja el archivo bloqueado para las escrituras siguientes: en `dcs.log` el primer `CreateFile(APPEND): … being used by another process` cae justo en la primera línea tras esa comprobación, y solo cuando el archivo ya existía (por eso la instancia 2, con logs antiguos, no escribía nunca en `Camera6DOF_Hook.log` ni en `Camera6DOF_Engine.log`, y la 1 dejaba de hacerlo al empezar la misión). Ahora el tamaño se pide sin abrir el archivo. Todo vuelve a `Camera6DOF_Hook.log` y `Camera6DOF_Engine.log`, y desaparecen esos errores de `dcs.log`.
- **Lectura directa: un eje se da por comprobado con 12 lecturas iguales a las de DCS en vez de 25** (con el mismo recorrido mínimo y la misma tolerancia). Con 25, el zoom en el gatillo tardaba minutos en pasar (en la instancia 2, dos minutos, con un `eje parado` por el camino) y el stick izquierdo de la instancia 1 no llegó a pasar.
- **El diagnóstico del arranque** (145 líneas `diagnostico entrada:` en cada inicio de DCS) ya solo se escribe si `c6input.dll` no se puede cargar, que es cuando sirve.

Y la buena noticia de esos logs: **el primer eje colgado de verdad con la lectura directa, y la cámara ni se enteró.** Instancia 1, 10:42:37, al volver de la otra instancia con el stick derecho empujado: `DCS se quedo en -0.424 en JOY_RX … y el mando esta en +0.000 (eje colgado…; la camara usa la lectura directa: no le afecta)`.

**Qué instalar:** el mod (`Actualizar.cmd`, con DCS cerrado). La DLL, el configurador y los plugins no cambian. Puedes borrar los `Camera6DOF_*.alt1.log` de las dos carpetas `Logs`.

**Qué probar:** con el seguimiento encendido, entra en onboard, órbita y órbita libre (también con *Tomar* sobre otro avión): debe apagarse cada vez, y encenderse si pulsas su botón dentro de la vista. Y lo mismo que con la v0.39.0, con las dos instancias: en `Logs` no debe aparecer ningún `.alt1.log` nuevo, y `dcs.log` no debe traer errores de `Camera6DOF_Hook.log`.

## v0.39.0

**La cámara lee los ejes directamente de los mandos: se acabaron los ejes colgados y las sueltas indebidas.**

Tus logs de la v0.38.0 dan la lectura directa por buena: la DLL se cargó sin problemas, vio los tres mandos en un segundo y, en unas 7.000 lecturas del 8BitDo, la diferencia media con lo que dice DCS fue de 0,001 en los cinco ejes. Con eso, esta versión da el paso.

- **`input_source = "auto"` (nuevo, de fábrica):** cada eje pasa a leerse directamente del mando (con `c6input.dll`) **en cuanto, al moverlo, se comprueba que la DLL da lo mismo que DCS** (25 lecturas iguales con el eje en movimiento: una fracción de segundo). Hasta ese momento va por DCS, como siempre. Así un mando en el que algún eje no coincida no puede mover mal la cámara: ese eje se queda en DCS y el log lo dice.
- **Un eje leído así no se puede quedar colgado:** su valor es la posición real del stick en cada fotograma, no el último cambio que DCS quiso mandar. Si sueltas el stick, vale 0 aunque DCS no mande la vuelta al centro.
- **Tampoco se suelta mientras lo sujetas:** `axis_release` y los avisos `eje parado` / `eje soltado` no actúan sobre un eje leído del mando.
- **Con otra ventana delante el eje vale 0** (como hasta ahora, pero sin depender del vigilante de instancias) y al volver sigue donde esté el stick.
- **Si algo falla, vuelve DCS:** si el mando deja de leerse, el eje se pone a 0 una vez y se sigue por DCS; si la DLL no carga, todo va por DCS.
- **Los botones siguen por DCS** (no han dado problemas). El zoom con eje absoluto y el modo cabina usan los mismos ejes, así que también se benefician.
- **En el log** (`entrada directa: …`): `JOY_X de … : comprobado (… ) : desde ahora la camara lo lee directamente del mando`; `DCS se quedo en +0.600 … (eje colgado…; la camara usa la lectura directa: no le afecta)` cada vez que DCS falle; y el resumen de cada eje dice si va en `lectura directa` o `por DCS`.
- `input_source = "compare"` (lo de la v0.38.0: solo comparar) y `"dcs"` (sin DLL) siguen ahí. **Si tu `Camera6DOF.lua` tiene `input_source = 'compare'` escrito** (lo tendrá si guardaste con el configurador de la v0.38.0), cámbialo a `'auto'` o elige «Directa» en el configurador → Avanzado → El mod → Lectura de los mandos; si no tiene esa línea, ya es `auto`.

La DLL es la misma de la v0.38.0 (no cambia). Lo nuevo está probado aquí con una DLL simulada (eje colgado, eje sujeto, otra ventana delante, mando que deja de leerse, eje que no coincide); con mandos de verdad solo se ha visto la comparación del 8BitDo. Los pedales y el VKB se comprobarán solos al moverlos: mira que salgan sus líneas `comprobado`.

**Qué instalar:** el mod (`Actualizar.cmd`). El configurador es nuevo (por la opción). Los plugins de Touch Portal y Stream Deck no cambian.

**Qué probar:**

- Mueve todos los ejes de cada mando al entrar y mira en `Camera6DOF_Hook.log` que cada uno diga `comprobado … desde ahora la camara lo lee directamente del mando` (los pedales también, si los tienes asignados).
- Lo de siempre que fallaba: stick a fondo y soltarlo de golpe, stick sujeto quieto mucho rato, cambiar de instancia con un eje empujado. La cámara debe pararse al soltar y no pararse mientras sujetas.
- Con las dos instancias: la que no está delante no debe moverse.
- Mándame el log (y que lo pruebe el usuario del mando de Xbox 360): las líneas `DCS se quedo en…` dirán cuántas veces habría fallado antes.

## v0.38.0

**Lectura directa de los mandos, primer paso: el mod trae una DLL (`c6input.dll`) que lee los mandos con DirectInput y, de momento, solo compara. La cámara se mueve exactamente igual que en la v0.37.2.**

El diagnóstico de la v0.37.2 (tu log) lo deja claro: DCS no ofrece a los scripts ninguna función que diga dónde está un eje (`Input` tiene 83 funciones y ninguna lo da), y su Lua no trae `ffi`. Para leer la posición real de los mandos, que es lo que arregla de raíz los ejes colgados, hace falta una DLL propia. Esta versión la estrena en **modo comparación**, sin riesgo: el mod sigue usando lo que entrega DCS y, además, lee cada mando con la DLL y anota las diferencias.

- **`Scripts\Camera6DOF\c6input.dll`** (fuente en `dev/native/c6input.c`): lee los mandos con DirectInput (lo mismo que usa DCS), en segundo plano y sin exclusividad. No engancha nada de DCS, no crea hilos, no instala nada y no se conecta a nada. La carga el hook con `require`, como la de DCS-Depth-of-Field.
- **Qué anota** en `Camera6DOF_Hook.log`, en líneas `entrada directa: …`: los mandos que ve la DLL y con cuál de DCS casa cada uno; por cada eje asignado, cuánto se parecen las dos lecturas mientras DCS manda valores (comprueba nombres, sentido y escala); cada vez que **DCS se queda con un valor que no es el del mando** (`DCS se quedo en +0.600 … el mando esta en +0.000 (eje colgado…)`: el fallo, visto por primera vez desde fuera); cada vez que **el mod suelta un eje que sigues sujetando** (`suelta indebida`); cuándo la ventana de DCS deja de estar delante; y un resumen por eje cada minuto y al terminar la misión.
- **Opción nueva `input_source`** (configurador → Avanzado → El mod → «Lectura de los mandos»): `compare` (de fábrica) o `dcs` (no carga la DLL). Una configuración sin esa opción usa `compare`.
- Si la DLL no se puede cargar (un antivirus, una carpeta con caracteres raros), el log lo dice una vez y el mod funciona como antes.
- **`Actualizar`**: con DCS abierto la DLL no se puede sustituir; ahora avisa y sigue con lo demás en vez de pararse. Esta primera vez no pasa (la DLL es nueva), pero para las siguientes versiones: actualiza con DCS cerrado.

**Aviso honrado:** aquí no hay Windows ni mandos. La DLL está compilada y su lógica probada (la misma fuente compilada para Linux con un mando simulado: tabla `C6Input`, escala de los ejes, botones, setas), y el módulo que compara, con una DLL de mentira. Pero las llamadas a DirectInput **no se han ejecutado nunca** hasta que lo pruebes tú. Por eso esta versión no deja que la DLL mueva nada. Si DCS se cerrase o diese tirones al entrar en misión (no debería), pon `input_source = "dcs"` y mándame los logs.

**Qué instalar:** el mod (`Actualizar.cmd`, con DCS cerrado). El plugin de Touch Portal y el de Stream Deck no cambian. El configurador es nuevo (por la opción).

**Qué probar y qué mandar:**

- Entra en una misión y usa la cámara como siempre, unos minutos, con **los tres mandos** (8BitDo, pedales, VKB si tiene ejes asignados): sticks sujetos, a fondo, soltados de golpe, y cambia de instancia alguna vez.
- Mándame `Camera6DOF_Hook.log` (y el `.alt1.log` si existe) de las dos instancias. Lo que busco: que `la DLL ve N mando(s)` los liste todos, que cada mando de DCS diga `= mando N de la DLL`, que los resúmenes den una diferencia media cercana a 0, y las líneas `DCS se quedo en…` cuando un eje se quede colgado.
- Si puedes, que la instale también el usuario del mando de Xbox 360 y mande su log: es quien tiene el fallo a menudo.
- Con esos logs, el siguiente paso es que la cámara se mueva con la lectura directa (y desaparecen los ejes colgados y las sueltas).

## v0.37.2

**Ejes: corregidas las sueltas indebidas (la cámara se paraba al sujetar el stick) y diagnóstico para leer los mandos directamente.**

Hay un reporte de problemas con los ejes en la última versión pese a la suelta de ejes. No es una regresión (desde la v0.33.8 la entrada solo cambió para el zoom con eje absoluto): es la propia suelta de ejes, que adivina por el silencio del eje si el stick está suelto o sujeto. En el log del usuario afectado (mando XBOX 360, v0.37.1) hay 63 sueltas en unos 20 minutos, y casi todas son indebidas:

- **58 eran el plazo de 1 s cortando un stick sujeto.** Ese mando, cuando se sujeta el stick quieto, manda un cambio minúsculo (0,003) cada medio segundo o cada dos; al pasar 1 s sin valores el mod soltaba el eje y la cámara se paraba, hasta el siguiente cambio. Ahora **un eje quieto no se suelta**: el plazo `axis_release` solo vale si el eje venía bajando hacia el centro (0,05 como poco en el último medio segundo) y se quedó a medias.
- **5 eran un fallo de la regla del centro.** Si el stick cruzaba el centro deprisa y llegaba al tope (+0,000 y +1,000 a 31 ms), el mod lo tomaba por un valor fuera de orden y soltaba el eje sujeto a fondo. Ahora, si los dos valores traen la hora de DCS, manda la hora.
- Lo que sigue igual: el centro llegado en la misma tanda (0,06 s) y la bajada rápida (0,25 s), que son los casos vistos en los logs del 8BitDo.
- **Lo que queda sin cubrir:** un stick que se suelta y del que DCS no manda la vuelta, si estaba a fondo o no venía bajando, se queda puesto hasta que se mueve. Con reglas no se puede distinguir de un stick sujeto. La solución de fondo es leer la posición real de los mandos en vez de la lista de cambios que entrega DCS.

Y el diagnóstico para esa solución:

- Al arrancar DCS, `Camera6DOF_Hook.log` anota una vez (líneas `diagnostico entrada:`) todo lo que ofrece DCS para leer los mandos y cómo carga las DLL de los hooks. Con eso se decide si la lectura directa se puede hacer solo con Lua o hace falta una DLL propia. No llama a nada nuevo de DCS.
- El diseño de la lectura directa está en `dev/DISENO_ENTRADA_DIRECTA.md` del repositorio.

**Qué instalar:** el mod (`Actualizar.cmd`). Los plugins, la página y el configurador no cambian (salvo el número de versión).

**Qué mandar:** arranca DCS con esta versión (basta llegar al menú) y manda `Logs\Camera6DOF_Hook.log`: son las líneas `diagnostico entrada:`.

**Qué probar** (sobre todo quien lo reportó): paneos largos sujetando el stick quieto a medio recorrido y a fondo, y cambios rápidos de un lado a otro: la cámara no debe pararse sola. Si un eje se queda puesto al soltar, que mande el log con la hora aproximada.

## v0.37.1

**Seguimiento automático con el seguimiento fijo puesto: se fija lo que está en pantalla.**

- Si enciendes el **seguimiento automático** con el **seguimiento fijo (STICKY FOLLOW) ya puesto**, se fija el avión o grupo que está en pantalla en ese momento: el de la vista de avión (órbita, onboard, órbita libre) o, en cámara libre, el más cercano al centro de la imagen. Antes se quedaba con el que había quedado fijado la vez anterior, y para seguir al de pantalla había que apagar y encender el fijo antes que el seguimiento. Ahora el fijo puede dejarse siempre puesto: apuntar a un avión y pulsar SEGUIMIENTO AUTOMÁTICO es seguirlo a él.
- Si no hay ningún avión delante de la cámara, se suelta el anterior y se fija el primero que elija el seguimiento (el más cercano).
- Con el seguimiento fijo apagado, el seguimiento automático elige como siempre.
- **Tomar seguimiento** (el botón SEGUIMIENTO) no cambia: seguimiento + fijo sobre el avión elegido, o su formación con el modo grupo.
- **Apagar el seguimiento** con el botón del seguimiento automático o con el botón del mando apaga también el seguimiento tomado y su fijo. Esto ya era así; ahora lo comprueba una prueba (con el botón en modo alternar).

**Qué instalar:** el mod (`Actualizar.cmd`). Los plugins, la página y el configurador no cambian (salvo el número de versión).

**Qué probar:** (1) STICKY FOLLOW puesto, seguimiento apagado, apunta a un avión que no sea el más cercano y pulsa SEGUIMIENTO AUTOMÁTICO: debe seguir a ese; apaga, apunta a otro y pulsa otra vez: debe pasar al nuevo. (2) Lo mismo desde la órbita de un avión. (3) Con SEGUIMIENTO (tomar) encendido, pulsa SEGUIMIENTO AUTOMÁTICO o el botón del mando: debe apagarse todo.

## v0.37.0

**Transición suave cuando el grupo seguido se separa.**

Reproducido en el arnés con tu configuración: dos aviones juntos, uno se separa a 100 m/s; 2,7 s después el seguimiento lo saca del grupo, el centro al que apunta la cámara salta 167 m de un fotograma al siguiente y el giro de la cámara pasa de 0,9 a 6,9 °/s en un solo fotograma (380 °/s² de aceleración): el golpe.

- Cuando el grupo seguido cambia —un avión se separa, se une o desaparece—, el punto que sigue la cámara ya no salta: va del centro anterior al nuevo en `track.regroup` segundos (**3** si no se dice otra cosa), con una curva que arranca y termina sin tirón. En la misma prueba, la aceleración del giro baja de 380 a 26 °/s² y la cámara acaba igual sobre el avión que queda.
- Vale para el seguimiento automático y para el tomado con el modo grupo, en cámara libre y en órbita libre.
- Opción nueva `track.regroup` (0 a 15 s; 0 = de golpe, como antes). En el configurador: *Funciones → Seguimiento → más opciones → Transición al cambiar el grupo*.
- No cambia cuándo se decide que un avión ha salido del grupo (a 1,3 × `radius` y tras 1 s), ni el cambio a otro objetivo distinto, que ya va con la suavidad del seguimiento. El zoom automático no se ha tocado.

**Qué instalar:** el mod (`Actualizar.cmd`) y el configurador que viene con él. Los plugins no cambian. Tu `Camera6DOF.lua` no hace falta tocarlo: sin la opción, vale 3 s.

**Qué probar:** seguir a una formación que rompe: la cámara debe irse al avión (o grupo) que queda con un giro continuo, sin golpe. Si 3 s te parece lento o rápido, cámbialo en el configurador. Mira también si en ese momento notas algo raro en el zoom automático o el encuadre de grupo.

## v0.36.1

**El configurador reconoce bien la carpeta que se conecta y lo que hay instalado en ella.**

Dos fallos de verdad, reproducidos con carpetas simuladas:

- **Aceptaba cualquier carpeta sin mirar.** Si se elegía `Saved Games\DCS` en vez de su `Config` (o cualquier otra), decía «conectada», no encontraba ni `Camera6DOF.lua` ni los mandos, creaba ahí la carpeta de perfiles y al guardar escribía la configuración donde el mod no la lee. Ahora vale `Saved Games\DCS` (usa la `Config` de dentro; es lo que se pide desde ahora), su `Config`, o `Saved Games` si solo hay una carpeta de DCS; cualquier otra —la de instalación de DCS, una carpeta sin nada de DCS, `Saved Games` con varias instancias— se rechaza diciendo por qué y sin crear nada en ella.
- **Al cambiar a la `Config` de la otra instancia seguía con la configuración anterior** y, peor, al guardar la escribía en la carpeta de la primera. Ahora se carga la configuración de la carpeta nueva y lo que se guarda va a ella. Si había cambios sin guardar no se pisan: se avisa y se guardarán en la carpeta nueva. Si en la nueva no hay `Camera6DOF.lua`, se dice y se crea al guardar.

Además:

- *Primeros pasos* dice lo que ha reconocido: `Camera6DOF.lua` (cargado o no), los mandos anotados por el mod con su fecha y, si se conectó `Saved Games\DCS`, **la versión del mod instalado**: aviso si no es la de este configurador, si el mod no está en `Scripts` o si falta el hook. El botón de la cabecera dice qué carpeta está conectada (`DCS.instancia1\Config conectada`).
- Límites de la cabeza en cabina: los aviones de la instalación se buscan también en `CoreMods\aircraft` (antes solo en `Mods\aircraft`, y faltaban, por ejemplo, los de Heatblur).

**Qué instalar:** solo cambia `Camera6DOF-Configurador.html` (el mod es el mismo salvo el número de versión; los plugins de Touch Portal y Stream Deck no cambian). La carpeta `Config` que tenías conectada sigue valiendo; para que compruebe el mod instalado, conecta `Saved Games\DCS` con «Cambiar de carpeta».

**Qué probar:** conectar `Saved Games\DCS` y luego `Saved Games\DCS.instancia1`: en cada una debe salir su configuración y la versión del mod; guardar en una y comprobar que la otra no cambia. Si lo que veías mal era otra cosa, dime en qué apartado y qué archivo.

## v0.36.0

**Plugin de Stream Deck.**

- Nuevo `StreamDeck\com.deliverator.camera6dof.streamDeckPlugin`: maneja el mod desde un Stream Deck de Elgato con las mismas órdenes que el plugin de Touch Portal (las 78: funciones de cámara, velocidades, elegir / tomar / ir, marcadores, recorridos, profundidad de campo y sus ajustes, cambio de instancia) y las dos instancias de DCS.
- **Cada tecla se dibuja sola:** rótulo de la función, su dato (el avión que elegiría la flecha, el grupo seguido, el número f, el recorrido…) y su posición en la lista; fondo verde = encendido, ámbar = modo cabina fuera, azul = apagado, gris = sin datos de esa instancia. En el panel de la tecla (*Key display*) se cambia el rótulo, el dato que enseña (cualquiera de los 93 estados del mod, los mismos que en Touch Portal) y el estado que la enciende. La acción *Status display* hace una tecla que solo enseña un dato.
- *Camera function* tiene además *On while held* (activa mientras se pulsa) y *Base speed* se repite al mantener.
- Los ajustes del plugin (puertos, carpetas de las instancias, seguir la ventana activa, arrancar el vigilante) están en el panel de cualquier tecla, en *Plugin settings*, con la versión del plugin y el estado de cada instancia.
- Funciona a la vez que Touch Portal: el mod manda ahora su estado a dos puertos, el 47700 (Touch Portal, como siempre) y el 47701 (Stream Deck; opción nueva `remote.notify_port2`).
- Requisitos: Windows y la aplicación Stream Deck 6.4 o posterior (el plugin usa el Node.js que trae; no hay que instalar nada).
- Lo que no lleva: eventos (la tecla ya enseña el estado), los botones del mando para Touch Portal y un perfil hecho; las teclas se colocan a mano.

**Sin probar con un Stream Deck de verdad.** Está probado con un Stream Deck simulado (el protocolo, las 96 opciones de las acciones, el dibujo de las teclas, las dos instancias, el panel de ajustes) y validado con la herramienta oficial de Elgato, pero no en un aparato: es una primera versión para probar.

**Qué instalar:** el mod (`Actualizar.cmd`; hace falta por el puerto nuevo) y, para Stream Deck, doble clic en `StreamDeck\com.deliverator.camera6dof.streamDeckPlugin`. El plugin y la página de Touch Portal no cambian.

**Qué probar:** (1) que el plugin se instala y sus nueve acciones salen en la categoría Camera6DOF; (2) con DCS en una misión, una tecla *Camera function → Tracking*: debe encender y apagar el seguimiento y ponerse verde con el nombre del grupo; (3) *Aircraft view → Choose: next aircraft* y *Take: tracking*; (4) cómo se leen los textos en las teclas (tamaño, cortes de línea); (5) con dos instancias, la acción *Instances*. Si las teclas se quedan en gris o algo no sale, manda `%TEMP%\Camera6DOF_StreamDeck.log`.

## v0.35.1

**El seguimiento ya no se va tras las bengalas.**

En tu registro se ve: el seguimiento automático toma objetivos sin nombre con «18, 25, 22… avión(es) en el grupo» que cambian varias veces por segundo (20:56:37 a 20:56:47): son las bengalas de un avión. DCS las da en su lista de objetos con el mismo tipo general que las aeronaves, y el mod solo miraba ese tipo. Pasaba lo mismo con el piloto eyectado (`PILOT_F18`, 21:10:32).

- El mod cuenta como aeronave solo lo que es avión o helicóptero y tiene nombre. Las bengalas y los pilotos eyectados quedan fuera del seguimiento, de los grupos, del salto de grupo, de la lista de aviones de Touch Portal, de la vista de avión y del enfoque.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian respecto a la v0.35.0.

**Qué probar:** seguimiento automático sobre un avión que suelta bengalas: la cámara debe quedarse con el avión.

## v0.35.0

**Enfocar un punto elegido y seguirlo** (con DCS-Depth-of-Field v0.11.0 o posterior).

- Se apunta con el centro de la imagen a lo que se quiere enfocar (el casco del piloto, la cola de otro avión, un edificio) y se pulsa **Ctrl+Mayús+F6** (tecla de DCS-Depth-of-Field) o el botón nuevo de Touch Portal, *Focus: take the point at the centre of the image* (`dof_point_take`). DCS-Depth-of-Field lee a qué distancia está lo que hay en el centro y Camera6DOF lo convierte en un punto.
- Si el punto está en un avión (a menos de 40 m de su centro) se guarda en los ejes de ese avión y **va con él**, maniobre lo que maniobre y se mueva la cámara lo que se mueva. Si no, queda **fijo en el mundo**. El enfoque va hasta él con la transición y luego lo sigue siempre.
- Se suelta con **Ctrl+Mayús+F5**, con *Focus: automatic* o tomando el foco de un avión. El estado *avión tomado* de Touch Portal dice «Punto en <avión>» o «Punto fijo».
- Vale también muy cerca de la cámara (el mínimo de 2 m del foco de los aviones no se le aplica).
- Límites: es un punto rígido, no sigue la imagen (si el piloto mueve la cabeza, el punto no va con ella); solo los aviones cuentan como sujetos que se mueven; y la distancia llega dos o tres fotogramas después de pulsar, así que con un avión que cruza rápido por delante de una cámara quieta el punto puede quedar un par de metros desplazado (con la cámara volando junto al avión, no).
- No hay botón de mando para esto: la profundidad de campo se maneja con el teclado y con Touch Portal.

**Reinstalar:** el mod (cambian `dof.lua`, `hook_dof.lua` e `i18n.lua`), DCS-Depth-of-Field v0.11.0 y, para tener el botón, **reimportar el plugin de Touch Portal (v37)**. La página no cambia: el botón se añade a mano si se quiere.

**Probar:** en la vista onboard, apuntar al casco del piloto y pulsar Ctrl+Mayús+F6: el enfoque va al casco y se queda en él al mover la cámara. Lo mismo con la cola de otro avión de la formación (debe seguirla cuando el avión se mueve) y con un punto del suelo. Ctrl+Mayús+F5 para soltar. Al cielo: aviso de que no hay nada en el centro.

## v0.34.1

**Encuadre de grupo: al cambiar de objetivo el zoom ya no se abre de golpe.**

Con el encuadre de grupo encendido, al pasar el seguimiento a otro avión (tomar seguimiento, Libre, salto de grupo) el zoom se abría de golpe y a veces se quedaba en un valor raro. El encuadre calcula el zoom necesario para que el grupo quepa en la imagen con la dirección que lleva la cámara; justo después del cambio la cámara sigue mirando al objetivo anterior, el grupo nuevo queda muy lejos del centro y el cálculo pedía un zoom abiertísimo (en la prueba, de 10° a 98°). Si cambiabas otra vez de objetivo mientras estaba abierto, ese zoom abierto se tomaba como referencia.

- Mientras la cámara gira hacia el objetivo nuevo (hasta estar a 3° de él, o 3 × `track.smoothing` s), el encuadre se mide como si ya lo estuviera mirando. El zoom se queda como estaba y solo se abre si la formación nueva es más ancha.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** con el encuadre de grupo encendido, cambiar de objetivo varias veces seguidas: el zoom no debe saltar.

## v0.34.0

**Tomar seguimiento, y el botón de grupo pasa a ser un modo.**

- **Tomar seguimiento** (Touch Portal → *Aircraft view* → *Take: tracking*): enciende a la vez el seguimiento y el seguimiento fijo sobre el avión elegido, sin cambiar de vista ni mover la cámara de sitio. Si eliges otro avión y lo pulsas, pasa a él; si lo pulsas sin haber cambiado de avión, apaga el seguimiento. Funciona en la cámara libre (F11) y en la órbita libre; desde otra vista de DCS entra antes en F11.
- **Seguimiento automático:** el botón *Tracking* de siempre no cambia: sigue al grupo más cercano al centro y cambia solo. Si apagas el seguimiento con él mientras hay uno tomado, el seguimiento fijo se apaga también.
- **Modo grupo:** el botón de la órbita de grupo (*Group orbit*) es ahora un interruptor. Encendido, la órbita y la órbita libre van con el centro de la formación, y el seguimiento tomado sigue a la formación del avión elegido; apagado, al avión solo. Se puede cambiar con el seguimiento tomado en marcha. **Cambio:** ya no enciende la órbita por su cuenta ni te saca de onboard; para eso están los botones de tomar. Su estado (*Group orbit*) se ilumina también fuera de la órbita.
- **Plugin v36:** opción *Take: tracking*, estado *Taken tracking* y su evento.
- **Página `Camera6DOF-Airshow`:** es tu exportación del 17-11 con dos cambios: los botones *SEGUIMIENTO* de la fila 5 toman el seguimiento (y se iluminan con el seguimiento tomado), y los de la órbita de grupo se llaman *MODO GRUPO*.

**Qué instalar:** el mod (`Actualizar.cmd`), reimportar el plugin (`TouchPortal\Camera6DOF.tpp`, y reiniciar Touch Portal) y volver a importar la página.

**Qué probar:** elegir un avión y pulsar *SEGUIMIENTO*: la cámara gira hacia él sin cambiar de vista; elegir otro y pulsar: pasa a él; pulsar otra vez: se apaga. Con *MODO GRUPO* encendido, que sigue a la formación entera y que la órbita y la órbita libre van con el centro del grupo. Que *SEGUIMIENTO AUTOMÁTICO* sigue como antes.

## v0.33.15

**Touch Portal: la página del paquete no mostraba datos con una sola instancia de DCS.**

La página `Camera6DOF-Airshow` lee los datos de cada instancia (`camera6dof.i1.…` en su mitad izquierda y `camera6dof.i2.…` en la derecha), y el plugin solo creaba esos estados cuando había dos instancias de DCS. Con una sola, los botones mandaban sus órdenes pero la página no enseñaba nada de la misión (avión elegido, marcador, seguimiento…).

- **Plugin v35:** los estados de la instancia 1 se crean siempre, al arrancar el plugin. Los de la instancia 2 siguen creándose cuando hay segunda instancia (su carpeta en los ajustes, o en cuanto responde).

**Qué instalar:** reimportar el plugin (`TouchPortal\Camera6DOF.tpp`) y reiniciar Touch Portal. El mod solo cambia de número de versión; la página no cambia.

**Qué probar:** con una sola instancia de DCS, que la mitad izquierda de la página muestra los datos de la misión. Con dos, que todo sigue igual.

## v0.33.14

**Seguimiento en F11: tampoco tiembla el avión mientras mueves la cámara.**

En tu grabación con la v0.33.13, con la cámara quieta el avión ya no se mueve en la imagen (temblor de 0,0001 a 0,0002°, antes 0,008°). Quedaba un caso: siguiendo a un avión **mientras la cámara se desplaza deprisa** (a 500 m/s cerca de él) el avión seguía bailando, porque la parte del giro que compensa el movimiento de la propia cámara se calculaba con su velocidad suavizada y con el paso de la simulación, y la cámara se mueve con el reloj.

- La parte del giro debida a la cámara es ahora exactamente lo que ella se ha movido en ese fotograma. Reproduciendo tu grabación: en el tramo en que vas de lado a 500 m/s siguiendo al F/A-18C, el temblor baja de 0,016° a 0,0004° (percentil 90) y el avión se aparta del encuadre como mucho 1,1° en vez de 5°; en el tramo del F-16C de cerca, de 0,029° a 0,006°.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** seguimiento en F11 moviendo la cámara deprisa junto al avión, con el zoom cerrado.

## v0.33.13

**Tirones del seguimiento en F11: encontrados y arreglados.**

Con tu grabación del 16-11 (50 fps, zoom de 3 a 4°, avión a 3,4 km) se ve fotograma a fotograma: la posición que da DCS del avión es limpia, pero DCS no avanza la simulación lo mismo en cada fotograma. Con fotogramas de 20 ms da pasos de 19, 20 y 21 ms (uno de cada cinco no es de 20). El seguimiento giraba la cámara lo que tocaba para la duración del fotograma (20 ms) aunque el avión hubiera avanzado 19 o 21, y el suavizado tardaba en corregir la diferencia: el avión daba saltitos de 0,005 a 0,02° en la imagen, que con el zoom cerrado son de 3 a 10 píxeles, unas diez veces por segundo. En onboard y en órbita no pasa porque ahí la cámara va sujeta a la posición del avión.

- El giro propio del seguimiento dura ahora lo que ha avanzado la simulación en ese fotograma (lo que de verdad se ha movido el avión). Reproduciendo tu grabación con el código nuevo, el temblor del avión en la imagen baja de 0,008° a 0,0003° (percentil 90): unas 25 veces menos, por debajo de un píxel.
- Si DCS repite el tiempo de simulación en un fotograma, el seguimiento ya no olvida la velocidad de giro que llevaba.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** seguimiento en F11 con el zoom cerrado, como en la grabación: el avión debe quedarse quieto en la imagen. Si aún notas tirones, manda `Camera6DOF_Engine.log` (la línea `seguimiento: calidad en 30 s` dirá si son fotogramas largos de DCS o saltos de posición).

## v0.33.12

**Zoom con eje absoluto: para palancas de gases y deslizadores.**

Hasta ahora el eje del zoom marcaba siempre la *velocidad* del zoom, pensado para un eje con muelle. En una palanca de gases o un deslizador (que se quedan donde los dejas) eso no sirve: el zoom no para hasta volver exactamente al centro y, además, el mod daba el eje por colgado al segundo de estar quieto y lo soltaba.

- **Eje absoluto** (`axes.zoom.absolute = true`; configurador → Movimiento → Más opciones de «Zoom» → «Eje absoluto»): la posición del eje es el zoom. Un extremo es el zoom más abierto (`fov_max`) y el otro el más cerrado (`fov_min`); con «Invertir» se les da la vuelta. La velocidad del zoom, la zona muerta, la curva y la escala no se usan en este modo; la suavidad general sí.
- El eje solo manda mientras lo mueves. Quieto, los marcadores, los recorridos, el zoom automático y los cambios de vista ponen su zoom como siempre; al mover la palanca otra vez, el zoom va a donde está.
- A un eje absoluto no se le aplica la suelta de ejes colgados (`axis_release`) ni los avisos de eje parado del log.

Apagado (como viene), el zoom funciona igual que antes.

**Qué instalar:** el mod (`Actualizar.cmd`) y el configurador nuevo. El plugin y la página no cambian.

**Qué probar:** con el zoom en una palanca o deslizador y «Eje absoluto» activo: que el zoom sigue a la palanca de extremo a extremo y se queda donde la dejas; que al ir a un marcador con otro zoom se respeta, y que al tocar la palanca vuelve a su posición.

## v0.33.11

**Tirones con el seguimiento en F11: el log dice ahora de dónde vienen.**

He comparado el código: el seguimiento en F11 no ha cambiado desde la v0.30.0 (14 de noviembre) y tus ajustes del seguimiento son los mismos desde el día 4. Así que con los logs que hay no se puede saber qué ha cambiado, y esta versión lo mide:

- Con el seguimiento encendido, `Camera6DOF_Engine.log` anota cada 30 s una línea `seguimiento: calidad en 30 s: …` con la duración del fotograma más corto y del más largo, en cuántos fotogramas DCS repitió el tiempo de simulación o la posición del avión, y cuánto se aparta cada posición que da DCS de la que tocaba por su velocidad (en metros y en grados vistos desde la cámara).

No cambia nada del movimiento de la cámara.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** un par de minutos de seguimiento en F11 con tirones, y mandarme `Camera6DOF_Engine.log` de esa instancia. Si puedes, haz dos tandas: una con DCS-Depth-of-Field puesto y otra sin él (quitando un momento `Scripts\Hooks\LensDOF-hook.lua`).

## v0.33.10

**Seguimiento fijo: se queda con el avión que tienes en cámara.**

Al encender el seguimiento fijo, el mod tomaba como objetivo el avión elegido en la tablet (el último que habías elegido para Órbita u Onboard), no el que estabas viendo. Por eso cogía a menudo otro.

- Ahora el objetivo es **el que está en cámara**: el que ya sigues con el seguimiento o, si el seguimiento está apagado, el avión al que mira la cámara.
- Lo elegido en la tablet no cambia, y **Libre** (*Take: free camera*) sigue pasando el seguimiento fijo al avión elegido, como antes.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** con un avión en cámara y otro elegido en la tablet, pulsar el seguimiento fijo: debe quedarse con el de la cámara. Y lo mismo con el seguimiento apagado, mirando a un avión.

## v0.33.9

**Sin tirones con muchos aviones.**

La v0.33.8 dejaba con 400 aviones o más un tirón de varios milisegundos cada medio segundo. Ahora ese trabajo se reparte:

- **Los grupos de aviones para la tablet se calculan poco a poco**, unos pocos aviones en cada fotograma, y la tablet muestra el último cálculo terminado (como mucho, de medio segundo antes: ni se nota). El salto de grupo (avión siguiente / anterior en F11) sigue calculándolos al momento, con las posiciones de ese instante.
- **El seguimiento y el orden de los grupos en pantalla hacen las cuentas sin crear datos nuevos** a cada paso, que en Lua es lo que más cuesta.
- En las pruebas, con 400 aviones el 1 % de fotogramas más lentos baja de 7 a 1,5 ms, y con 1000 objetos, de 15 a 4 ms. La lista de objetos de DCS se pide las mismas veces que antes.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** en un servidor con muchos aviones, los datos de grupo y avión en la tablet, el salto de grupo y el seguimiento, que deben ir igual que antes.

## v0.33.8

**Menos consumo con muchos aviones.**

He medido el mod en el arnés de pruebas con misiones de 10 a 1000 objetos, con la cámara moviéndose y el seguimiento o la vista de avión encendidos. En un fotograma normal el mod gasta una décima de milisegundo y su memoria es de 2 a 4 MB, así que ahí no hay nada que ganar. Lo que sí había era **un tirón cada medio segundo con muchos aviones**: al calcular los grupos de aviones (para el salto de grupo y los datos de Touch Portal) comparaba cada avión con todos los demás. Con 400 aviones eran unos 25 ms de golpe (más de dos fotogramas a 90 fps).

- **Grupos de aviones con una rejilla:** cada avión solo se compara con los que tiene cerca. Mismo resultado, mucho más rápido: con 400 aviones el pico baja de 25 a 8 ms y la media por fotograma, de 0,78 a 0,28 ms; con 1000 objetos, de 174 a 16 ms.
- **La vista de avión ya no pide a DCS la lista entera de objetos por su cuenta:** usa la misma que el resto del mod en ese fotograma.
- **Los nombres de los aviones para Touch Portal** se preparan una vez y no cada medio segundo.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** en un servidor con muchos aviones, el salto de grupo (avión siguiente / anterior en F11), los datos de grupo y avión en la tablet y la vista de avión, que deben funcionar igual que antes.

## v0.33.7

**Ejes colgados: el mod los suelta antes y ya no suelta un stick sujeto contra el borde.**

Lo que dicen tus logs de la v0.33.6, y una corrección de lo que puse en ella: DCS no entrega los valores uno a uno, sino en tandas de unos 16 ms, y **todos los de una tanda llevan la misma hora**. El valor viejo que llega detrás del centro es de la misma tanda, así que la hora no sirve para ordenarlos (en tus logs no hubo ni un «fuera de orden descartado»). Lo que lo arregla es soltar el eje, y esta versión lo hace mejor:

- **Si en la última tanda llegó el centro y ya no llega nada más, el stick está quieto en el centro: el eje vuelve a 0 en 0,06 s** (antes, 0,26 s; con zoom cerrado se notaba la cámara derivar ese cuarto de segundo). Es el caso de todos los cuelgues de tus logs.
- **Un stick sujeto contra el borde ya no se suelta.** Contra el tope el mando no manda valores nuevos aunque lo sujetes, y el mod lo tomaba por colgado (la parada que notaste). Si el stick ha pasado por el borde hace menos de medio segundo y sigue por encima de 0,85, solo se suelta si llega el centro. Cuenta el stick entero, así que vale también a fondo en diagonal (cada eje a ~0,7).
- Lo demás sigue igual: a los 0,25 s si bajaba deprisa hacia el centro y a `axis_release` (1 s) en el resto de casos.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** mover y soltar los sticks y los gatillos, y hacer paneos largos con el stick a fondo y en diagonal. La cámara no debería quedarse derivando al soltar ni pararse mientras sujetas. Si se para, mándame `Camera6DOF_Hook.log`.

## v0.33.6

**Ejes colgados: el mod ordena lo que manda DCS.**

Tus logs de la v0.33.5 traen la pieza que faltaba: cada movimiento que entrega DCS lleva su hora (un campo `time`). Con ella el mod ya no se queda con el último valor que llega, sino con el más reciente: si detrás del centro llega un valor de antes, lo descarta. Así el eje vuelve al centro de verdad, sin esperar.

- Cada valor descartado se anota en `Camera6DOF_Hook.log` (`entrada: valor fuera de orden descartado: …`), y al principio, en qué unidades cuenta DCS ese tiempo.
- **Soltar ejes colgados (`axis_release`) se queda como red de seguridad**, pero corregido: en la v0.33.5 soltaba un eje sujeto cerca del tope si el valor bajaba un poco (de 1,000 a 0,972), porque los valores llegan en tandas de unos 10 por eje y fotograma y parecía una bajada rapidísima. Ahora mide el tiempo con la hora de cada valor y exige una bajada de verdad (0,1 como poco).

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** lo mismo que en esta prueba: mover y soltar los sticks y los gatillos, y sujetar alguno quieto (también cerca del tope). Mándame `Camera6DOF_Hook.log`: las líneas `fuera de orden descartado` confirmarán que era eso, y no debería haber casi ninguna `eje soltado`.

## v0.33.5

**Ejes colgados: encontrado lo que pasa, y el mod los suelta solo.**

Tus logs de la v0.33.4 lo enseñan. Cuando sueltas un stick, sus valores llegan al mod todos juntos en el mismo instante, y **el último que llega no es el más reciente**: por ejemplo, el paneo llega −0,133, −0,120, −0,027, −0,005, 0,000 (ya en el centro) y, detrás, −0,147, que es un valor de antes. El mod se queda con el último y el eje se queda puesto en −0,147. Pasa con los dos sticks y con los gatillos (en tu log, el zoom se quedó en −0,238 de la misma forma), con una sola instancia y sin tocar nada más: es el orden en que DCS entrega los movimientos. DCS no deja preguntarle el valor actual de un eje (solo avisa de los cambios), así que el mod se defiende:

- **Nueva opción `axis_release`** (1 s; configurador → Movimiento → Más opciones → «Soltar ejes colgados»): un eje desviado que no recibe ningún valor nuevo en ese tiempo vuelve a 0 hasta que lo muevas. Si justo antes había llegado el centro (el caso de tus logs) o los últimos valores iban deprisa hacia el centro, lo suelta a los 0,25 s. Un eje a fondo contra el tope no se suelta, porque ahí el valor no cambia aunque lo sujetes (salvo en esos dos casos). 0 = no soltar nunca. Tu configuración no tiene que cambiar: sin la opción, el mod usa 1 s.
- `Camera6DOF_Hook.log`: cada vez que suelta uno, anota `eje soltado: …`. Los últimos valores de cada eje llevan ahora en qué lectura y en qué posición de esa lectura llegaron, y se anotan una vez los campos que trae cada movimiento de DCS (por si trae su hora y se puede ordenar bien).

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** mover y soltar los sticks y los gatillos como en esta prueba. Si un eje se cuelga, la cámara debería pararse sola en un cuarto de segundo. Comprueba también que, sujetando un stick quieto a medio recorrido (un paneo lento y largo), la cámara no se para; si se para, dímelo. Mándame `Camera6DOF_Hook.log` igualmente: con las líneas nuevas veré si se puede ordenar lo que manda DCS en lugar de soltarlo.

## v0.33.4

**Ejes que se quedan puestos: lo que dicen tus logs y más datos para encontrar el corte.**

Tus logs de la v0.33.3 lo aclaran: el motor no ha anotado ninguna línea «la camara se mueve sola», así que DCS no mueve la cámara por su cuenta. La mueve el mod, porque los valores que le llegan del stick derecho se quedan parados lejos del centro: al final de la prueba el hook estaba mandando cabeceo +0,20 y paneo −0,08 (con tu curva, el stick al ~40 % y al ~20 %), sin cambiar durante varios segundos y sin ninguna pérdida del foco. El 1,4 % no tenía nada que ver. Lo que pasa es que DCS deja de mandarle al mod los últimos movimientos del eje, los de la vuelta al centro. Todavía no sé por qué. Esta versión anota lo necesario para saberlo:

- **`eje parado:`** en `Camera6DOF_Hook.log`, a los 2 s de que un eje fuera de la zona muerta deje de recibir valores nuevos: con los últimos valores que llegaron y cuándo (si iban hacia el centro y se cortaron, DCS no mandó la vuelta), cuántas acciones de entrada llegaron entre medias (de cualquier mando) y la pila de capas de DCS. Si lo estabas sujetando quieto a propósito, también sale: así veo si tu mando manda valores mientras lo sujetas.
- **`entrada: un eje de … va a otra capa de DCS`:** si DCS manda un eje de tu mando a otra de sus capas (una asignación de DCS que compite con el mod), se anota.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** usar la cámara hasta que se vuelva a quedar puesta y mandarme `Camera6DOF_Hook.log` (o `.alt1.log`). Dime más o menos a qué hora pasó y si en ese momento habías hecho algo especial (Touch Portal, cambiar de instancia, menús de DCS, un botón del mando…).

## v0.33.3

**«La cámara se mueve sola»: diagnóstico de quién la mueve, y corregido el aviso que te mandaba a subir la zona muerta.**

He revisado todo el camino de los ejes con tus logs y tu configuración. Con tu zona muerta del 5 %, el 1,4 % que deja el stick al soltarlo se queda en cero exacto: el mod manda paneo 0 (en tus logs no hay ni una orden de paneo con el stick suelto) y el motor frena la cámara del todo. Así que, cuando gira sola, no la está girando el mod con ese resto. Lo más probable es que la mueva el propio DCS: si en sus controles de la cámara libre hay una asignación de un eje (de otro mando, del ratón o de un dispositivo virtual como el emulador de 3Dconnexion que tienes instalado), DCS la aplica sin zona muerta, y en los ratos en que el mod no está poniendo la cámara, DCS la gira despacio.

- **Diagnóstico nuevo en `Camera6DOF_Engine.log`:** el motor compara la cámara al empezar cada fotograma con la que dejó el anterior. Si DCS la ha girado o desplazado por su cuenta, lo anota (`la camara se mueve sola: DCS la gira … grados/s a la derecha …`) y dice si el mod la movía o no en ese momento. Si aparece esa línea, la culpa es de una asignación de DCS.
- **El aviso `eje quieto` del hook solo sale si el valor está fuera de la zona muerta** (dentro no mueve nada). Antes, con un 1,4 % decía que subieras la zona muerta: era un consejo equivocado.
- LEEME / README: «La cámara se mueve sola» explica las dos causas.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin y la página no cambian.

**Qué probar:** usar la cámara como siempre. Si vuelve a girar sola, mándame `Logs\Camera6DOF_Engine.log` y `Camera6DOF_Hook.log` (de la instancia en la que pasó). Mientras tanto, mira en DCS (Opciones → Controles, en la categoría de las vistas) si hay algún eje asignado a la cámara libre, sobre todo del emulador de 3Dconnexion o del 8BitDo, y quítalo.

## v0.33.2

**Ejes que se quedaban «puestos» (la cámara seguía girando sola): corregido lo que lo empeoró en la v0.33.0.**

Desde la v0.33.0 el vigilante de cambio de ventana está siempre en marcha (lo arranca el plugin). Al pulsar el botón de instancia de la tablet, volvía a activar la ventana de DCS aunque ya estuviera delante (simulando la tecla Alt, uniendo su entrada con la de DCS y poniéndola un momento «siempre encima»), y si no se convencía de haberlo conseguido, la minimizaba y la restauraba. Cada una de esas maniobras hace que DCS pierda un instante el mando: si en ese momento soltabas el stick, DCS no le pasaba al mod la vuelta al centro y el eje se quedaba movido. Pasaba también con una sola instancia.

- **Una ventana que ya está delante no se toca.** El plugin ni siquiera manda la orden si esa instancia ya es la ventana activa. Quitado el intento de minimizar y restaurar.
- **El mod suelta los ejes cuando el vigilante activa una ventana**, y también cuando la ventana pierde el foco un momento y vuelve (antes, si volvía en menos de medio segundo, no se enteraba). Mira la ventana activa cada 0,1 s en lugar de cada 0,5 s. Soltar los ejes significa que quedan a cero hasta que los vuelvas a mover.
- **Reconoce mejor su propia ventana** (por su proceso, una vez reconocida), aunque el vigilante aún no sepa su puerto.
- **El plugin lanza el vigilante sin ninguna ventana** (ya no aparece minimizado en la barra de tareas) y no lanza otro si el que hay está ocupado.
- **Diagnóstico nuevo en el log:** si un eje lleva 10 s desviado sin cambiar, `Camera6DOF_Hook.log` lo anota (`eje quieto: …`) y dice si parece el stick, que no vuelve del todo al centro (valor pequeño: hace falta más zona muerta), o un cambio que DCS no mandó (valor grande). Si te vuelve a pasar, esa línea dice cuál de las dos es.

**Qué instalar:** el mod (`Actualizar.cmd`) y **reimportar el plugin** (v34). La página no cambia.

**Qué probar:** usar la cámara como en el entrenamiento, pulsando los botones de instancia de la tablet, con una y con dos instancias. Si algún eje se vuelve a quedar puesto, mándame `Logs\Camera6DOF_Hook.log`, `%TEMP%\Camera6DOF_SwitchHelper.log` y `%TEMP%\Camera6DOF_TouchPortal.log`.

## v0.33.1

**Touch Portal: evento propio para el vigilante de cambio de ventana, y botón en la página.**

- Evento nuevo del plugin (v33), *Window switcher changes* («When the window switcher becomes Running / Not running»), en el grupo *Instances*: sirve para cambiar el color o el texto de un botón, como con los demás datos.
- Página `Camera6DOF-Airshow.tpz2`: es la que me has mandado, con tu botón de arriba en la columna central ya conectado. Se llama *SWITCHER*, muestra *Running* o *Not running*, y está verde si el vigilante está en marcha y rojo si no.

**Qué instalar:** **reimportar el plugin** (v33) y después la página. El mod no cambia respecto a la v0.33.0 (salvo el número de versión).

**Qué probar:** con dos instancias, que el botón *SWITCHER* pasa a verde y *Running* a los pocos segundos de arrancar Touch Portal sin abrir `Camera6DOF-SwitchHelper.cmd`.

## v0.33.0

**Cambio de instancia: botones para ir a la 1 o a la 2, y el vigilante lo arranca el plugin de Touch Portal.**

**Nuevo**

- **Botones del mando para pasar a la instancia 1 o a la 2**, además del de «pasar a la otra»: configurador → Funciones → Dos instancias de DCS (`instance.to1`, `instance.to2`). Hay que asignarlos en la configuración de **cada** instancia. La instancia 1 es la de `udp_port` más bajo (en tu caso `DCS`, 47613), la misma que la *Instance 1* del plugin.
- **El plugin de Touch Portal arranca el vigilante de cambio de ventana.** Hasta ahora, si `Camera6DOF-SwitchHelper.cmd` no estaba abierto (o se había cerrado), los botones de instancia de la tablet cambiaban el destino pero no la ventana, sin avisar. Ahora, con dos instancias, el plugin lo lanza oculto si no está en marcha, lo relanza si se cierra y lo termina al cerrar Touch Portal. `Camera6DOF-SwitchHelper.cmd` sigue sirviendo (sin Touch Portal, o con DCS como administrador); nunca hay dos a la vez.
- **Estado nuevo en Touch Portal: *Window switcher*** (*Running* / *Not running*), en *Camera6DOF · Instances*, para ver en la tablet si el cambio de ventana está disponible. Ajuste nuevo del plugin: *Start the window switcher automatically* (*Yes*).

**Vigilante más rápido y más difícil de parar**

- Reconoce cada ventana de DCS sin preguntar a Windows qué proceso tiene cada puerto, que era una consulta lenta (de décimas de segundo a más de un segundo con el equipo cargado) en **cada** cambio desde la tablet y cada vez que cambiaba la ventana activa. Ahora cada instancia deja dicho quién es en un archivo y el vigilante lo lee.
- Si la ventana de destino (o la que está en primer plano) no responde, por ejemplo un DCS cargando una misión, ya no se queda esperándola: antes el vigilante podía quedarse parado ahí, sin atender más cambios ni publicar la ventana activa, hasta que DCS respondía.
- Tercer intento si Windows no deja activar la ventana (minimizar y restaurar).

**Qué instalar:** el mod (`Actualizar.cmd`) y **reimportar el plugin** (v32): *Settings → Plug-ins → Import plug-in* → `TouchPortal\Camera6DOF.tpp`. La página no cambia. Si tienes `Camera6DOF-SwitchHelper.cmd` en el inicio de Windows puedes dejarlo o quitarlo.

**Qué probar:** con dos instancias y **sin** abrir `Camera6DOF-SwitchHelper.cmd`: que el estado *Window switcher* pasa a *Running* a los pocos segundos de arrancar Touch Portal, que los botones de instancia de la tablet cambian de ventana, y los botones nuevos del mando. Esta parte (Windows, PowerShell 5.1, ventanas de verdad) no la puedo probar aquí.
## v0.32.0

**Touch Portal: la distancia focal del zoom actual en el botón de tomar la lente.**

- Estado nuevo del plugin, *Focal length for the current zoom* (`dof_focal`, p. ej. «685 mm»): la distancia focal que corresponde al campo de visión de la cámara en ese momento, con el sensor que tenga puesto DCS-Depth-of-Field (36 mm = formato completo). Es la que manda en el desenfoque. Va redondeada (de 5 en 5 mm desde 100 y de 10 en 10 desde 1000) para que el botón no cambie con cada temblor del zoom.
- La página `Camera6DOF-Airshow.tpz2` la muestra en el botón **LENTE** (tomar la lente) de las dos instancias, en una tercera línea bajo el perfil elegido.
- El estado del control remoto lleva `dof_mm=<mm>` (0 sin dato). Sin DCS-Depth-of-Field, o sin la profundidad de campo en marcha, queda vacío.

**Reinstalar:** el mod (cambia `hook_dof.lua`) y **reimportar el plugin de Touch Portal (v31)**. Para verlo en el botón: reimportar la página `Camera6DOF-Airshow.tpz2` o, si la página se ha cambiado a mano, añadir `${value:camera6dof.i1.dof_focal}` (o `i2`, o `cur` para el destino actual) al texto del botón en sus dos acciones de «cambiar el texto» (eventos *Depth of field texts changed* A y B).

**Probar:** con DCS-Depth-of-Field encendido, hacer zoom en F11 y ver que el botón LENTE cambia de milímetros (unos 50 mm a 40°, unos 685 mm a 3°).

## v0.31.2

**Nivelado: se suspende cerca de la vertical (en lugar del «cabezal de trípode» de la v0.31.0).**

- Quitado lo que hacía la v0.31.0 al cruzar la vertical con el nivelado (mantener el sentido del cabeceo y girar a los lados sobre la vertical del mundo): en DCS el movimiento era errático.
- Ahora, a partir de **88,5°** de cabeceo, hacia arriba o hacia abajo, el nivelado deja de actuar y la cámara se mueve como sin nivelar: cruza la vertical sin saltos. Vuelve a actuar cuando el cabeceo baja de **80°**, por el lado que sea, y endereza la cámara; si cruzó la vertical, con una media vuelta suave. En la cámara libre y la órbita libre, a la velocidad del nivelado (unos 2 s la media vuelta); en onboard, en el tiempo del suavizado del nivelado (menos de 1 s), como pediste.
- Vale igual cuando la lleva a la vertical el seguimiento (un avión que pasa justo por encima) o el avión en onboard (un looping).
- Los dos ángulos se pueden cambiar: configurador → Funciones → Nivelar horizonte → Más opciones (`level.vertical_off` y `level.vertical_on`). `vertical_off = 90` no suspende nunca el nivelado. Si tu `Camera6DOF.lua` no los tiene, valen 88,5 y 80.

**Lo que conviene saber**

- Si te paras entre 80° y 88,5° después de haber entrado en la zona, la cámara sigue sin nivelar (boca abajo, si cruzaste) hasta que bajes de 80°.
- Con el cabeceo empujado sin soltar, la cámara cruza, se endereza y vuelve a bajar hacia la vertical: una vez nivelada, abajo vuelve a ser abajo.
- Con el seguimiento, un avión que pasa cerca de la vertical pero fuera de la zona (entre 84° y 88,5°, más o menos) sigue haciendo girar la imagen deprisa mientras el nivelado la mantiene recta: es lo que exige el horizonte recto, no un fallo. En la simulación, con un avión a 120 m/s y 300 m por encima: a 80° la imagen gira a 130 °/s; a 84°, a 220 °/s; a 88°, a 660 °/s. Con la zona en 80° / 70° ese caso queda en 130 °/s como mucho. Si lo notas, baja los dos valores.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin (v30) y la página no cambian.

**Qué probar:** con el nivelado encendido, en la cámara libre, la órbita libre y onboard: empujar el cabeceo hasta cruzar la vertical, hacia abajo y hacia arriba; girar a los lados mirando casi en vertical; y seguir a un avión que pase por encima.

## v0.31.1

**Todo en inglés y limpieza interna. La cámara no cambia.**

**Inglés**

- `README.md` es ahora el **manual completo en inglés** (antes una guía rápida): lo mismo que el LEEME, con la referencia de todas las opciones.
- El instalador habla inglés: `Actualizar.cmd` saca sus mensajes en español si Windows está en español y en inglés si no. `Install.cmd` (nuevo) hace lo mismo que `Actualizar.cmd`, con un nombre que se entiende en inglés.
- El indicador de depuración (`debug.overlay`) sale también en el idioma del mod.
- LEEME: los nombres de las acciones de Touch Portal son los del plugin actual (*Aircraft view → Take: cockpit*, *Routes → Add keyframe*…), y corregidos tres datos que estaban atrasados (velocidad de giro y tiempos del viaje del paquete, y el aviso de un `Camera6DOF.lua` con errores, que sale siempre en pantalla).

**Limpieza interna**

- Quitado el configurador anterior, que seguía dentro como arnés de pruebas: sus 22 pruebas (marcadores, recorridos, cabeza en cabina, View.lua y Server.lua, perfiles, conflictos…) pasan ahora por el configurador que se publica.
- Quitado el código que solo usaba aquel: el programa del configurador baja de 339 a 255 KB y la página de 718 a 553 KB. Se ve y funciona igual (140 capturas de todos los apartados, idénticas antes y después).

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin (v30) y la página no cambian.

**Qué probar:** nada nuevo en DCS. Abrir el configurador y comprobar que carga tu configuración y guarda como siempre.

## v0.31.0

**Nivelado como un cabezal de trípode y botones del mando para Touch Portal.**

**Nivelado (cámara libre, órbita libre y onboard)**

- Arreglado: con el nivelado, en la cámara libre la cámara se quedaba clavada mirando recto hacia abajo (o arriba) si se seguía empujando el cabeceo, y en onboard el horizonte daba media vuelta de golpe.
- Ahora, con el alabeo nivelado, la cámara va como un cabezal de trípode. El cabeceo cruza la vertical: si sigues empujando, pasa por ella, da media vuelta para dejar el horizonte recto y sigue hacia el otro lado. Al soltar y volver a empujar, va con la imagen.
- La media vuelta es suave, en el tiempo del nivelado (`level.smoothing`), también cuando la provoca el seguimiento (un avión que pasa justo por encima o por debajo) o el avión en onboard (un looping).
- El giro a los lados es alrededor de la vertical: mirando hacia abajo, la imagen gira sobre su centro en vez de dar bandazos.
- Sin el nivelado no cambia nada.

**Botones del mando para Touch Portal**

- Configurador → Funciones → **Botones para Touch Portal**: 8 casillas (`tp_buttons.b1` … `b8`) a las que se asigna un botón del mando, con el modificador si se quiere. El mismo botón puede seguir haciendo otra cosa sin el modificador.
- Al pulsarlo, el mod avisa al plugin en el acto, y el plugin dispara el evento nuevo **Controller button** (grupo *Controller buttons*): «1: Pressed» al pulsar y «1: Released» al soltar. En Touch Portal se pone en ese evento lo que se quiera (OBS, otros plugins…); mejor en un *Flow*, para usarlo también desde un botón de la página.
- Funcionan en la cámara libre (F11), como los demás botones del mod. Con dos instancias de DCS, el aviso de la segunda no se repite.

**Qué instalar:** el mod (`Actualizar.cmd`) y **reimportar el plugin** (`Camera6DOF.tpp`, v30). La página no cambia.

**Qué probar:** con el nivelado, empujar el cabeceo hacia abajo hasta pasar la vertical (cámara libre, órbita libre y onboard) y girar a los lados mirando hacia abajo; seguir un avión que pase justo por encima. Asignar el botón de OBS (modificador + botón) en Funciones → Botones para Touch Portal, guardar, y en Touch Portal crear el evento *Controller button* → «1: Pressed» con la acción de OBS.

## v0.30.0

**Inglés y español en un solo paquete, y plugin de Touch Portal rehecho.**

**Idioma**

- **Mod:** opción `language` (`en` / `es`) en `Camera6DOF.lua`; sin definir, inglés. Los avisos en pantalla, el aviso de DCS-Depth-of-Field y los textos que el mod manda a Touch Portal salen en ese idioma (los logs siguen en español).
- **Configurador en los dos idiomas** en el mismo archivo: selector ES / EN arriba (por defecto, el del navegador). Una configuración nueva, o un archivo que no traiga `language`, toma el idioma del configurador; se cambia en Avanzado → El mod.
- **`README.md`**, guía rápida en inglés, junto al `LEEME.md`.

**Plugin de Touch Portal (v29), rehecho y en inglés**

- **Seis grupos** de acciones y eventos (Camera, Aircraft view, Bookmarks, Routes, Depth of field, Instances) en vez de una sola lista, y los estados agrupados igual.
- **De 345 estados a 112.** El plugin define solo los de la instancia de destino; los de cada instancia los crea al arrancar si hay dos instancias (la carpeta de la segunda en los ajustes, o en cuanto responde).
- **De 14 acciones a 8:** «Aircraft view» reúne elegir, tomar y cambiar de vista; «Bookmark» y «Route» llevan dentro el «ir al número N»; «Instances» reúne las tres de antes.
- La instancia va al final de cada acción y viene puesta en «Active instance».
- **Ajustes:** de 10 a 6. Los colores y sus estados desaparecen.
- **La página `Camera6DOF-Airshow.tpz2` está pasada al plugin nuevo** (misma disposición y mismos botones).
- Las páginas hechas con el plugin anterior siguen mandando sus órdenes, pero sus eventos ya no saltan (los valores son otros): hay que pasarlas (`dev/touchportal/pagina_v29.py`) o rehacer sus eventos.

**Qué instalar:** el mod (`Actualizar.cmd`), **reimportar el plugin** (`Camera6DOF.tpp`) y **reimportar la página** (`Camera6DOF-Airshow.tpz2`). Los ajustes del plugin cambian de nombre: hay que volver a poner los puertos y las carpetas si no eran los de serie. Para tener el mod en español: abrir el configurador, cargar tu `Camera6DOF.lua` y guardar (añade `language = 'es'`).

**Qué probar:** en Touch Portal, que las acciones y los eventos salen agrupados y que, con las dos instancias, aparecen los grupos «Camera6DOF · Instance 1» y «· Instance 2» en los estados. En la página: que cada botón hace lo de antes y que los colores y los textos cambian solos en las dos mitades. En el mod: los avisos en el idioma elegido.

## v0.29.0

**El configurador nuevo pasa a ser el configurador** (`Camera6DOF-Configurador.html`; el anterior ya no va en el paquete) y **el mod avisa en el primer arranque**.

**Configurador**

- Todas las pestañas con el mismo esquema (lista a la izquierda, lo elegido a la derecha): Primeros pasos · Movimiento · Funciones · Marcadores · DCS · Resumen · Avanzado.
- El **botón modificador** está en Funciones (el primero). En Movimiento → Ejes, la línea que separa un eje del siguiente va debajo de su «Más opciones».
- **Marcadores**, rehecho: cámara libre, cámaras a bordo, recorridos y archivos. El mapa o el avión se elige con una ficha; cada marcador, recorrido y keyframe es una fila corta (nombre y resumen) y sus campos se abren con «Editar». «Guardar» guarda todos los archivos con cambios.
- **DCS**, rehecho: carpetas y guardado, límites del zoom, cabeza en cabina y los grupos de parámetros de View.lua y Server.lua en la lista, sin acordeones. En «Carpetas y guardado», una ficha por archivo con su estado, lo que difiere del original (plegado), descargar, eliminar tu copia de Saved Games y restaurar el original de la instalación. «Guardar copia» guarda los dos archivos si los dos tienen cambios.
- **Cabeza en cabina:** una ficha por avión (los de Server.lua y los medidos por el modo cabina) y, del elegido, sus seis lados y el alabeo, con lo medido y el original debajo de cada campo.
- **Ayudas más cortas:** la explicación de cada campo ocupa dos líneas; un clic en el texto la despliega entera.
- Arreglado: la fila de pestañas de la cabecera mostraba flechas de desplazamiento vertical.

**Mod**

- **Aviso de primer arranque.** Si no hay ningún eje asignado, o no llegan datos de ningún mando de la configuración, el mod lo dice en pantalla al cargar la misión (una vez), aunque el indicador de depuración esté apagado, y manda al configurador. También salen así el error de `Camera6DOF.lua` y el fallo de arranque del motor. Todo lo demás sigue saliendo solo con el indicador encendido.
- **El `Camera6DOF.lua` del paquete ya no trae ejes ni botones** (antes traía los de un mando «Controller» y unos pedales Saitek): cada uno asigna los suyos con el configurador. Los ajustes (velocidades, seguimiento, tiempos…) son los mismos.

**Qué instalar:** el mod (`Actualizar.cmd`). **Tu `Camera6DOF.lua` no se toca**: tus ejes y botones siguen como están. El plugin de Touch Portal no cambia.

**Qué probar:** que con tu configuración no sale ningún aviso nuevo al cargar una misión. El configurador: Marcadores (abrir, cambiar, guardar y comprobarlo en el juego), Recorridos, DCS → Cabeza en cabina con el F/A-18C y Carpetas y guardado. Para ver el primer arranque: renombrar un momento tu `Camera6DOF.lua`, ejecutar `Actualizar.cmd` (copia el del paquete) y cargar una misión en un jugador; después, volver a poner el tuyo.

## v0.28.0

**Configurador nuevo, en pruebas** (`Camera6DOF-Configurador-nuevo.html`, junto al de siempre, que no cambia). Es la primera etapa de la pasada de UX/UI: misma configuración y mismo archivo, otra forma de llegar a ella.

- **Pestañas:** Primeros pasos · Movimiento · Funciones · Marcadores · DCS · Resumen · Avanzado, todas con el mismo esquema (lista a la izquierda, lo elegido a la derecha).
- **Primeros pasos:** cuatro pasos para mover la cámara: conectar la carpeta, ver los mandos, asignar los ejes y guardar.
- **Asignar moviendo:** *Asignar* y se mueve el eje o se pulsa el botón; la barra enseña el eje en vivo. Con el modificador mantenido, queda «con modificador». *A mano* para escribirlo y *Quitar*.
- **Botón modificador** con su sitio propio en Movimiento.
- **Funciones:** cada función (seguimiento, zoom automático, cámara en mano, vista de avión, cabina…) con sus botones y sus ajustes en la misma pantalla; lo poco usado, plegado en «Más opciones». Los botones de los marcadores están en Marcadores.
- **Resumen:** tabla de todo lo asignado, por mando, con los repetidos marcados; un clic lleva a cada asignación.
- **Nombres de DCS:** el mod apunta al arrancar los mandos que ve DCS, con sus ejes y botones, en `Config\Camera6DOF_Dispositivos.lua`; el configurador nuevo lo lee y empareja cada mando del navegador con el de DCS (si no puede saberlo, pregunta una vez y lo recuerda).
- Marcadores y DCS llevan de momento los editores del configurador actual dentro del esquema nuevo; se rehacen en la siguiente etapa.

**Qué instalar:** el mod (`Actualizar.cmd`). El plugin de Touch Portal no cambia.

**Qué probar:** abrir DCS una vez (basta el menú) y comprobar que aparece `Config\Camera6DOF_Dispositivos.lua`. Abrir el configurador nuevo, conectar la carpeta `Config`, pulsar un botón de cada mando y ver en Movimiento → Mandos que cada uno sale con su nombre de DCS. Asignar un eje y un botón moviéndolos, uno con modificador, mirar el Resumen y guardar; comparar el `Camera6DOF.lua` con el de antes.

## v0.27.0

Enfoque que sigue al avión, proporción real de la pantalla y revisión completa del mod antes de la pasada de UX/UI.

**Profundidad de campo.**

- *ENFOCAR AVIÓN* **sigue al avión**: después de la transición el foco va con él (antes se quedaba fijo a la distancia del momento).
  «Seguir al objetivo» viene ahora encendido; apagado, el foco queda fijo como antes.
- **Seguimiento en la órbita libre:** con el seguimiento encendido y sin foco tomado, el enfoque va al avión del grupo seguido (el que
  mira la cámara). Antes solo iba al avión de la vista si estaba cerca del centro de la imagen, y en la órbita libre no enfocaba.
- El número f se escribe como en una lente (f/0.95, f/2.8, f/11).

**Proporción real de la imagen.** El encuadre de grupo y el encuadre del seguimiento suponían una pantalla 16:9. Ahora leen la
proporción de tus opciones de DCS (`Config\options.lua`): en ultrapanorámicas y con tres pantallas, el encuadre de grupo ya no corta
los aviones por arriba y por abajo. En 16:9 no cambia nada. `Camera6DOF_Engine.log` dice la proporción que ha leído.

**Revisión del código para la publicación.**

- Código sin usar fuera (variables, funciones y restos de versiones anteriores); `luacheck` sin avisos y prueba que lo vigila
  (`t_luacheck.py`, también que todo el Lua sea ASCII).
- `Camera6DOF_Cabinas.lua` se guarda como los marcadores y los recorridos (el archivo anterior no se borra hasta que el nuevo está
  en su sitio).
- Prueba nueva `t_fuzz_ordenes.py`: 1550 órdenes del control remoto, movimientos de ejes y aviones que desaparecen al azar, con y
  sin DCS-Depth-of-Field (y con uno que falla): ni un error en los logs ni una cámara no válida.
- **Plugin de Touch Portal probado por primera vez de verdad** (`t_plugin.py`, con PowerShell 7 y un Touch Portal de mentira): las 94
  opciones de sus acciones mandan una orden que el mod conoce y el estado del mod llega a estados que existen en `entry.tp`.
- El motor gasta un 15-25 % menos de tiempo por fotograma (medido en el banco de pruebas): las funciones de Lua que usa a cada paso
  están directamente en su entorno.
- Revisión completa del mod en `dev/revision/REVISION-v0.26.3.md` (conclusión: no hace falta ningún cambio grande).
- Los errores del hook se anotan otra vez en cada misión, y cada error distinto (antes, solo el primero de toda la sesión de DCS).
- `README.md` del repositorio puesto al día (hablaba de `Export.lua` y de las vistas F2 / F4) y tabla de la «Primera prueba» del
  LEEME corregida (el zoom y subir / bajar del archivo del paquete).

**Qué instalar:** `Actualizar.cmd`. El plugin de Touch Portal (v28) y la página no cambian.

**Qué probar:**

- *ENFOCAR AVIÓN*: tras la transición, el foco debe seguir al avión mientras se acerca o se aleja.
- Seguimiento sin foco tomado en la cámara libre y en la órbita libre: debe enfocar el avión seguido; sin seguimiento, enfoca
  DCS-Depth-of-Field por su cuenta.
- Si usas una pantalla que no es 16:9: encuadre de grupo con una formación abierta en vertical (deben caber todos).
- Lo de siempre (cámara libre, órbita, onboard, modo cabina, marcadores): no debe notarse ningún cambio.

## v0.26.3

**Touch Portal: ENFOCAR AVIÓN pasa al avión elegido.** Con el foco tomado, si eliges otro avión con las flechas y pulsas
*ENFOCAR AVIÓN*, el foco pasa a ese avión con la transición (antes volvía al enfoque automático). Si no has cambiado de avión (o
has elegido *Automático*), sigue volviendo al enfoque automático.

**Qué instalar:** `Actualizar.cmd`. El plugin de Touch Portal y la página no cambian.

**Qué probar:** toma el foco en un avión, elige otro con las flechas y pulsa *ENFOCAR AVIÓN*: el foco va al nuevo y el botón sigue
verde; púlsalo otra vez sin cambiar de avión y vuelve al automático.

## v0.26.2

**Profundidad de campo: el enfoque automático de Camera6DOF, solo con el seguimiento.** En la vista de avión (persecución, onboard,
órbita y órbita libre) el mod ya no enfoca siempre el centro del avión: si el **seguimiento** no está encendido y no hay foco tomado
(*ENFOCAR AVIÓN*), deja el enfoque automático propio de DCS-Depth-of-Field. Con el seguimiento encendido enfoca, como antes, el avión
de la vista de avión o, en la cámara libre, el del grupo seguido más próximo al centro.

**Qué instalar:** `Actualizar.cmd`. El plugin de Touch Portal y la página no cambian.

**Qué probar:** con DCS-Depth-of-Field, en onboard y en órbita sin seguimiento el enfoque lo hace LensDOF (el aviso de su estado dice
*modelo* o *centro*, no *Camera6DOF*); enciende el seguimiento y pasa a enfocar el avión; *ENFOCAR AVIÓN* sigue mandando en los dos
casos.

## v0.26.1
**Las flechas de profundidad de campo de la página muestran a qué pasarían.**
- En las filas *ENFOCAR AVIÓN*, *APERTURA* y *LENTE*, las flechas ahora muestran lo que elegirían, como las de vista: el avión anterior / siguiente para el foco (o *Automático*), el número f un paso más abierto / cerrado y el perfil de lente anterior / siguiente. Se actualizan al elegir y al tomar.
- **Plugin v28:** estados nuevos *avión anterior / siguiente para el foco*, *diafragma un paso más abierto / cerrado* y *perfil de lente anterior / siguiente* (en los tres grupos); entran en el evento *Refrescar texto* de la profundidad de campo.
- **Mod:** el estado del control remoto lleva `dof_sel_prev`, `dof_sel_next`, `dof_f_prev`, `dof_f_next`, `dof_prof_prev` y `dof_prof_next`.
- La página se genera ahora con `dev/touchportal/pagina_dof.py` desde la que exportaste.
- **Pruebas:** `t_dof.py` D30-D31.
- **Para instalar:** `Actualizar.cmd`, **reimporta el plugin** `TouchPortal\Camera6DOF.tpp` (v28) e **importa la página** `TouchPortal\Camera6DOF-Airshow.tpz2`.
- **Para probar:** con DCS-Depth-of-Field, pulsa las flechas de cada fila: el texto de las flechas y del botón central debe cambiar a lo que eligen.

## v0.26.0
**Profundidad de campo en la página de Touch Portal: elegir y tomar el foco, la apertura y la lente.**
- **Página «Camera6DOF Airshow»** (`TouchPortal\Camera6DOF-Airshow.tpz2`): es la tuya (13 × 8) con las tres filas de profundidad de campo ya conectadas en las dos instancias (izquierda = instancia 2, derecha = instancia 1):
  - **◀ AVIÓN · ENFOCAR AVIÓN · AVIÓN ▶**: las flechas eligen el avión para el foco (el primero de la lista es *Automático*); *ENFOCAR AVIÓN* muestra el elegido, lleva el foco a él con la transición y se pone verde; **pulsado otra vez, vuelve al enfoque automático**.
  - **◀ f/ · APERTURA · f/ ▶**: abrir / cerrar un paso de diafragma; *APERTURA* muestra el número f elegido y pasa a él.
  - **◀ LENTE · LENTE · LENTE ▶**: perfil de lente anterior / siguiente; *LENTE* muestra el elegido y pasa a él.
  - Arreglado de paso: las flechas de esas filas en la mitad derecha eran copias de las de la izquierda y mandaban a la instancia 2.
- **Plugin v27:** acción nueva *Profundidad de campo* → *Foco: tomar / automático (alternar)*; estado *foco tomado* (On / Off) con su color; eventos *Cambia profundidad de campo, foco tomado* y *Refrescar texto: cambian los datos de la profundidad de campo* (para que los botones muestren lo elegido).
- **Mod:** orden remota `dof_focus_toggle` (tomar el foco o, si ya está tomado, volver al automático).
- **Pruebas:** `t_dof.py` D28-D29 (alternar: toma el elegido y vuelve al automático).
- **Para instalar:** doble clic en `Actualizar.cmd`, **reimporta el plugin** `TouchPortal\Camera6DOF.tpp` (v27) y luego **importa la página** `TouchPortal\Camera6DOF-Airshow.tpz2` (sustituye a la tuya; si la has cambiado desde que me la mandaste, esos cambios no están).
- **Para probar:** en cada mitad, elige un avión con las flechas de *AVIÓN* (el texto de *ENFOCAR AVIÓN* cambia), pulsa *ENFOCAR AVIÓN* (se pone verde y enfoca) y otra vez (vuelve al automático y al color normal). Luego las flechas de *f/* y *LENTE* y sus botones centrales.

## v0.25.0
**Vista onboard: la cámara se mueve en sus propios ejes, tal como se ve.**
- Adelante / atrás van hacia donde mira la cámara, y derecha / izquierda y arriba / abajo son los de la imagen. Antes, con el nivelado y el avión alabeado o cabeceado, la traslación seguía los ejes de la cámara sin nivelar, que acababan siendo los del avión: «arriba» subía inclinado y «derecha» se iba en diagonal. Ahora coincide con lo que ves (con el nivelado, arriba es la vertical). La cámara sigue yendo con el avión; solo cambia en qué dirección la mueven los ejes. Vale también al salir del modo cabina a la vista onboard.
- **Pruebas:** `t_onboard_ejes.py`: avión alabeado 60° y con el morro arriba, cámara mirando de lado y nivelada; adelante, arriba y derecha van por los ejes de la imagen (antes, arriba y derecha se desviaban 44°).
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v26).
- **Para probar:** en la vista onboard de un avión que vira, con el nivelado encendido y la cámara girada de lado, mueve adelante, arriba y a la derecha: debe ir hacia donde mira y por los lados de la imagen.

## v0.24.0

Profundidad de campo con el mod aparte **DCS-Depth-of-Field** (v0.7.0 o posterior), manejada desde Touch Portal.

- **Enfoque al avión:** en la vista de avión, el avión seguido; con el seguimiento, el del grupo más próximo al centro. Se manda cada
  fotograma la distancia de su plano de enfoque. Sin avión, DCS-Depth-of-Field usa su propio autofoco.
- **Cambio de foco de cine:** *Foco: avión anterior / siguiente* elige un avión de una lista propia (la cámara puede seguir a otro);
  *Foco: tomar* lleva el foco a él en el tiempo de la transición y lo deja fijo o, con *seguir al objetivo*, lo sigue; *Foco:
  automático* devuelve el autofoco.
- **Diafragma y lente:** se eligen paso a paso / perfil a perfil y se *toman* con transición (la lente pasa de una a otra mezclando sus
  características).
- **Ajustes:** acción nueva *Profundidad de campo: ajuste* para cualquier ajuste de `LensDOF.cfg` (y el perfil por su nombre), al
  momento o con transición: varias en un botón componen ajustes rápidos.
- *Aviso en pantalla* de DCS-Depth-of-Field (encender / apagar); cada elección sale en él, también en multijugador.
- Estados nuevos en Touch Portal: avión elegido y su distancia, avión tomado, estado del foco, perfil y número f elegidos, aviso en
  pantalla y transición.

Instalar: copia `es\Saved Games\DCS\Scripts` como siempre y **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`,
versión 26). Instala también DCS-Depth-of-Field v0.7.0.

Qué probar:
- Foco: elegir avión (aviso «Foco elegido»), *tomar* con y sin *seguir al objetivo*, y *Foco: automático*.
- Diafragma y lente: elegir y *tomar*; que las transiciones sean suaves.
- Un botón con varias acciones *Profundidad de campo: ajuste* (por ejemplo perfil + número f + fuerza, con transición).

## v0.23.0
**Cabinas conocidas (el mod recuerda cada avión y la caja se cambia desde el configurador), `chase.lua` en partes y LEEME reescrito.**
- **El modo cabina recuerda cada avión.** Lo que mide de cada cabina se guarda en `Config\Camera6DOF_Cabinas.lua`: la escala de los comandos de la cabeza, los topes de cada lado (la caja de la cabina), cuánto se aparta el cuerpo al girar y una copia del `Views.lua` del avión, que el mod busca solo en la instalación por el nombre del avión. La siguiente vez en ese avión **no calibra** (la cámara no se mueve al empezar), **sale por cada lado sin la parada** de la primera vez y **puede volver mirando hacia atrás** si ya lo hiciste otro día.
- **Si cambias los límites, lo nota:** con cada medida guarda la fecha y el tamaño de `Server.lua` (Saved Games e instalación) y del `Views.lua` del avión. Si alguno ha cambiado, mide los topes de nuevo (la escala y lo que se aparta el cuerpo se conservan). En el log: «modo cabina: <avión>: N desfases de giro y N topes guardados» o «(los topes se miden de nuevo: …)». El archivo se puede borrar: se vuelve a medir.
- **Configurador** (*View.lua / Server.lua* → `Server.lua` → *Límites de la cabeza en cabina*): nueva lista *Cabinas medidas por el modo cabina*, con lo medido de cada lado. Si el avión no tiene bloque en `Server.lua`, *Cambiar su caja* lo añade con la copia de su `Views.lua` (ya no hace falta buscar el archivo) y cambias sus límites como los de cualquier otro; en cada campo se ve al lado lo medido (`arriba (medido 0.065)`). Se guarda con el resto de `Server.lua` y vale al reiniciar DCS.
- **`chase.lua` en partes** (sin cambios de comportamiento): el núcleo de la vista de avión queda en `chase.lua` (374 líneas, antes 890) y el resto en `chase_avion.lua` (aviones, grupos y cámara), `chase_soporte.lua` (soporte de la cámara en mano onboard) y `chase_pose.lua` (lo de cada fotograma).
- **LEEME reescrito** (1.150 → 760 líneas): cuenta cómo funciona el mod hoy, sin las notas de versión ni el historial (que siguen aquí, en el CHANGELOG). Lo mismo con las instrucciones internas del proyecto. El `README.md` en inglés se queda como estaba hasta la pasada de traducción, con un aviso.
- **Pruebas:** `t_cabinas.py` (guardar, segunda vez sin calibrar y sin parada, topes de nuevo si cambia `Server.lua`) y `t_hd_cab.py` (configurador: lista, añadir el bloque desde la copia y cambiar la caja). Todas las de la vista de avión pasan igual con `chase.lua` partido.
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v24).
- **Para probar:** usa el modo cabina en un avión (la primera vez calibra como siempre), apágalo y vuelve a tomarlo: no debería moverse la cámara al empezar y debería salir por un lado ya medido sin parada. Luego, en el configurador, mira la lista de cabinas medidas y prueba *Cambiar su caja*. Comprueba también que la vista de avión (órbita, onboard, órbita libre) va como siempre.

## v0.22.0
**Modo cabina en Touch Portal y LEEME del modo cabina reescrito.**
- **Salir / volver a la cabina a mano:** acción nueva en *Producción* → *Salir / volver a la cabina*. Con el modo cabina encendido, en la cabina sale a la vista onboard sin tener que empujar contra un tope; fuera, vuelve a la cabina. Si al volver la cámara está fuera de la caja de la cabina (o girada o con un zoom que no caben), es un **corte**: la cabeza va al punto de la caja más cercano, con el giro y el zoom dentro de los límites. Útil para cortar en directo.
- **Estado nuevo *modo cabina*** (para el destino actual y cada instancia): *Apagado*, *Dentro* (en la cabina, también mientras calibra) o *Fuera* (en la vista onboard), con su color (verde dentro, ámbar fuera, gris apagado). Sirve para que el botón *Tomar Cabina* muestre dónde está la cámara (*Cambiar aspecto según estado del plug-in* → color de modo cabina).
- **LEEME:** la sección *Modo cabina* está reescrita de una vez, contando cómo funciona hoy (encender, topes, salir y volver, a mano, ampliar la caja) sin las notas de cada versión, que siguen en este historial. También en el `README.md` en inglés.
- **Control remoto:** orden `cockpit_swap` y campo `cockpit=0/1/2` en el estado (para otros programas).
- **Pruebas:** `t_cabina_out.py` O13-O15: estado en la cabina, salir a mano sin empujar y volver a mano con la cámara fuera de la caja.
- **Para instalar:** doble clic en `Actualizar.cmd` y **reimporta el plugin** `TouchPortal\Camera6DOF.tpp` (v24). La configuración no cambia.
- **Para probar:** en Touch Portal, pon en un botón la acción *Salir / volver a la cabina*, y en el de *Tomar Cabina* el color de *modo cabina*. Con el modo encendido, pulsa el botón nuevo dentro y fuera (también con la cámara lejos del avión, para ver el corte).

## v0.21.4
**Modo cabina: sale en cuanto llega al tope, sin pararse.** Hasta ahora había que empujar 5 cm más allá del tope para salir a la vista onboard, y mientras tanto la cabeza se quedaba quieta en el tope: se notaba una parada. Ahora, con el tope ya medido, sale en cuanto lo que pides llega al tope y sigues empujando, sin parar (y con la inercia de la v0.21.3).
- La primera vez que llegas a un lado todavía hay una parada muy corta: el mod tiene que ver que la cabeza no avanza para saber dónde está el tope (unos 3 fotogramas). Las siguientes veces ya sale sin parar.
- Ahora es más fácil salir sin querer (por ejemplo, con un giro grande cerca de un tope), como habíamos hablado.
- Tu grabación de la v0.21.3: dos salidas y dos vueltas sin salto (la cabeza a 1-2 cm de la cámara al volver).
- **Pruebas:** `t_cabina_inercia.py` I5: con el tope medido, sale sin pararse antes en el tope.
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v23).
- **Para probar:** *Tomar Cabina*, llega a un tope una vez (para que lo mida), vuelve a dentro y sal otra vez por ese lado: no debería notarse la parada.

## v0.21.3
**Modo cabina: la cámara conserva su inercia al salir y al volver.** Tu grabación con el F/A-18C confirma que el salto se ha ido: al salir, la cámara queda donde estaba desde el primer fotograma, y al volver la cabeza aparece a 1-2 cm de la cámara en los cinco cambios.
- **Inercia:** hasta ahora, en cada cambio la cámara se paraba y arrancaba de cero (el suavizado de los ejes empezaba de nuevo). Ahora el movimiento y el giro suavizados pasan de la cabina a la vista onboard al salir, y de la vista onboard a la cabina al volver: la cámara sigue moviéndose y girando como venía.
- Sigue habiendo una pequeña parada justo antes de salir: hace falta empujar unos 5 cm contra el tope para salir (para que no salga sola al girar la cabeza), y mientras tanto la cabeza está quieta en el tope.
- **Pruebas:** `t_cabina_inercia.py` (con suavizado): al salir sigue subiendo a la velocidad del eje sin arrancar de cero; al volver sigue bajando a la misma velocidad.
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v23).
- **Para probar:** *Tomar Cabina*, sal y vuelve en pleno movimiento (por ejemplo, de lado y girando a la vez) y mira si el cambio se nota menos.

## v0.21.2
**Modo cabina: el salto al salir y al volver, y la misma velocidad dentro y fuera.** Tu grabación con el T-38A explica las dos cosas.
- **El salto.** Al salir a F11, durante unos 8 fotogramas (0,1 s) DCS no deja mover la cámara: la pone donde estaba la de la cabina **más otra vez** el desplazamiento de la cabeza, a ~1 m y girada. Y al volver, el primer fotograma de la cabina hace lo mismo al revés. Pasa en todas las salidas y vueltas de tus dos grabaciones. Lo que suma DCS son los comandos de cabeza (los de TrackIR) que manda el mod, así que ahora, al salir, el mod los pone **a cero en el mismo fotograma**, los deja a cero mientras estás fuera y solo los vuelve a mandar después de la orden de volver a la cabina. Si mi lectura es correcta, al salir quedará como mucho un fotograma raro y al volver ninguno. Es una deducción a partir de las grabaciones: la próxima grabación lo confirmará (busca las líneas `R` justo después de `a F11 en onboard` y `vuelta: primer fotograma`).
- **La velocidad.** Dentro de la cabina contaban la velocidad aumentada y el ajuste de velocidad (en tu grabación lo tenías a ×0,26 casi la mitad del tiempo), pero en la vista onboard no: fuera iba casi 4 veces más rápido. Ahora **la vista onboard también los usa** (los mismos que la cámara libre). Esto vale también para la vista onboard normal, no solo al salir de la cabina.
- **Pruebas:** `t_cabina_out.py` O11-O12: fuera, con la velocidad reducida (×0,25) se mueve a un cuarto; fuera, los comandos de la cabeza están a cero.
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v23).
- **Para probar:** con el grabador encendido, *Tomar Cabina*; sal y vuelve varias veces con la cabeza bien desplazada y girada (que es cuando más se notaba el salto); prueba también la velocidad reducida dentro y fuera. Mándame el `.c6r`.

## v0.21.1
**Modo cabina: la vuelta a la cabina, sin salto mirando hacia atrás y sin el fotograma con la cabeza neutra.** Tu grabación con el T-38A confirma que salir funciona bien: siete salidas a onboard (a los lados, contra topes a 0,8 m) sin ningún salto y con la cámara pegada al avión, y seis vueltas a la cabina. Dos cosas a corregir al volver:
- **Mirando hacia atrás, la cabeza aparecía 0,2 m a un lado.** En la última vuelta (guiñada −170°) la cabeza quedó 22 cm a un lado de donde estaba la cámara: mirando atrás el cuerpo se aparta, y como dentro de la cabina no habías girado tanto, el mod no sabía cuánto. Ahora **solo vuelve con un giro que ya has hecho dentro de la cabina** (el mismo, o a menos de 15°); si no, sigue fuera hasta que giras la cámara hacia un giro conocido (hacia delante, normalmente).
- **Un fotograma con la cabeza en su sitio de serie.** Al volver, el primer fotograma de la cabina salía con la cabeza neutra (en tu grabación, ~0,8 m y ~50° fuera de sitio, durante 1/90 s: un parpadeo) y el siguiente ya bien. Ahora el mod manda la posición de la cabeza **después** de la orden de pasar a la cabina, y no antes. No lo puedo probar fuera de DCS: la grabación lo dirá (línea nueva `H ev vuelta: primer fotograma en la cabina…`, con la cabeza medida y la pedida).
- **Pruebas:** `t_cabina_out.py` O9-O10: fuera y mirando hacia atrás no vuelve; al girar hacia delante vuelve sin salto.
- **Para instalar:** doble clic en `Actualizar.cmd`. La configuración y el plugin no cambian (v23).
- **Para probar:** con el grabador encendido, *Tomar Cabina*, sal por un tope, vuelve unas cuantas veces (mirando hacia delante y, una vez, hacia atrás sin haber mirado atrás antes en la cabina) y mira si aún se ve el parpadeo al volver. Mándame el `.c6r`.

## v0.21.0
**Modo cabina: sale a la vista onboard al empujar contra un tope y vuelve a la cabina al entrar en la caja.**
- **Salir:** con el modo cabina encendido, si **sigues empujando contra un tope** ya medido (unos 5 cm más allá), la cámara pasa sola a F11 en la **vista onboard** del mismo avión, desde donde está y sin salto. Sigue pegada al avión y gira con él, como la cabina, y los ejes la mueven por fuera con las velocidades de siempre. El zoom se mantiene. Girar la cabeza no la saca: hace falta un tope medido y empujar contra él.
- **Volver:** cuando la vuelves a meter **dentro de la caja de la cabina** (con 6 cm de margen, para que no entre y salga en el borde) y su giro y su zoom caben en la cabina (guiñada < 170°, cabeceo < 85°, alabeo < 80°, zoom de 20° a 140°), regresa a la cabina con la cabeza en ese sitio y el modo sigue encendido.
- **Si F11 no entra** (p. ej. un servidor sin vistas externas), se queda en la cabina con el tope y no lo vuelve a intentar.
- **Opción nueva** `views.cockpit_exit` (configurador → *Botones* → «Modo cabina: salir a onboard en los topes»), encendida en el archivo del paquete. Apagada, la cámara se queda en el tope como en la v0.20.0.
- En el cambio se nota el modelo exterior del avión (y el piloto) y el sonido de fuera.
- **Pruebas:** `t_cabina_out.py`: no sale girando ni moviéndose dentro de la caja; sale empujando contra el tope de arriba sin salto; fuera va pegada al avión en vuelo; vuelve al entrar en la caja sin salto y los ejes siguen moviendo la cabeza.
- **Para instalar:** doble clic en `Actualizar.cmd`. Si tu `Camera6DOF.lua` no tiene `cockpit_exit`, vale `true`. El plugin no cambia (v23).
- **Para probar:** con el grabador encendido, *Tomar Cabina*; empuja contra un tope (por ejemplo, hacia delante contra el parabrisas o hacia arriba), sal, muévete por fuera, también con el avión alabeando, y vuelve a meter la cámara en la cabina. Mándame el `.c6r` si algo va raro.

## v0.20.0
**Configurador: límites de la cabeza en cabina.** Tus dos pruebas con el F/A-18C confirman que ampliar los `limits_6DOF` en `Server.lua` funciona, tanto en la copia de Saved Games como en la instalación: el modo cabina llegó a unos 0,6 m a los lados, 0,5 m arriba, 0,6 m abajo y atrás y 0,75 m delante (de serie, 0,18 / 0,065 / 0,3 / 0,13 / 0,3 m). Ahora se hace desde el configurador.
- **Dónde:** pestaña *View.lua / Server.lua de DCS* → `Server.lua` → sección nueva *Límites de la cabeza en cabina*.
- **Aviones que ya tienen bloque** (los de serie de `Server.lua`, como el A-10A o el F-15C, y los que añadas): sus límites en metros (x atrás / delante, y abajo / arriba, z derecha / izquierda) y el alabeo, para cambiarlos. Si el bloque no los lleva, parte de los de serie (`default_fighter_player`).
- **Añadir un avión:** elígelo de `Mods\aircraft` de la instalación; el configurador copia el bloque de vistas de su `Views.lua` con el nombre interno de su `entry.lua` (el F/A-18C es `FA-18C_hornet`). Para un avión de la comunidad, elige su `Views.lua` y su `entry.lua` de `Saved Games\DCS\Mods\aircraft\<avión>`. Los que usan funciones propias en `Views.lua` (como el Mi-24P) no se pueden añadir y lo dice.
- Se guarda con el resto de `Server.lua` (en Saved Games o en la instalación, como elijas), cuenta como cambio en la lista de *Cambios* (con *Volver al original* / *Quitar*) y se conserva al reconstruir la copia tras una actualización de DCS. Vale al **reiniciar DCS entero**.
- **Para instalar:** copia el nuevo `Camera6DOF-Configurador.html` (o `Actualizar.cmd`). El mod no cambia respecto a la v0.19.1; el plugin tampoco (v23).
- **Para probar:** quita tu bloque a mano del `Server.lua` (o elimina la copia de Saved Games), conecta la instalación en el configurador, añade el FA-18C, pon los límites que quieras, guarda, reinicia DCS y comprueba con *Tomar Cabina*.

## v0.19.1
**Modo cabina: la caja de topes ya no se cierra con giros grandes.** Tu grabación con el F/A-18C y los límites ampliados en `Server.lua` confirma que el método funciona: el modo cabina llegó a unos 0,6 m a los lados, 0,5 m arriba y 0,6 m abajo y atrás (antes, 0,1-0,3 m). Pero mirando muy de lado y hacia abajo (guiñada 120°, cabeceo −60°) y moviéndote a la vez, el mod apuntó tres topes al lado equivocado de la cabeza neutra; el de abajo quedó 6 mm por debajo del de arriba y ya no se podía mover la cabeza en vertical.
- **Arreglado:** un tope solo cuenta si está a su lado de la cabeza neutra y a 5 cm como poco (la caja de DCS siempre la contiene).
- **Pruebas:** `t_cabina.py` repite ese caso (giros grandes y movimiento en diagonal a la vez) y comprueba que la caja sigue abierta y que se puede subir y bajar.
- **LEEME:** cómo ampliar los límites de la cabeza (bloque `ViewSettings` en `Config\View\Server.lua`, nombre interno del avión, reiniciar DCS).
- **Para instalar:** doble clic en `Actualizar.cmd`. El plugin no cambia (v23).
- **Para probar:** con el F/A-18C y los límites ampliados, *Tomar Cabina*, mira muy de lado y hacia abajo y muévete; luego sube y baja la cabeza: debe moverse.

## v0.19.0
**Recorridos: reproducir el recorrido N y retocar keyframes desde el juego.**
- **Reproducir el recorrido N** (acción nueva de Touch Portal *Recorridos: reproducir el recorrido N*): elige y reproduce ese recorrido en una sola pulsación, sin pasar por siguiente / anterior, como *Ir a marcador N*. Dos pulsaciones seguidas = corte. Desde otra vista entra en F11 y empieza en el primer keyframe. El número es el orden del recorrido en el configurador.
- **Keyframe actual:** cada recorrido tiene un keyframe actual (el último al que fuiste, que añadiste o que insertaste). *Keyframe siguiente / anterior* (en *Recorridos de cámara*) y la acción nueva *Recorridos: ir al keyframe N* llevan la cámara a él con su zoom, en lo que dura el viaje a un marcador (dos pulsaciones seguidas = sin viaje).
- **Retocarlo:** colócalo con los ejes y pulsa *Sustituir keyframe* (conserva sus segundos), *Insertar keyframe después* (añade uno nuevo detrás) o *Borrar keyframe actual*. Así se afina un recorrido mirándolo en DCS, sin pasar por el configurador.
- **Touch Portal (plugin v23):** opciones nuevas en *Recorridos de cámara*, las dos acciones con número y el estado *keyframe actual para editar* (`3/5`).
- **Para instalar:** doble clic en `Actualizar.cmd` y **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, v23).
- **Para probar:** un botón *Reproducir el recorrido 1* y otro con el 2; en un recorrido, *Keyframe siguiente* hasta uno, muévelo un poco con los ejes y *Sustituir keyframe*; *Insertar keyframe después* en otro sitio; *Borrar keyframe actual*; y reprodúcelo para ver los cambios.

## v0.18.0
**Recorridos de cámara.** Una lista propia de keyframes (posiciones de cámara), **aparte de los marcadores**, por la que la cámara pasa sola con una curva suave, como una grúa o un dron. Son fijos en el mapa y se guardan en `Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua` (uno por mapa, compartido por las dos instancias); tu lista de marcadores no se toca.
- **Montarlo desde Touch Portal** (acción nueva *Recorridos de cámara*): en F11 coloca la cámara y pulsa *Añadir keyframe* (guarda posición, orientación con alabeo y zoom); *Borrar último keyframe*, *Nuevo recorrido*, *Recorrido siguiente / anterior* (puede haber varios por mapa).
- **Tiempo por tramo:** cada keyframe guarda los segundos que se tarda en llegar a él desde el anterior (al añadirlo, `bookmarks.route_time`, 5 s; se cambia en el configurador). El del primero es el viaje desde donde esté la cámara y, en bucle, el tramo del último al primero.
- **Reproducir:** la cámara va al primer keyframe y pasa por todos sin pararse (sin tirones en los keyframes); sin bucle arranca y se para suave en el último. Dos pulsaciones seguidas = corte (empieza en el primero sin viaje). Desde otra vista entra en F11 y empieza ya en el primero.
- **Bucle** (encender / apagar, se guarda con el recorrido): del último vuelve al primero sin tirón.
- **Salir cuando quieras:** mover cualquier eje suelta el recorrido y la cámara sigue libre con la velocidad que llevaba; *Parar* lo para. Ir a un marcador, un salto de grupo, la vista de avión o salir de F11 también lo acaban.
- **Seguimiento:** con el seguimiento encendido, la posición va por el recorrido y la cámara mira al avión seguido. Nivelado, cámara en mano y zoom automático, como siempre.
- **Zoom:** si todos los keyframes tienen zoom, el recorrido lo lleva por la misma curva; si tocas el zoom, te lo devuelve hasta la próxima vez.
- **Configurador:** la pestaña pasa a llamarse *Marcadores y recorridos* y tiene la sección *Recorridos de cámara*: nombre, bucle y orden de cada recorrido, y de cada keyframe los segundos del tramo, posición, rumbo, cabeceo, alabeo y zoom; añadir, duplicar, quitar, reordenar, importar y exportar. El mod relee el archivo cuando cambia, también con la misión en marcha. Opción nueva *Recorridos: tramo de un keyframe nuevo* (`bookmarks.route_time`) en la sección de marcadores.
- **Touch Portal (plugin v22):** acción *Recorridos de cámara* y estados *recorrido elegido* (`[1/3]`), *keyframes*, *duración*, *keyframe por el que va*, *recorrido reproduciéndose* y *bucle* (con sus colores).
- **Arreglado:** encender la vista de avión durante el viaje a un marcador ya no la apaga al momento.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia `Scripts` y `Camera6DOF-Configurador.html`). **Reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, v22) para tener la acción y los estados nuevos. La configuración solo gana `bookmarks.route_time` (si no está, vale 5 s).
- **Para probar:** en F11, *Añadir keyframe* en 3-5 sitios (con distintos zooms y algo de alabeo), apártate y *Reproducir*; prueba *Bucle*, mover un eje a mitad, *Parar*, dos pulsaciones de *Reproducir* (corte) y con el seguimiento encendido sobre un avión. En el configurador cambia los segundos de algún tramo, guarda y vuelve a reproducir (sin salir de la misión).

## v0.17.5
**Sin textos en pantalla durante la producción.** Con el indicador de depuración apagado (`debug.overlay = false`, lo normal), el mod ya no muestra **ningún** mensaje arriba a la derecha: ni «listo», ni la vista o el avión al cambiar, ni el grabador, ni la velocidad al subirla o bajarla, ni los del modo cabina, ni los avisos (configuración, motor, vigilante de instancia, límite de zoom). Hasta ahora esos se mostraban siempre.
- **Dónde ver los avisos:** en `Logs\Camera6DOF_Hook.log` (líneas «texto en pantalla (no se muestra: debug.overlay apagado): …») y, el último, en el estado `msg` de Touch Portal, como antes.
- Para volver a verlos en pantalla (pruebas, depuración): `debug = { overlay = true }` o, en el configurador, *Avanzado y depuración → Indicador en pantalla*.
- **Pruebas:** `t_overlay.py` comprueba que, con el indicador apagado, no sale ningún texto en toda la sesión (ni con la configuración rota) y que los avisos van al log.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`). El plugin no cambia (v21). El configurador solo cambia en los textos de ayuda.
- **Para probar:** con `debug.overlay = false`, carga una misión, cambia de vistas, enciende el grabador, sube la velocidad y usa *Tomar Cabina*: no debe salir nada en pantalla.

## v0.17.4
**Modo cabina: topes bien también mirando hacia atrás.** Tu última grabación (v0.17.3) mostró los topes buenos (abajo 0,31 m, arriba 0,12, lados 0,25, atrás 0,22 y delante 0,41) y, después, cuatro falsos casi en el centro de la cabeza (a 2 y 3 cm) al mirar hacia atrás. El motivo: al girar la cabeza, DCS la mueve un poco por su cuenta (los ojos van con el cuello y, mirando hacia atrás, el cuerpo se aparta: a 180°, 0,25 m hacia un lado y 0,15 m hacia delante) y **limita la cabeza después de sumar eso**. El mod guardaba los topes en «lo que pide» y no en «dónde está la cabeza», así que, mirando atrás, el lateral de la cabina aparecía 25 cm antes y luego te bloqueaba en el centro.
- **Ahora los topes van en la posición real de la cabeza** (fijos en la cabina, mires hacia donde mires) y el mod sigue cuánto desplaza el giro la cabeza (y lo recuerda por ángulos de 15°) para no pedir más allá del tope.
- **El desplazamiento no puede «comerse» un tope:** solo se acepta tan deprisa como lo puede mover el giro; si la cabeza no llega a donde se pide, se nota en seguida (también moviéndote y girando a la vez).
- **Un tope falso se corrige solo:** el mod deja pedir 2 cm más allá del tope; si la cabeza pasa de él, el tope se mueve con ella.
- **Grabador:** cada fotograma lleva también el desplazamiento por el giro y los topes conocidos (`o …` y `lim …`).
- **Pruebas:** la cabeza simulada de `t_cabina.py` imita ahora a DCS (el cuerpo se aparta al mirar atrás y los límites se aplican después); se prueba mirar hacia atrás y moverse de lado a lado (sin topes falsos y llegando a los dos lados) y moverse girando hasta el lateral.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`). El plugin no cambia (v21).
- **Para probar:** con el grabador encendido, *Tomar Cabina*, gira hasta mirar hacia atrás (por los dos lados) y muévete de lado a lado, arriba y abajo hasta los límites; luego lo mismo mirando de lado y combinando giros y movimientos. Mándame el `.c6r` si algo sigue raro.

## v0.17.3
**Modo cabina: topes también a poca velocidad (el de arriba y abajo).** Tu grabación lo ha dejado claro: DCS limita la cabeza a los límites del avión (en el A-10C, 0,1 m hacia arriba y 0,3 m hacia abajo, 0,25 m a los lados), pero el mod solo detectaba un tope si te movías deprisa: miraba 6 fotogramas y, despacio, la cabeza avanzaba menos de 3 cm en ese tiempo. Por eso al subir o bajar despacio el mod seguía «subiendo» aunque la cámara ya no se movía (en tu grabación, hasta 12 cm por encima del techo y 13 por debajo del suelo de la cabeza) y al moverte después se mezclaba todo: había que deshacer ese camino antes de que la cámara respondiera.
- **Ahora los topes se miran por distancia, no por tiempo:** en cada eje, cuando lo pedido avanza 3 cm y la cabeza no ha avanzado ni el 30 %, ahí hay un tope (a cualquier velocidad). Pasado por tu grabación, encuentra los cuatro que hay: abajo (0,98 m), arriba (1,37 m) y a los dos lados (±0,25 m).
- Mientras giras deprisa no se buscan topes (al girar, los ojos se mueven con el cuello y parecería que la cabeza no avanza).
- **Pruebas:** la cabeza simulada de `t_cabina.py` tiene ahora también el tope de arriba y abajo del A-10C; se prueba subir despacio (0,1 m/s) hasta el tope y que al bajar la cámara responda en seguida.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`). El plugin no cambia (v21).
- **Para probar:** con el grabador encendido, *Tomar Cabina* y moverte despacio hacia arriba, abajo, a los lados, adelante y atrás hasta los límites, y volver; luego movimientos combinados con giros. Mándame el `.c6r` si algo sigue raro.

## v0.17.2
- **Grabador: también el modo cabina.** Con el grabador encendido (Touch Portal → *Cámara* → *Grabador*, o `debug.record = true`), el `.c6r` guarda ahora, en cada fotograma del modo cabina: tus seis ejes (ya suavizados), la posición y el giro que pide el mod, los comandos que manda a DCS, la posición y el giro reales de la cabeza, la velocidad (con el aumento) y la vista; y los sucesos: encendido, la calibración paso a paso, la escala medida, los topes y el apagado. Así se ve exactamente qué hace la cabeza frente a lo que se le pide, sin depender de un vídeo. (Antes el grabador solo veía el motor de la cámara de F11, y el modo cabina va aparte.)
- `dev/grabador/resumen.py` lista los sucesos del modo cabina.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`). El plugin no cambia (v21).
- **Para probar:** en un jugador, enciende el grabador, pulsa *Tomar Cabina* y haz los movimientos que se comportan raro (a ser posible de uno en uno: adelante, atrás, a los lados, arriba, giros…, y luego combinados); apaga el modo y el grabador. Mándame el `Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r` y `Camera6DOF_Hook.log`, y dime en qué momento (más o menos, en segundos desde que encendiste el grabador) notaste cada cosa rara.

## v0.17.1
**Modo cabina: solo en la cabina, con topes.** En la v0.17.0 el paso automático a F11 se disparaba sin motivo: al girar la cabeza, los ojos se mueven un poco (la cabeza gira sobre el cuello) y el mod lo tomaba por un tope; pasaba a F11 con la cámara mirando a cualquier sitio. Como pediste, ahora el modo cabina **se queda siempre en la cabina**: donde DCS ya no deja mover la cabeza (en el A-10C, 1,3 m por delante), la cámara se queda ahí y no deja pasar en esa dirección; las demás siguen libres (hacia atrás, arriba y a los lados no hay tope).
- **Topes más fiables:** solo se buscan mientras mandas mover la cámara (no al girar), por eje del avión y en una ventana de 6 fotogramas, y hacen falta dos seguidas; al encontrar uno se anota en el log («modo cabina: tope en px + a 1,30 m de la cabeza»).
- **Quitado:** el paso a F11 y la vuelta (y la orden `cockpit_out` del motor).
- **Pruebas:** `t_cabina.py` simula también los ojos por delante del cuello (al girar se mueven, como en DCS): el tope de delante, la vuelta inmediata al alejarse y que moverse y girar a la vez no pone topes falsos.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`). El plugin no cambia (v21).
- **Para probar:** *Tomar Cabina*; moverte y girar a la vez por la cabina (sin saltos a F11); ir hacia delante hasta el parabrisas (debe quedarse ahí y dejarte volver atrás en seguida); que cada eje vaya en la dirección correcta. Si algo no va, mándame `Camera6DOF_Hook.log` (líneas «modo cabina») y un vídeo.

## v0.17.0
**Nuevo: modo cabina.** La cámara de la cabina (F1) de tu avión con los seis ejes, como en la órbita libre: por dentro de la cabina, por encima del fuselaje o delante del parabrisas. Donde DCS ya no deja ir más lejos, el mod pasa **solo** a F11 en órbita libre del mismo avión, en el mismo fotograma y con la cámara en el mismo sitio; al volver hacia la cabina, regresa a F1 con la cabeza donde está la cámara. Es lo que encontraron las sondas de la v0.16.3 a la v0.16.9 (gracias por todas las pruebas).
- **Encenderlo:** Touch Portal → *Producción* → **Tomar Cabina** (plugin **v21**: hay que reimportarlo), o un botón del mando en `views.cockpit` (configurador → *Botones* → «Botón Cabina»). Otra pulsación lo apaga y la cabeza vuelve a su sitio. Fuera de F11 los botones del mando no llegan al mod (`cockpit_release`): para encenderlo desde la cabina, Touch Portal.
- **Cómo funciona:** mueve la cabeza con los mismos comandos que usa TrackIR (los seis a la vez). Al encenderlo mide en unos 0,3 s cuánto mueve cada comando en ese avión (la cámara se mueve un poco: es la calibración). **No hace falta tocar `Server.lua`**: el bloque del A-10C II que añadiste para la prueba no se aplicaba y puedes borrarlo.
- **Velocidades:** en la cabina, las de la vista onboard (`chase.onboard_speed`, 5 m/s, y `chase.onboard_turn`, 45°/s, en tu configuración), con el aumento de velocidad, el suavizado y el zoom de siempre; en F11, las de la cámara libre.
- **Quitado:** la sonda de cabina (`Camera6DOF_Cabina.log` ya no se escribe).
- **Pruebas:** `t_cabina.py` prueba el modo con una cabeza simulada como la de DCS (escala del A-10C, retraso de un fotograma, tope 1,3 m por delante): calibración, ejes, paso a F11 sin salto con el avión en vuelo, vuelta a la cabina sin salto y apagado.
- **Para instalar:** doble clic en `Actualizar.cmd` (o copia la carpeta `Scripts`) y **reimporta el plugin de Touch Portal** (`Camera6DOF.tpp`, v21). Para tener el botón en tu página, añade la acción *Producción* con *Tomar Cabina*.
- **Para probar** (en un jugador, con el A-10C II u otro avión):
- *Tomar Cabina* desde la cabina y desde F11; la calibración al empezar (un movimiento pequeño de 0,3 s);
- moverte por la cabina con los seis ejes: que la cámara vaya hacia donde mira y gire bien (izquierda / derecha, arriba / abajo, alabeo);
- ir hacia delante hasta el parabrisas: debe pasar a F11 sin salto (prueba también en vuelo) y seguir en órbita libre; volver hacia atrás: debe volver a la cabina sin salto;
- apagarlo (otra pulsación), y que *Tomar Órbita* / *Libre* / *Onboard* lo apaguen;
- en multijugador, en tu propio avión.
- Mándame `Logs\Camera6DOF_Hook.log` (líneas «modo cabina») y, si algo no va, un vídeo.

## v0.16.9
Sexta sonda de la vista de cabina (F1), para el **modo cabina con transición automática a órbita libre** que propusiste: dentro de la cabina y sus inmediaciones, la cámara se mueve con los seis ejes como en la órbita libre; más allá, el mod pasa solo a F11 (órbita libre) con la cámara en el mismo sitio, y al volver, a la cabina. La quinta sonda vio que con la posición «en bruto» (`PosX/Y/Z`) la cámara sale y rodea el avión pero no gira, y que los giros solo funcionan con los comandos «Normed» (los de TrackIR), que van con sus propias posiciones.
- **Qué prueba ahora** (una vez por misión tras 3 s en la cabina, unos 40 s; en `Logs\Camera6DOF_Cabina.log`):
- P: hasta dónde llegan las posiciones Normed (`PosX/Y/ZNormed`) con valores de 0,5, 1, 2 y 5 y hacia atrás (¿solo los límites de la cabeza, o más?);
- M: los seis Normed a la vez (posición y giro), y M2: un movimiento suave de los seis a la vez;
- T1: el paso de la cabina a F11 con la cámara en el mismo sitio, y T2: la vuelta a la cabina (cuántos fotogramas tarda cada paso y cuánto salta la imagen).
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** en un jugador, entra en la cabina (F1), suelta los mandos y graba hasta «sonda terminada». Dime hasta dónde se mueve la cámara en las fases P (¿sale de la cabina?), si en M2 se mueve y gira a la vez, y si en T1 / T2 el paso a F11 y la vuelta se notan (salto, parpadeo). Mándame el `Camera6DOF_Cabina.log` y el vídeo.

## v0.16.8
Quinta sonda de la vista de cabina (F1). **La cuarta ha conseguido sacar la cámara del avión:** en tu vídeo, en la fase C8 la cámara está 15 m detrás del A-10, viéndolo desde fuera. Hacia atrás también llega a 20 m. Lo que fallaba en O1 y O2 era otra cosa: **mientras llegan giros del head tracker (`…YawNormed / PitchNormed`), DCS ignora la posición** (y durante ~1 s después; por eso varias fases empezaban tarde). Y con la posición sola la cámara mira siempre al frente.
- **Qué prueba ahora** (una vez por misión tras 3 s en la cabina, unos 50 s; en `Logs\Camera6DOF_Cabina.log`): cómo **girar** la cámara cuando está fuera, con la cámara 15 m detrás:
- R1 / R1b: poniendo el giro con `LoSetCameraPosition` (después o antes de la posición);
- R2 / R2b: con `iHeadTrackerYawAdd` / `PitchAdd`;
- R3 / R3b / R3c: con los ejes de vista de DCS (horizontal, vertical, alabeo);
- D: cuánto tarda en volver la posición tras un solo giro `Normed`;
- **O3: un arco por detrás del avión mirándolo** y **O4: una vuelta completa a 20 m mirándolo** (con `LoSetCameraPosition` para el giro).
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** en un jugador, entra en la cabina (F1), suelta los mandos y graba hasta «sonda terminada». Dime en qué fases R la cámara gira estando fuera y si en O3 / O4 da la vuelta mirando al avión. Mándame el `Camera6DOF_Cabina.log` (y el vídeo si puedes).

## v0.16.7
Cuarta sonda de la vista de cabina (F1). La tercera ha medido el head tracker con precisión: `iHeadTrackerPosX` mueve la cabeza **hacia delante**, `PosY` **hacia arriba** y `PosZ` **hacia el lado**, exactamente **1 m por unidad y sin tope hasta 20 m** (hacia delante, arriba y al lado). Los giros: guiñada 178° por unidad, cabeceo 120° y alabeo 90°. Pero en las fases O1 y O2, que querían sacar la cámara 15-20 m **detrás** del avión moviendo a la vez la posición y el giro, la cámara solo giró y no salió de la cabina. Hacia atrás solo se había probado -1 m, que sí funcionó.
- **Qué prueba ahora** (una vez por misión tras 3 s en la cabina, unos 30 s; en `Logs\Camera6DOF_Cabina.log`):
- `PosX` hacia atrás: -2, -5, -10 y -20 m (por si hacia atrás hay un tope);
- combinaciones de 2 s: solo hacia atrás; adelante y al lado; atrás y al lado; posición y giro en los dos órdenes; los tres ejes a la vez, con y sin giros; lo mismo que O1 sin giros y con giros; y hacia atrás mandado una sola vez. Al final de cada una apunta dónde quedó la cámara.
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** en un jugador, entra en la cabina (F1), suelta los mandos y espera a «sonda terminada». Dime en qué fases (N y C1 a C10) la cámara sale de la cabina y mándame el `Camera6DOF_Cabina.log`.

## v0.16.6
- **Arreglado: los textos del mod en pantalla no salían** (el «Camera6DOF vX listo», los avisos y las fases de la sonda de cabina). El mod los mandaba al entorno de la misión de una forma que DCS acepta sin dar error pero que no muestra nada. Ahora van por `a_do_script`, como hacen otros mods; si DCS no los acepta, `Camera6DOF_Hook.log` lo dice una vez («texto en pantalla: …») y, si funcionan, apunta «texto en pantalla: se manda con a_do_script». **En multijugador como cliente** DCS no ejecuta scripts de la misión: ahí seguirá sin haber textos (los logs sí).
- Sonda de cabina: igual que la v0.16.5 (ahora deberías ver cada fase en pantalla).
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** en un jugador, al cargar la misión debe salir «Camera6DOF v0.16.6 listo…»; luego entra en la cabina (F1), suelta los mandos y mira las fases P, O1 y O2 de la sonda. Mándame `Camera6DOF_Cabina.log` y `Camera6DOF_Hook.log`.

## v0.16.5
Tercera sonda de la vista de cabina (F1). La segunda (v0.16.4) ha encontrado el camino: **los comandos del head tracker** (`iHeadTrackerPosX / Y / Z`, los que usan TrackIR y similares) **mueven la cámara de la cabina casi 1 m por unidad**: con 0,7 la cámara salió de la cabina (lo que viste en el vaivén lateral, frontal y vertical). En cambio, poner la cámara directamente solo la gira (no la cambia de sitio), el modo transpose no cambia nada y los comandos `iCommandViewCamera…` no hacen nada en la cabina. Los giros del head tracker (`iHeadTrackerYaw / Pitch / RollNormed`) giran la cabeza hasta unos 110°, 80° y 60°.
- **Qué prueba ahora** (una vez por misión tras 3 s en la cabina, algo menos de un minuto; en `Logs\Camera6DOF_Cabina.log`):
- si DCS guarda un valor del head tracker mandado una sola vez;
- **hasta dónde llega**: `iHeadTrackerPosX / Y / Z` con 0,5, 1, 2, 5 y 20, y hacia dónde mueve cada uno en los ejes del avión;
- cuántos grados gira cada `iHeadTrackerYaw / Pitch / RollNormed` por unidad;
- con lo medido, **la cámara fuera del avión**: 15 m detrás y 3 m arriba mirando al frente (fase O1, 4 s) y un **arco por detrás del avión mirándolo** (fase O2, 8 s). Es un primer ensayo de la órbita libre en cabina.
- Corregido: la segunda sonda leía los ejes del avión al revés (por eso «adelante / arriba / derecha» salían mezclados); ahora como el resto del mod.
- Al terminar deja todos los comandos del head tracker en 0 (la cabeza vuelve a su sitio).
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** entra en la cabina (F1), suelta los mandos y espera a «sonda terminada». **Mira (o graba) las fases P** (¿hasta dónde se aleja la cámara con 5 y con 20?) y **O1 y O2** (¿ves el avión desde fuera, detrás de él, y luego un arco a su alrededor?). Si puedes, prueba también como espectador en la cabina de otro avión en multijugador. Mándame el `Camera6DOF_Cabina.log` y lo que viste.

## v0.16.4
Segunda sonda de la vista de cabina (F1). La primera (v0.16.3) ha dado buenas noticias: **en la cabina el mod sí puede poner la cámara** (`LoSetCameraPosition`) y DCS la deja donde se puso, aunque la posición se quedó a unos 0,25 m (los límites de la cabeza) y el giro no salió como se pedía. También vio que los ejes absolutos de vista de DCS mueven la cabeza dentro de esos límites, y que tu DCS tiene comandos de head tracker (`iHeadTracker*`), de la cámara (`iCommandViewCamera*`) y el **modo transpose** de la cámara de cabina, que pueden quitar esos límites.
- **Qué prueba ahora** (en `Logs\Camera6DOF_Cabina.log`, una vez por misión tras 3 s en la cabina, algo más de un minuto):
- los datos en bruto del avión y de la cámara (los ejes del avión salían girados en la primera sonda);
- poner la cámara con un solo cambio cada vez (0,2 m adelante, arriba, a la derecha; 20° de guiñada, cabeceo y alabeo) para ver qué respeta DCS. En la primera sonda la cámara se ponía con los ejes «en espejo» respecto a los de DCS; puede que por eso no saliera el giro: ahora se respeta;
- 20 m detrás del avión y 2 m adelante, **sin y con el modo transpose** (si con transpose la cámara sale de la cabina, la órbita libre en F1 es posible);
- los comandos del head tracker y de la cámara, uno a uno, y los botones de mover la cámara de cabina, sin y con transpose.
- Al terminar apaga transpose, centra la vista y deja la cabeza donde estaba.
- **Para instalar:** doble clic en `Actualizar.cmd` o copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** igual que la v0.16.3: entra en la cabina (F1), suelta los mandos y espera a «sonda terminada». **Mira la pantalla en las fases B7, B8 y B9** (20 m detrás y 2 m adelante, sin y con transpose) y en las K (botón de mover la cámara hacia atrás): dime si en alguna la cámara sale de la cabina. Mándame el `Camera6DOF_Cabina.log` (y, si puedes, la grabación).

## v0.16.3
Sonda de la vista de cabina (F1), para saber si se puede hacer una **Órbita libre en la cabina** (la cámara llevada con el avión y movida con los seis ejes). No cambia nada de lo que hace el mod en F11; solo prueba cosas en la cabina y lo apunta.
- **Nuevo: `Logs\Camera6DOF_Cabina.log`.** La sonda se pone en marcha **sola, una vez por misión**, cuando llevas 3 s en la cabina de un avión (vista F1, propio o de otro como espectador). Dura menos de un minuto y cada fase sale en pantalla:
- 0: los comandos de vista, cabeza, cámara y zoom que tiene tu DCS, con su número;
- A: 2 s sin tocar nada (dónde está la cabeza respecto al avión);
- B1 / B2 / B3: el mod intenta poner la cámara él mismo: la cabeza 1 m a la derecha, girada 30° a la izquierda y **20 m detrás del avión** (4 s cada una). Esto solo se ve en pantalla: **fíjate si la imagen cambia en cada una**;
- C: cada eje absoluto de vista de DCS (los comandos con «Abs» en el nombre), 3 s de un lado a otro, midiendo cuánto se mueve y gira la cabeza; al final se deja en el centro;
- D: el zoom (campo de visión) al 60 % durante 2 s y vuelta a como estaba.
- Se para si entras en F11 o en la vista de objeto, o si el avión desaparece (lo vuelve a intentar la próxima vez que estés 3 s en la cabina). **No la dejes puesta en un directo**: en la próxima versión se quita o se convierte en el modo cabina.
- **Pruebas:** nueva `t_cabina.py` (arranca solo en la cabina y tras 3 s, todas las fases, mide el giro de un eje simulado, deja los ejes en 0 y el FOV como estaba, una vez por misión, nada en F11).
- **Para instalar:** doble clic en `Actualizar.cmd`, o copia la carpeta `Scripts` (archivo nuevo: `Scripts\Camera6DOF\hook_cabina.lua`). No cambia la configuración ni el plugin.
- **Para probar:**
- una misión en un jugador: entra en la cabina de tu avión (F1), suelta los mandos y espera hasta que salga «sonda terminada» (unos 50 s), mirando la pantalla en las fases B1, B2 y B3 (mejor si lo grabas, Win+Alt+R);
- si puedes, lo mismo en multijugador como espectador en la cabina de otro avión;
- mándame `Logs\Camera6DOF_Cabina.log` de cada una (se escribe a continuación, no se borra) y dime qué viste en B1, B2 y B3.

## v0.16.2
Arreglos de la revisión completa del código (`dev/revision/REVISION-v0.16.1.md`): fallos que se notaban en casos concretos, aviones que desaparecen, pequeños riesgos y un banco de pruebas más parecido a DCS. No hay opciones nuevas ni hay que reimportar el plugin (sigue en la v20).
- **Cámara libre:**
- al volver a F11 desde otra vista (o tras un tirón largo) con un eje aún pulsado, la cámara ya no da un salto;
- con nivelado, el alabeo con el eje responde al momento (antes había un tramo «muerto») y, con seguimiento, el alabeo ya no se pierde;
- mover un eje **despacio** durante un viaje a un marcador corta el viaje (antes solo lo cortaba un empujón fuerte) y la cámara sigue con la velocidad que llevaba;
- el nivelado del cabeceo ya no se invierte con la cámara boca abajo.
- **Vista de avión:**
- guardar una cámara onboard con nivelado o cámara en mano la guarda exactamente como se ve;
- al pasar de Órbita a Onboard (o al revés) la cámara ya no deriva por lo que quedaba del eje anterior;
- **órbita de grupo:** cuando un avión entra o sale de la formación, el centro se desplaza suave (antes podía saltar decenas de metros en un fotograma); un avión que se va un poco no entra y sale de la formación a cada momento.
- **Aviones que desaparecen** (derribados, desconectados, fuera del alcance en multijugador): el seguimiento deja de contar con ellos en el mismo fotograma; con el seguimiento fijo, si el avión vuelve a aparecer con el mismo nombre de unidad (otro despegue, reconexión) se vuelve a seguir; los saltos de posición imposibles (más de 600 m/s) no se toman como velocidad.
- **Pausa:** con el juego en pausa la cámara funciona (ejes, vista de avión, seguimiento sin «adivinar» que el avión se mueve).
- **Zoom:** salir de F11 a mitad de una transición de FOV la para (antes seguía tocando el zoom de la otra vista).
- **Avisos y logs:** las órdenes que el motor rechaza o los errores que da llegan a `Camera6DOF_Hook.log` («respuesta/fallo del motor»; antes se perdían); si el motor no arranca, el aviso en pantalla sale siempre; al empezar otra misión no quedan datos de la anterior (vista de avión, grabador, contadores).
- **Archivos de marcadores:** al guardar, el archivo anterior se aparta (`.c6d_old`) en vez de borrarse y, si algo falla a mitad, se recupera; si solo quedó el temporal (`.c6d_tmp`), se usa.
- **Robustez:** la cámara en mano del avión es estable aunque DCS dé un tirón; nunca se pone una cámara con números no válidos; el reloj del motor se adapta si DCS va a saltos irregulares; al cambiar de mando con la capa de entrada soltada, no se vuelve a quedar con los ejes.
- **Control remoto:** solo se desactiva si `remote.notify_port` coincide con `remote.port` (el log lo dice una vez).
- **Cambio de instancia:** el vigilante (`switch_instance.ps1`) ya no falla con Windows encendido más de 24 días seguidos, y reconoce la ventana activa por su carpeta (`-w`) aunque aún no tenga el puerto abierto.
- **`Actualizar.cmd`:** al quitar la línea antigua de `Export.lua` respeta su codificación (ANSI o UTF-8 con BOM) y sus saltos de línea, y la encuentra aunque use `\` en la ruta; avisa si una instancia nueva tiene el mismo `udp_port` que otra.
- **Pruebas:** el arnés imita ahora a DCS en la lectura atrasada de la cámara, el tiempo de simulación, la pausa, el reloj a saltos de 1 ms (90 fps) y la matriz de los aviones; nueva `t_v0162.py` (reloj de DCS, pausa, avión que desaparece, vuelta a F11 sin salto, viaje cortado con un eje lento, órdenes rechazadas en el log, vigilante); fuera las pasadas de «multijugador» que ya no probaban nada distinto.
- **Para instalar:** doble clic en `Actualizar.cmd`. A mano: copia la carpeta `Scripts` (y `Actualizar.ps1`).
- **Para probar:**
- órbita de grupo con aviones que entran y salen de la formación: el centro debe moverse suave;
- seguimiento fijo de un avión que se estrella y vuelve a despegar con el mismo nombre;
- con nivelado: alabeo con el eje; guardar una cámara onboard nivelada y volver a ella (debe quedar igual);
- un viaje a un marcador cortado moviendo un eje despacio;
- pausar el juego en Órbita, Onboard, Órbita libre y con seguimiento;
- volver a F11 desde F2 o el mapa con un eje pulsado: sin salto.

## v0.16.1
- **Quitado `Scripts\Camera6DOF\export.lua`** (en la v0.16.0 quedaba vacío). **Importante:** si la línea antigua del mod sigue en tu `Saved Games\DCS\Scripts\Export.lua` (`…dofile(lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')`), **quítala**: sin el archivo, `Export.lua` da error en esa línea y no carga los scripts de Export que vengan detrás (SRS, Tacview…). `Actualizar.cmd` la quita solo y borra el archivo.
- **Para instalar:** doble clic en `Actualizar.cmd`. A mano: copia `Scripts`, borra `Scripts\Camera6DOF\export.lua` y `link.lua`, y quita la línea de `Export.lua`.
- Lo demás, igual que la v0.16.0 (el plugin de Touch Portal sigue en la v20).

## v0.16.0
Las dos partes del mod (la que lee los mandos y el motor que mueve la cámara) se hablan ya directamente, sin el canal UDP interno. No cambia lo que ves; hay menos piezas que puedan fallar y menos opciones.
- **Quitado: el canal UDP interno.** Antes el motor escuchaba en `udp_port` (47613) y el hook en `udp_port` + 200 (47813). Ahora se pasan las órdenes en memoria. Desaparecen el aviso «el motor no responde» y el problema de dos instancias con el mismo puerto interno.
- **Touch Portal y el cambio de instancia no cambian.** El control remoto sigue en `udp_port` + 100 (47713 / 47714) y el estado en el 47700; el vigilante de ventanas reconoce cada instancia por ese puerto, como hasta ahora. **No hay que reimportar el plugin** (sigue en la v20) ni tocar `udp_port`: sigue siendo el número que distingue una instancia de otra.
- **Quitadas tres opciones:** `send_hz`, `watchdog` y `apply_mode`. Las órdenes de los ejes van ahora en cada fotograma (antes, `send_hz` veces por segundo) y la cámara se para sola tras 1 s sin órdenes (el valor que tenías). `apply_mode = 'direct'` era para el modo Export. Si siguen en tu `Camera6DOF.lua` el mod las ignora y el configurador las quita al guardar.
- **Nombres:** el motor pasa de `export.lua` a `engine.lua` y su log de `Camera6DOF_Export.log` a **`Camera6DOF_Engine.log`** (el antiguo se queda en `Logs` sin usar: puedes borrarlo). Queda un `export.lua` vacío a propósito: si la línea antigua del mod sigue en tu `Scripts\Export.lua`, no da error ni estorba a otros scripts (SRS, Tacview…).
- **Pruebas:** nueva `t_v016.py` (el mod solo abre el puerto del control remoto, órdenes y avisos por las colas, el `export.lua` vacío, aviso si el motor no arranca). `t_schema.py` ya no compara con la v0.4.2 (cada opción nueva o quitada había que exceptuarla a mano) y a cambio comprueba que el mod y el configurador recortan igual **todas** las opciones. Quitada `t_link.py` (probaba el canal UDP).
- **Para instalar:** doble clic en `Actualizar.cmd`. A mano: copia la carpeta `Scripts` y borra `Scripts\Camera6DOF\link.lua`.
- **Para probar:**
- lo de siempre en las dos instancias: ejes, botones, Libre / Órbita / Órbita libre / Onboard, marcadores;
- Touch Portal: órdenes y estados de las dos instancias, y los colores de los botones;
- el cambio de instancia (botón del mando y botones de instancia de Touch Portal) y que el destino siga a la ventana activa;
- en `Logs\Camera6DOF_Hook.log`, «motor (hook): arrancado»; los mensajes del motor están ahora en `Camera6DOF_Engine.log`.

## v0.15.0
El mod corre ya solo en el hook de DCS: se quita el modo Export y todo lo que hacía falta para él. No cambia nada de lo que ves (si usabas `engine = 'hook'`, que era el valor del paquete), pero el mod queda más pequeño y más fácil de mantener.
- **Quitado: el modo Export.** Fuera la previsión del fotograma siguiente (paso previsto, posición y giro previstos), la corrección de la cámara desde el hook (`hook_camera.lua`) y la sonda (`hook_probe.lua`): unas 740 líneas menos de código. Las opciones `engine`, `hook_camera` y `track.predict` ya no existen: si siguen en tu `Camera6DOF.lua` el mod las ignora y el configurador las quita al guardar.
- **`Scripts\Export.lua` ya no hace falta.** `Actualizar.cmd` quita la línea del mod si la encuentra (guarda una copia de `Export.lua` en `Saved Games\Camera6DOF_copias\<fecha>`; lo demás del archivo no lo toca). Si instalas a mano y la dejas, no pasa nada: no hace nada. El mod tampoco encadena ya con las funciones de otros scripts de Export (SRS, Tacview…): no las toca.
- **Mejorado: viaje entre cámaras onboard con el avión girando.** Al salir hacia otra cámara del avión, el viaje cuenta con el giro que lleva el avión (con el motor en el hook eso se había perdido en la v0.14.0).
- **Mantenimiento.** Sin funciones globales nuevas ni restos del modo Export; los avisos del hook hablan del «motor del mod» en vez de Export («el motor no responde», «el motor del mod no ha arrancado»); el `export.lua` que cargue una instalación antigua desde `Export.lua` ya no abre el log del motor.
- **Pruebas (para montar versiones más deprisa).** Una sola pasada en vez de dos (ya no hay línea base aparte para el hook) y `dev/release.sh` no las repite si ya se pasaron con esos mismos archivos; `--cambios` pasa solo las pruebas a las que afecta lo que se ha tocado. Quitadas 6 pruebas que ya no probaban nada (la previsión, la sonda, la corrección desde el hook, una comparación con la v0.5.1 y una duplicada); las que comparaban la cámara con el avión del fotograma siguiente ahora la comparan con el del mismo fotograma, y toda la línea base está en verde.
- **LEEME:** fuera el consejo de limitar DCS a 50 fps (ya no hace falta) y todo lo del modo Export; al día el nivelado y la cámara en mano en los viajes (v0.14.1).
- **Inglés (provisional, fuera del zip):** en la carpeta `en/` del repositorio, `README.md`, `Update.cmd` y `Camera6DOF-Configurator.html`.
- **Para instalar:** doble clic en `Actualizar.cmd` (copia `Scripts` y quita la línea de `Export.lua`). A mano: copia la carpeta `Scripts`, borra `Scripts\Camera6DOF\hook_camera.lua` y `hook_probe.lua` y, si quieres, quita la línea del mod de `Scripts\Export.lua`. El plugin de Touch Portal no cambia (v20).
- **Para probar:**
- que todo sigue igual que en la v0.14.1: Libre, Órbita, Órbita libre y Onboard, en un jugador y en multijugador, sin saltitos;
- en `Logs\Camera6DOF_Hook.log`, «motor (hook): arrancado» al empezar la misión;
- en onboard, pasar de una cámara del avión a otra mientras el avión vira o alabea: el viaje debe llegar sin tirón;
- con el juego en pausa: como el motor corre en el hook, puede que ahora la cámara se mueva también en pausa (dime qué ves).

## v0.14.1
Arreglos de lo que encontraste probando la v0.14.0 en modo hook.
- **Arreglado: nivelado en los viajes a un marcador de F11.** Desde órbita, órbita libre u onboard (y entre marcadores), con el nivelado encendido, el horizonte iba algo torcido por el camino y al llegar se enderezaba de golpe. Ahora va recto todo el viaje; si la cámara salía torcida, se endereza suave en el primer 30 % del viaje.
- **Arreglado: cámara en mano en los viajes a marcadores y en los saltos de grupo.** Antes se cortaba de golpe al salir y volvía de golpe al llegar. Ahora sigue durante el viaje, y al volver a la cámara libre desde la vista de avión entra suave (`shake.ramp`).
- **Arreglado: cámara en mano onboard con el motor en el hook.** No se movía nada: el soporte necesita el tiempo de simulación y, en el hook, el mod lo sacaba de la previsión, que allí ya no existe. Con `engine = 'export'` sí funcionaba.
- **Nuevo (Touch Portal): estado y evento «órbita libre activa»** (como los de vista F11 / objeto / externa), y la *vista* vale *Órbita libre* mientras está puesta. Así el botón de Órbita libre se puede poner en verde y volver al color normal al cambiar de vista. La órbita normal sigue siendo *vista externa activa*.
- **Para instalar:** copia la carpeta `Scripts` y **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, versión 20). No cambia la configuración.
- **Para probar:**
- con el nivelado, de Órbita, Órbita libre y Onboard a Libre (marcador), y entre marcadores de F11: horizonte recto todo el viaje;
- lo mismo con la cámara en mano: el vaivén sigue durante el viaje, sin cortes;
- la cámara en mano en onboard: ahora debe notarse al tirar o virar fuerte (solo reacciona a la aceleración del avión);
- en Touch Portal, el evento «cuando órbita libre activa pasa a On/Off» en el botón de Órbita libre.

## v0.14.0
El mod pasa a funcionar entero en el hook, y hay una vista nueva: la Órbita libre.
- **Cambiado: el motor del mod corre en el hook** (opción nueva `engine = 'hook'`, la del paquete). Las sondas del 11-11 confirmaron que el hook tiene las mismas funciones que Export (también en multijugador) y que DCS lo llama después de mover los aviones y antes de dibujar. Ahora todo el mod (ejes, vista de avión, marcadores, seguimiento, botones, grabador) se ejecuta ahí, con los aviones del mismo fotograma que se va a dibujar:
- no hay que prever el fotograma siguiente (ni el paso de tiempo ni el giro de los aviones): sin saltitos en onboard, órbita, persecución ni seguimiento, aunque DCS dé pasos de 19 / 21 ms o los aviones de otros jugadores lleguen a saltos por la red;
- las órdenes del mando que el hook manda en un fotograma se aplican en ese mismo fotograma (antes, en el siguiente);
- el entorno Export de DCS ya no hace nada (lo anota en `Camera6DOF_Export.log`); la línea de `Scripts\Export.lua` puede quedarse.
- El log del motor sigue siendo `Logs\Camera6DOF_Export.log` (dice «cargado en el hook»). En `Camera6DOF_Hook.log` sale «motor (hook): arrancado» en cada misión.
- `engine = 'export'` vuelve a lo de la v0.13 (con `hook_camera` si se quiere), por si algo fallara.
- **Nuevo: Órbita libre.** La cámara va con el avión (o, con la órbita de grupo encendida, con el centro del grupo), pero los ejes la mueven libremente en los seis ejes, como en F11: la referencia del movimiento son las coordenadas del avión o del grupo. No mira al avión ni gira con él (con el seguimiento, sí lo mira). Funciona todo lo de la cámara libre: velocidades, boost, nivelado, seguimiento, zoom automático, cámara en mano.
- Se toma con Touch Portal → *Producción* → *Tomar Órbita libre* (avión elegido) o *Vista* → *Órbita libre* (avión que se mira), o con el botón nuevo `views.orbit_free` del mando.
- Desde lejos viaja como la órbita y al llegar queda libre; desde la órbita o el onboard del mismo avión se queda donde está; dos pulsaciones seguidas = corte. La órbita de grupo cambia la referencia del avión al grupo (o al revés) sin mover la cámara.
- **Arreglado (configurador):** los cuadros de los viajes de la vista de avión seguían recortando a 5 y 10 s (la v0.13.3 solo cambió el mod).
- **Para instalar:**
- copia la carpeta `Scripts` (archivo nuevo: `Scripts\Camera6DOF\hook_engine.lua`);
- en tu `Config\Camera6DOF.lua` (de las dos instancias) añade `engine = 'hook',` debajo de `hook_camera`, o copia el del paquete, que es el tuyo con esa línea;
- **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, versión 19: acciones *Tomar Órbita libre* y *Vista → Órbita libre*) y añade los botones que quieras a tu página;
- el configurador nuevo tiene «Dónde corre el mod» y el botón «Órbita libre».
- **Para probar:**
- que todo funcione como antes, en un jugador y en multijugador: Libre con los ejes, marcadores, salto de grupo, seguimiento, Órbita, Onboard (con nivelado y cámara en mano), Touch Portal, cambio de instancia, el grabador;
- entrar en F11 desde la cabina con un botón de Touch Portal (el mod pulsa el comando de F11 desde el hook: es lo único que no pudo probar la sonda);
- en multijugador, onboard y órbita sobre un avión de otro jugador: sin saltitos;
- la Órbita libre: tomarla de lejos y de cerca, moverla con los seis ejes, con la órbita de grupo, el nivelado y la cámara en mano.
- Si algo va mal: pon `engine = 'export'` y mándame `Camera6DOF_Hook.log` y `Camera6DOF_Export.log` (con `engine = 'hook'`, la grabación también sirve).

## v0.13.4
Sonda del hook, para decidir si todo el mod puede pasar al hook (sin Export, sin prever el fotograma siguiente, sin canal entre los dos). No cambia nada de lo que hace el mod: la sonda solo lee y escribe su log.
- **Nuevo: `Logs\Camera6DOF_HookProbe.log`** (se escribe en cada misión):
- A, a los 3 s: todas las funciones de la API de Export que DCS da al hook, lo que devuelven las que usa el mod (cámara, lista de objetos, un avión, tiempo de simulación…) y los permisos de exportación del servidor (`LoIs…ExportAllowed`), además de si es multijugador.
- B, 10 s: fotogramas del hook por segundo, pasos del tiempo de simulación y lo que tarda `LoGetWorldObjects` desde el hook.
- C, en cuanto el hook ponga la cámara (vista de avión con `hook_camera`): qué devuelve `LoGetCameraPosition` en el hook justo después de ponerla y al empezar el fotograma siguiente (400 fotogramas).
- D, al minuto y luego cada 5 min: repetición corta de A, por si el servidor cambia los permisos.
- `Camera6DOF_Export.log` anota al cargar las funciones `Lo*` que tiene Export, para compararlas con las del hook.
- **Para instalar:** copia la carpeta `Scripts` (archivo nuevo: `Scripts\Camera6DOF\hook_probe.lua`). No cambia la configuración ni el plugin.
- **Para probar:** una misión en un solo jugador y otra en el servidor multijugador de siempre. En cada una, deja pasar unos 15 s, pon un rato la onboard o la órbita de un avión (un minuto basta) y sal. Mándame `Logs\Camera6DOF_HookProbe.log` y `Logs\Camera6DOF_Export.log` de cada misión (el log de la sonda se sobrescribe al empezar otra misión: cópialo antes).

## v0.13.3
- **Cambiado: la configuración del paquete es la tuya** (la que mandaste el 10-11), con `hook_camera = true`. Las próximas versiones salen con ella.
- **Arreglado: viajes de la vista de avión más largos.** `view_transition.duration` admitía como mucho 5 s y `duration_long` 10 s: tus 10 y 15 s se recortaban a 5 y 10 sin avisar. Ahora admiten hasta 30 y 60 s (también en el configurador).
- **Arreglado (configurador):** al abrir una configuración, un botón se toma entero. Antes heredaba el `shift` o el `device` del botón por defecto del paquete (por ejemplo, un `sticky` sin shift salía con shift).
- **Para instalar:** copia `Scripts\Camera6DOF\shared.lua` (o la carpeta `Scripts`) y el configurador. Tu `Config\Camera6DOF.lua` es el del paquete: si ya pusiste `hook_camera = true`, no hace falta tocarlo. No cambia el plugin.
- **Para probar:** que el viaje al encender la vista de avión dure 10 s (15 s a 20 km).

## v0.13.2
La cámara colocada por el hook funciona: en tu grabación del 10-11 (20:26), la onboard del mod queda pegada al avión que se dibuja igual que Ctrl der.+F2 (la cámara respecto al avión no se mueve ni 1 mm entre fotogramas). DCS llama al hook después de mover los aviones y antes de dibujar. Ahora se usa en todas las vistas que siguen aviones.
- **Cambiado: cámara colocada por el hook en todas las vistas que siguen aviones** (opción `hook_camera`, nueva; sustituye a `chase.hook_onboard` de la v0.13.1, que se sigue leyendo). Export calcula la cámara como siempre y le dice al hook cómo la ha calculado; el hook la corrige con los aviones de ese fotograma:
- onboard: pegada al avión (como en la v0.13.1);
- persecución y órbita (también la de grupo): la cámara se mueve con lo que el avión se aparta de su posición prevista, así que desaparece el saltito de los pasos de 19 / 21 ms;
- seguimiento en F11: la cámara gira lo que el avión se aparta de su posición prevista. Como el seguimiento apunta con suavidad, aquí casi no cambia nada.
- En la cámara libre sin seguimiento no hay nada que corregir: el saltito que se ve ahí es el propio avión, que DCS dibuja más adelantado en un paso de 21 ms (igual que en la F11 de DCS).
- Export no ve las correcciones del hook: sigue calculando desde la cámara que puso él (si no, la corrección de un fotograma se sumaría al siguiente).
- El log de la sonda se llama ahora `Logs\Camera6DOF_HookCamera.log` (con la corrección en metros) y el archivo del hook `Scripts\Camera6DOF\hook_camera.lua` (el `hook_onboard.lua` de la v0.13.1 se puede borrar).
- **Para instalar:** copia la carpeta `Scripts` y borra `Scripts\Camera6DOF\hook_onboard.lua`. En tu `Config\Camera6DOF.lua` (de las dos instancias) pon `hook_camera = true,` debajo de `cockpit_release` y quita `hook_onboard = true` de la línea `chase`; o márcalo en el configurador («Cámara colocada por el hook», en Dispositivos), que también pasa la opción antigua a la nueva. No cambia el plugin.
- **Para probar:** en multijugador, órbita y persecución sobre un avión de otro jugador cerca (donde antes se veía el saltito) y la onboard otra vez. En `Logs\Camera6DOF_Hook.log` deben salir «camara (hook): empieza: persecucion» y «empieza: onboard». Si algo va peor, pon `hook_camera = false` y mándame la grabación.

## v0.13.1
Saltitos de la cámara onboard en multijugador. Con tu grabación del 10-11 (17:01), en la que alternas Ctrl der.+F2 y la onboard del mod siguiendo a un NF-5A de otro jugador:
- **Lo que pasa.** La vista de objeto de DCS se coloca después de mover los aviones, pegada a la posición del avión de ese fotograma. El mod pone la cámara desde Export, antes, y tiene que adivinar dónde estará el avión. En multijugador no se puede: (1) aun a 50 fps, unos 240 fotogramas de 7.700 avanzan 19 o 21 ms en vez de 20, sin ritmo (a 185 m/s, cada ms son 18 cm); (2) la actitud de un avión de otro jugador llega a saltos con la red (cada 60-80 ms), y en los alabeos rápidos el giro de un fotograma cambia de golpe unos 0,25°. Ningún predictor bajaba de ese temblor.
- **Nuevo (experimental): onboard colocada por el hook** (`chase.hook_onboard`, encendida en el paquete; en el configurador, «Onboard: cámara colocada por el hook»). Export sigue calculando la cámara onboard como siempre (marcadores, ejes, nivelado, cámara en mano), pero se la pasa al hook en los ejes del avión. El hook la pone en cada fotograma con la posición y el giro del avión que lee él, con la API de Export que DCS da también al hook. Si DCS llama al hook después de mover los aviones y antes de dibujar, la cámara queda pegada al avión como en Ctrl der.+F2. Es la prueba que hay que hacer: no sé en qué momento del fotograma llama DCS al hook.
- **Mejorado: paso previsto.** Ahora hay dos formas de preverlo: el ritmo (la de siempre, buena a 90 fps) y «lo que suele venir tras el último paso» (en multijugador, tras uno de 19 ms suele venir uno de 21). Se usa la que más ha acertado en los últimos 200 fotogramas. Con tu grabación, de 344 fallos a 230; con las grabaciones a 90 fps, igual que antes.
- **Para instalar:** copia la carpeta `Scripts` (hay un archivo nuevo, `Scripts\Camera6DOF\hook_onboard.lua`) y añade `hook_onboard = true` en la línea `chase` de tu `Config\Camera6DOF.lua` (de las dos instancias), o copia el del paquete. No cambia el plugin.
- **Para probar:** en multijugador, onboard en un avión de otro jugador. Graba con el grabador alternando la onboard del mod y Ctrl der.+F2, como la otra vez, y mándame la grabación, `Logs\Camera6DOF_Hook.log` y `Logs\Camera6DOF_HookOnboard.log`. En el Hook.log debe salir «onboard (hook): API de Export disponible…». Si la onboard va peor (saltos hacia atrás, temblor nuevo), pon `hook_onboard = false` y dímelo.

## v0.13.0
- **Cambiado: el seguimiento fijo congela el grupo.** Al fijarlo (al encenderlo, o al pulsar LIBRE con él encendido) el grupo se
  queda con los aviones que tiene: un avión que se separa sale y, si vuelve, entra otra vez, pero ya no entra ningún avión nuevo
  aunque pase pegado a la formación (antes entraban y salían grupos solos). ENCUADRE no tiene que ver: solo abre el zoom.
- **Nuevo: corte.** Dos pulsaciones seguidas (en menos de 1 s) de ÓRBITA, ONBOARD o LIBRE llevan la cámara al momento, sin viaje.
- **Cambiado: entrada en ÓRBITA.** La cámara ya no vuela a la vista de detrás: se queda donde la recta desde ella hasta el avión
  corta la esfera de la distancia de persecución, y orbita desde ahí. También al cambiar de avión y al pasar de onboard a órbita.
- **Cambiado: ÓRBITA GRUPO, el mismo movimiento al encenderla y al apagarla.** La cámara sigue en su órbita mientras el punto que
  mira pasa del avión al centro de la formación (o al revés) y la distancia cambia a la nueva, con una curva suave.
- **Arreglado: tirones al empezar las transiciones** a otro avión (órbita u onboard), al encender la vista de avión y al encender
  la órbita de grupo. La primera vez que se pedía la posición prevista de un avión salía la de ahora y la siguiente vez la prevista:
  el viaje calculaba la velocidad del avión con un paso de más (el doble) y salía con un tirón (encendiendo la órbita, la cámara
  llegaba a ir hacia atrás). Ahora esos fotogramas no cuentan, y un avión que entra en la formación lo hace un fotograma después.
- **Arreglado: horizonte torcido con el nivelado.** Con el seguimiento, cada giro para seguir al avión metía un poco de alabeo y el
  nivelado, con el paso limitado, no llegaba a quitarlo (quedaba torcida 1-2 grados, más con aviones que pasan cerca). Ahora el
  alabeo nuevo se quita en el mismo fotograma; lo que haya que enderezar al encenderlo, suave como antes. Los viajes a marcadores
  de F11 llegan ya nivelados.
- **Nuevo: onboard con nivelado.** El giro y el cabeceo con los ejes van con el arriba del mundo (el giro alrededor de la vertical)
  y no con el del avión; la traslación sigue en los ejes de la cámara en el avión.
- **Para instalar:** `Actualizar.cmd`. Touch Portal y la configuración no cambian.
- **Para probar:** seguimiento fijo con un avión que pasa por la formación (no entra) y uno que se separa y vuelve; doble pulsación
  de ÓRBITA / ONBOARD / LIBRE; entrar en ÓRBITA desde distintos sitios (se queda en tu lado del avión); encender y apagar ÓRBITA GRUPO;
  transiciones entre aviones (sin tirón al empezar); LIBRE con nivelado y seguimiento (horizonte recto); onboard con nivelado
  moviendo el giro y el cabeceo.

## v0.12.2
- **Cambiado: en la cámara libre, el avión elegido se toma al pulsar LIBRE.** Antes, con el seguimiento fijo encendido, elegir otro
  avión con las flechas cambiaba en el acto el objetivo del seguimiento y la cámara giraba hacia él. Ahora las flechas solo eligen
  y el objetivo cambia al pulsar LIBRE (como ÓRBITA y ONBOARD en sus vistas). Al encender el seguimiento fijo, el objetivo sigue
  siendo el avión elegido.
- **Para instalar:** `Actualizar.cmd`. Touch Portal y la configuración no cambian.
- **Para probar:** en F11 con seguimiento (y seguimiento fijo), elegir otro avión: la cámara no se mueve; LIBRE: pasa a seguirlo.

## v0.12.1
- **Touch Portal: las flechas muestran a cuál pasarían y los botones del centro, lo elegido.** ◀ muestra el anterior de la lista y
  ▶ el siguiente, cada uno con su posición (`YILDIZ-2` / `[2/7]`); ÓRBITA, ONBOARD y LIBRE muestran debajo el avión, la vista onboard
  o el marcador elegido con su posición. Plugin v18 (estados nuevos del anterior y el siguiente de cada lista) y página actualizada.
- **Para instalar:** `Actualizar.cmd` y, en Touch Portal, reimporta `TouchPortal\Camera6DOF.tpp` (plugin v18) y después la página
  `TouchPortal\Camera6DOF-Airshow.tpz2`. La configuración no cambia.
- **Para probar:** con las flechas, que el texto de ◀ y ▶ sea el que pasa a mostrar el botón del centro al pulsarlas.

## v0.12.0
- **Nuevo: elegir y tomar (modo de producción para Touch Portal).** Los botones anterior / siguiente ya no mueven la cámara: solo
  **eligen**, y los del centro **toman** lo elegido:
  - *Avión* ◀ ▶ elige el avión (todos los de la misión, en orden de sus nombres: YILDIZ-1, YILDIZ-2…; al empezar, el que está en cámara).
  - *Vista onboard* ◀ ▶ elige la cámara onboard del tipo del avión elegido (*sin vistas* si no tiene ninguna).
  - *Marcador* ◀ ▶ elige el marcador de F11.
  - **Órbita** pone la persecución en el avión elegido; **Onboard**, la vista onboard en el avión elegido y en la cámara elegida (si
    el tipo no tiene cámaras, la de por defecto, para que puedas colocar y guardar las primeras); **Libre** apaga la vista de avión y
    viaja al marcador elegido y, con el seguimiento encendido, el objetivo pasa a ser el avión elegido. Si no estás en F11, entran antes.
  - Los botones muestran lo elegido y debajo su posición (`YILDIZ-3` / `[3/7]`). Al guardar, borrar o ir a un marcador o a una cámara
    onboard, lo elegido pasa a ser ese.
- **Nuevo: «en cámara».** El botón grande de cada instancia muestra lo que está en cámara: el avión de la vista de avión (con la
  órbita de grupo, los números de su formación: `1-2-3-4`), el grupo seguido en F11 (`1-2`) o, sin seguimiento, el avión al que mira
  la cámara.
- **Cambiado: el seguimiento fijo sigue al avión elegido y a su grupo.** Al encenderlo, y cada vez que eliges otro avión con él
  encendido, el objetivo pasa a ser el elegido. Si la formación se separa en 1-2 y 3-4, cada instancia puede seguir a una parte.
- **Botones del mando:** con la opción nueva `views.buttons = 'select'` (la del paquete) hacen lo mismo que Touch Portal: F2 = Órbita,
  Ctrl der.+F2 = Onboard, F11 = Libre, avión y marcador siguiente / anterior eligen (guardar y borrar, como siempre). Con `'direct'`
  vuelven a lo de antes. Está en el configurador (*Botones → Vistas y cambio de avión*).
- **Touch Portal:** plugin v17, con la acción nueva *Producción* (elegir y tomar) y los estados de lo elegido y de lo que está en
  cámara. La página *Camera6DOF Airshow* está actualizada con todo esto: las flechas eligen, los botones del centro toman, el botón de
  cada instancia muestra lo que está en cámara, y los botones de la instancia 2 que leían datos de la instancia 1 ya leen los suyos.
- **Para instalar:** `Actualizar.cmd`; añade `buttons = 'select',` a la línea `views` de tu `Config\Camera6DOF.lua` (sin ella los
  botones del mando siguen como antes). En Touch Portal, reimporta `TouchPortal\Camera6DOF.tpp` (plugin v17) y después la página
  `TouchPortal\Camera6DOF-Airshow.tpz2`.
- **Para probar:** elegir avión, vista y marcador sin que se mueva la cámara; Órbita / Onboard / Libre en cada instancia; el
  seguimiento fijo con una formación separada (1-2 en una instancia, 3-4 en la otra); y el texto «en cámara» de los botones grandes.

## v0.11.9
- **Arreglado: tirón de giro al empezar el seguimiento en F11.** Era el mismo fallo que se arregló en la vista de avión en la v0.11.6: el
  giro de arranque calculaba a dónde mirar con la posición del avión de un fotograma después. Ahora sale con el giro que llevaba la
  cámara y el de la línea de vista al avión, sin tirón aunque el avión pase cerca.
- **Mejorado: la órbita de grupo se abre si la formación crece.** Si se une un avión o la formación se abre más que cuando encendiste
  la órbita, la cámara se aleja, suave, lo que haga falta para que quepa. Si se cierra no se acerca sola (el zoom es tuyo). De paso,
  arreglado un saltito de unos 2 m del centro del grupo que podía salir una vez por segundo.
- **Limpieza:** se quitan las opciones `chase.predict` y `chase.stabilize`: la vista de avión va siempre rígida con el avión y con su
  posición del fotograma siguiente (si las tienes en tu configuración, el mod las ignora y lo avisa en el log). La parte de la vista
  de avión que se ejecuta en cada fotograma está ahora repartida en piezas (punto que se sigue, ejes, persecución, onboard, viaje,
  nivelado, soporte): no cambia lo que ves, pero será más fácil de arreglar.
- **Grabador:**
  - Las aeronaves que ya se estaban grabando se graban en cada fotograma, las lea el mod o no. Antes, las que el mod solo veía de
    vez en cuando llegaban a saltos a la reproducción (los compañeros de formación en la órbita de grupo, por ejemplo).
  - **Se borran solas las grabaciones antiguas:** al empezar una grabación quedan como mucho `debug.record_keep` en `Logs` (10 en el
    paquete, contando la nueva). Opción nueva en el configurador, junto a las del grabador.
- **Para instalar:** `Actualizar.cmd`. Si quieres otro número de grabaciones, añade `record_keep = 10` a la línea `debug` de tu
  `Config\Camera6DOF.lua` (sin ella se guardan 10). Touch Portal no cambia.
- **Para probar:** seguimiento en F11 de un avión que pase cerca (arranque sin tirón) y órbita de grupo en una formación que se abre.

## v0.11.8
- **Arreglado: mover el giro o el cabeceo durante un viaje de la vista de avión lo rompía.** En la v0.11.7, tocar los ejes en mitad de
  un viaje (en tu grabación, al pasar al avión siguiente en onboard, a los 138 s) dejaba la cámara clavada donde iba el viaje, a
  un kilómetro del avión, y luego se iba con él. Ahora los ejes no cortan el viaje: mueven la cámara de destino y el viaje sigue
  hasta ella (en persecución ya era así).
- **Confirmado lo de la frecuencia:** con DCS a 50 fps, en tu grabación todos los pasos de simulación son de 20 ms y solo hay 6
  fallos de previsión en 145 s (los de los tirones del propio DCS), frente a uno cada uno o dos segundos a 90 fps. Lo he añadido
  como consejo en el LEEME (vista de avión): 50 fps (o 100), mejor sin VSync.
- **Para instalar:** `Actualizar.cmd`. Touch Portal y la configuración no cambian.
- **Para probar:** en onboard y en persecución, mueve el giro y el cabeceo en mitad de un viaje (al avión siguiente, a otra cámara
  del avión, al entrar en onboard): el viaje debe seguir y acabar en el avión con el encuadre que hayas movido.

## v0.11.7
- **Arreglado: los viajes entre las cámaras del avión (onboard).**
  - **El salto:** si acababas de mover el mando, la cola de su suavizado contaba como «el usuario está moviendo la cámara» y cortaba
    el viaje nada más empezar: la cámara saltaba a la cámara siguiente (en tu grabación, a los 29 s). Ahora solo lo corta mover el
    mando de verdad, y si lo haces, la cámara se queda donde iba el viaje y la mueves desde ahí, sin salto.
  - **La curva:** el viaje iba en los ejes del mundo y, como el avión gira mientras tanto, respecto al avión hacía una curva. Ahora
    va en los ejes del avión: en línea recta de una cámara a otra.
  - **La velocidad de salida:** el viaje salía con 16 m/s de más respecto al avión cuando arrancaba en un fotograma de 12 ms (la
    velocidad de la cámara y la del avión se medían en fotogramas distintos). Ahora sale con la que llevaba respecto al avión (si
    estaba quieta en él, desde cero y acelerando suave). Lo de medir en los mismos fotogramas vale también para los viajes de la
    persecución.
- **Nuevo: cámara en mano en la vista onboard.** En onboard, la cámara en mano ya no es el vaivén de siempre: la cámara va en un
  soporte que cede con la aceleración del avión y rebota. Solo gira y cabecea (no se desplaza): con más g (un tirón, un looping,
  turbulencia) cabecea hacia abajo, con la aceleración lateral gira a los lados, y en un viraje mantenido se queda algo caída y
  quieta. Opciones nuevas (configurador → *Botones* → «Cámara en mano»): `shake.onboard_gain` (grados por g, 0,6),
  `shake.onboard_frequency` (rigidez del soporte, 2,5 Hz) y `shake.onboard_damping` (rebote, 0,3; 1 = sin rebote).
- **Lo que me preguntabas de la frecuencia:** lo he medido en tus seis últimas grabaciones. DCS no va a 60 Hz sino a unos **90 Hz**,
  y no exactos: entre 89,87 y 90,00 Hz según el momento. El tiempo de simulación sigue al reloj real exactamente, pero en
  milisegundos enteros, así que cada fotograma avanza 11 o 12 ms (el de 12, más o menos uno de cada nueve). El mod no tiene una
  frecuencia propia: se ejecuta en cada fotograma de DCS. Lo que no puede saber es si el fotograma que viene será de 11 o de 12 ms,
  porque depende de cuánto dure ese fotograma, y eso aún no ha pasado. Ni el reloj del sistema ni el de antes de cada fotograma lo
  prevén mejor. De ahí salen los saltitos sueltos (uno de cada 100–200 fotogramas). Una prueba que podría quitarlos sin tocar el
  mod: limitar DCS a 100 fps (o a 50) sin VSync, para que todos los fotogramas duren 10 ms (o 20) y todos los pasos sean iguales.
  Si lo pruebas, mándame una grabación y lo compruebo. Lo dejo apuntado como pendiente.
- **Para instalar:** `Actualizar.cmd`, y en tu `Config\Camera6DOF.lua` añade a la línea `shake` `onboard_gain = 0.6,
  onboard_frequency = 2.5, onboard_damping = 0.3` (o guarda la configuración con el configurador nuevo). Touch Portal no cambia.
- **Para probar:** en onboard, cambia de cámara con «marcador siguiente / anterior» justo después de mover el mando (no debe saltar)
  y fíjate en que el viaje vaya recto y salga suave. Enciende la cámara en mano en onboard en un avión que haga maniobras.

## v0.11.6
- **Arreglado: la transición entre persecución y órbita de grupo daba un tirón.** Al encender o apagar la órbita, la cámara salía
  disparada (en tu grabación, a unos 3.600 m/s durante un instante) y daba una vuelta antes de llegar: la velocidad del punto al que
  viaja se medía entre el avión y el centro del grupo, que están a decenas de metros. Ahora el viaje de 5 s sale con la velocidad y el
  giro que llevaba la cámara y llega suave, en los dos sentidos. De paso, el primer fotograma de cualquier viaje de la vista de avión
  ya no gira de golpe (se calculaba a dónde mirar con la posición del avión de un fotograma después).
- **Arreglado: la cámara onboard temblaba.** La orientación del avión que da DCS avanza a saltos desiguales (y algún fotograma no
  cambia). El mod llevaba el último salto al fotograma siguiente, y eso triplicaba esos saltos. Ahora la orientación pasa por un
  filtro que sigue los giros sin retraso y suaviza los saltos: con tus dos últimas grabaciones el temblor de la cámara baja a la quinta o sexta
  parte (por debajo del de los propios datos de DCS), y la cámara sigue pegada al avión (a menos de 0,2°).
- Queda una cosa que no se puede quitar del todo: alguna vez (menos de una por segundo) DCS avanza la simulación 1 ms más o menos de
  lo previsto y el avión da un saltito de unos 15 cm en un fotograma. Se nota más cuanto más cerca está la cámara.
- **Para instalar:** `Actualizar.cmd`. Touch Portal y la configuración no cambian.
- **Para probar:** enciende y apaga la órbita de grupo en una persecución (debe ir suave en los dos sentidos) y mira la vista onboard en
  varias cámaras del avión, sobre todo las cercanas. Si sigue temblando, dime si tiembla el avión o el fondo, y mándame una grabación.

## v0.11.5
- **Nuevo: órbita de grupo.** La persecución orbita alrededor del **centro de la formación** del avión que sigues, en vez de alrededor
  del avión. En Touch Portal: acción *Cámara* → **Órbita de grupo** × Alternar / Encender / Apagar (y su estado *órbita de grupo*, con su
  color y su evento, para el botón).
  - La formación es la misma que la del seguimiento y el salto de grupo: los aviones a menos de `track.radius` metros (150) unos de otros,
    en cadena, aunque cada piloto sea su propio grupo (multijugador).
  - Al encenderla, la cámara viaja (5 s) hasta la distancia en que cabe la formación (2,5 veces su radio + 30 m); luego la cambias con el
    eje de adelante, y el giro y el cabeceo orbitan como siempre, en los ejes de rumbo del avión que sigues.
  - Si un avión entra o sale de la formación, el centro se mueve suave, sin saltos.
  - Sin vista de avión la enciende (desde fuera de F11 entra antes); desde onboard pasa a persecución. Al apagarla vuelves a orbitar
    el avión a la distancia de antes. Se queda puesta para la próxima persecución; siguiente / anterior / líder siguen cambiando de avión.
- **Para instalar:** `Actualizar.cmd` y **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, v16). La configuración no cambia.
- **Para probar:** en un airshow, persecución de un avión de la formación y pulsa *Órbita de grupo*: la cámara se aleja hasta que cabe
  toda la formación y orbita alrededor de su centro; prueba el giro y el zoom, cambia de avión con siguiente / anterior y apágala.

## v0.11.4
- **Arreglado: el nivelado no hacía nada en la vista onboard.** El nivelado solo estaba en la cámara libre, y en la vista de avión la
  cámara la lleva otra parte del mod. Ahora, en onboard, con **nivelar con el horizonte** la cámara sigue clavada en su sitio del avión,
  pero con el horizonte recto aunque el avión alabee (y sin cabeceo si tienes `level.pitch`). Entra y sale suavizado (`level.smoothing`)
  y se apaga con el mismo botón.
- En persecución no cambia nada: la cámara ya va con el horizonte recto.
- Si guardas una cámara del avión con el nivelado puesto, se guarda tal como la ves.
- **Para instalar:** `Actualizar.cmd`. Touch Portal y la configuración no cambian.
- **Para probar:** onboard en un avión que vire o alabee, pulsa nivelar (botón o Touch Portal): el horizonte debe quedarse recto y la
  cámara seguir en el mismo sitio del avión; vuelve a pulsar y la cámara debe volver a girar con el avión.

## v0.11.3
- **Arreglado: la cámara onboard se desplazaba al girar el avión.** El mod sacaba los ejes del avión de su rumbo, cabeceo y alabeo
  (`Heading / Pitch / Bank`), pero DCS no da ahí la actitud del avión: el rumbo es el de la velocidad y el cabeceo lleva sumado el
  ángulo de ataque en vertical. En vuelo recto coincide con el avión, pero al virar se aparta del morro (unos 4° con 40° de alabeo y 9°
  con 60°): la cámara se iba hacia un lado y giraba. Ahora los ejes salen de la matriz de orientación del avión, que DCS da con un
  dato mal (se reconstruye con los otros) y pone al día en cada fotograma. En tu grabación, la cámara se queda a menos de 2 cm de su
  sitio en todo el viraje (antes, hasta 40 cm de lado y 4° de giro).
- También cambia, un poco, lo que hace «detrás del avión» en la vista de persecución: ahora es detrás del morro y no de la trayectoria.
- Los marcadores del avión que hayas guardado con el mod siguen valiendo (se guardaron en vuelo recto, donde los dos ejes coinciden).
- **Para instalar:** `Actualizar.cmd` (o copia `Scripts\Camera6DOF` como siempre). Touch Portal y la configuración no cambian.
- **Para probar:** vista onboard en un avión que haga virajes fuertes y alabeos: la cámara debe ir clavada al avión. Si notas algo raro,
  mándame una grabación.

## v0.11.2
- **Nuevo: `Actualizar.cmd`** (en la raíz del zip) para instalar o actualizar el mod con un doble clic, mejor con DCS cerrado:
  - busca tus carpetas de DCS en Saved Games, te enseña la versión de cada una y te deja instalar en todas o elegir;
  - copia `Scripts` una sola vez si las instancias la comparten por *junction* (como las tuyas);
  - guarda antes una copia de lo que había (`Saved Games\Camera6DOF_copias\<fecha>`) y quita los archivos del mod que ya no se usan
    (por ejemplo `transition.lua` y `bm_nav.lua`); los hooks de otros mods no los toca;
  - añade la línea del mod a `Export.lua` si falta, **no toca tu `Camera6DOF.lua`** (si no hay, copia el del paquete) y avisa si hay que
    reimportar el plugin de Touch Portal;
  - deja un registro en `%TEMP%\Camera6DOF_Actualizar.log`.
- El mod no cambia respecto a la v0.11.1.
- **Para instalar:** descomprime el zip y haz doble clic en `Actualizar.cmd`.
- **Para probar:** que encuentre `DCS` y `DCS.instancia1`, que diga que comparten `Scripts`, que quite `transition.lua` y `bm_nav.lua`, y
  que al arrancar DCS salga «Camera6DOF v0.11.2 listo» en las dos instancias. Si algo no cuadra, mándame el registro.

## v0.11.1
**Mejoras pequeñas por dentro** (no cambia nada de lo que ves):
- **Fuera las órdenes antiguas.** Export ya no acepta las órdenes de marcador y de vista de avión del formato de antes del paso 4
  (`Camera6DOF_Chase` desaparece y `Camera6DOF_BM` solo avisa de la vista): todo va por los botones (`Camera6DOF_Btn`). Las grabaciones
  anteriores se siguen reproduciendo: la herramienta de reproducción pasa sus órdenes al formato de ahora.
- **Nombres:** lo que aún se llamaba «F2» sin tener que ver con ella (avión siguiente desde fuera de F11) se llama ahora por lo que es.
- **`freecam.lua`:** la función que mueve la cámara en cada fotograma tenía 43 de las 60 variables que admite Lua 5.1; con el objetivo
  para Touch Portal, el zoom automático y la cámara en mano en funciones aparte se queda en 39, con margen para lo que venga.
- Quitado el código que pulsaba comandos de vista de DCS desde los marcadores (ya no se usaba: el único comando que pulsa el mod, entrar en F11, lo pulsan los botones).
- **Touch Portal no cambia.** No he renombrado «Externa / Objeto» a «Persecución / Onboard» en el estado de la vista: tus botones
  usan esos valores en sus eventos y dejarían de funcionar hasta que los cambiaras uno a uno.
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin no cambian.
- **Para probar:** lo mismo que la v0.11.0 (todos los botones de Touch Portal y del mando, desde la cabina y desde F11).

## v0.11.0
**Paso 4 del plan: el hook pasa a ser solo el mensajero.** Hasta ahora el hook (la parte del mod que lee los mandos) decidía qué hacía
cada botón de vista o de marcador según la vista, y la vista de avión era un interruptor del hook que se tenía que sincronizar con
Export. Ahora el hook solo dice qué botón se ha pulsado y Export, que es quien mueve la cámara, decide:
- **Los botones** (F2 / onboard / F11, avión siguiente / anterior, líder del grupo, vista de avión, marcadores, ir a marcador N) van a
  Export, que sabe en qué vista está la cámara y si la vista de avión está encendida. Si hay que entrar en F11, Export pulsa F11 y hace
  lo que toca al llegar (encender la vista de avión, saltar al marcador N); si en 3 s no se entra en F11, lo cancela.
- **La vista de avión la lleva solo Export.** Antes el hook tenía su propio «encendida / apagada» y Export le avisaba cuando la apagaba
  él (un marcador, un salto de grupo, salir de F11); ya no hay dos estados que se puedan descuadrar.
- En el hook queda lo que solo puede hacer él: leer los mandos, saber la vista de DCS (la pila de entrada), el zoom y el zoom automático
  (el campo de visión solo se puede cambiar desde el hook), el control remoto de Touch Portal y el cambio de instancia.
- **No cambia nada de lo que ves**: los botones hacen lo mismo que en la v0.10.0. Las grabaciones anteriores se siguen reproduciendo.
- **Para instalar:** copia la carpeta `Scripts` entera (hay un archivo nuevo, `Scripts\Camera6DOF\control.lua`). La configuración y el
  plugin de Touch Portal no cambian.
- **Para probar:** todos los botones de Touch Portal desde la cabina y desde F11 (F2, ONBOARD, F11, avión siguiente / anterior,
  marcadores, «Centro Airshow», vista de avión), y los del mando.

## v0.10.0
**Limpieza: el mod ya solo actúa en la cámara libre (F11).** Desde la v0.9.0 la vista de avión del mod (persecución y onboard)
sustituye a la F2 y a la vista de objeto de DCS, así que he quitado todo lo que quedaba para esas vistas:
- **Las vistas de DCS son de DCS.** En la cabina, la F2, la vista de objeto (Ctrl der.+F2) y el mapa (F10) el mod no mueve la cámara ni
  el zoom, no hace transiciones al entrar o salir y no pulsa comandos de DCS. Si entras en ellas con las teclas de DCS, funcionan como
  en DCS sin el mod. El único comando de DCS que pulsa el mod es el de entrar en F11.
- **Fuera:** las transiciones suaves entre F2, Ctrl der.+F2 y F11 (y la vuelta a la F11 de antes), «ir a marcador N» con transición
  desde F2, el cambio de avión pulsando F2 en bucle, los marcadores nativos de la vista de objeto, el seguimiento y el nivelado en la
  vista de objeto y la detección de la F2 y del mapa.
- **Opciones quitadas** (si siguen en tu archivo, el mod las ignora y el configurador las quita al guardar): `active_layers`,
  `external_views`, `external_min_distance`, `level.in_object`, `track.in_object`, `bookmarks.native_gap`, `views.aircraft_gap`,
  `views.aircraft_max`, `view_transition.look_origin` y `view_transition.track_origin`. De `views.codes` solo queda `free`.
  `view_transition` (`duration`, `duration_long`, `max_distance`) sigue: es el viaje al encender la vista de avión o cambiar de avión.
- **`cockpit_release` (lo tienes activado):** ahora suelta los mandos a DCS en cualquier vista fuera de F11 (antes, solo en la cabina).
  Touch Portal sigue funcionando en todas: sus botones de F2, onboard e ir a marcador entran en F11.
- **Touch Portal:** el estado de la vista da la vista de avión como la de su botón: persecución = *vista externa activa* (botón F2),
  onboard = *vista de objeto activa*, F11 sin vista de avión = *vista F11 activa*. Así los botones F2 / ONBOARD / F11 se iluminan con la
  vista de avión. El plugin no cambia.
- Por dentro: unas 1100 líneas menos (`transition.lua` y `bm_nav.lua` desaparecen) y órdenes más cortas entre el hook y Export. Las
  grabaciones anteriores se siguen pudiendo reproducir.
- **Para instalar:** copia la carpeta `Scripts` **entera** (borra antes `Scripts\Camera6DOF\transition.lua` y `bm_nav.lua` si quieres;
  ya no se usan) y `Config\Camera6DOF.lua` (te mando tu configuración actualizada: solo quita las opciones que ya no existen). El
  plugin de Touch Portal no cambia.
- **Para probar:** F11 con los ejes, marcadores, seguimiento, salto de grupo; los botones F2 / ONBOARD / F11 / avión siguiente de Touch
  Portal desde la cabina y desde F11; que en la cabina y en la F2 de DCS los mandos sean de DCS; «Centro Airshow».

## v0.9.6
- **Corregido: el botón «Centro Airshow» (ir a marcador N) no funcionaba desde la vista de avión.** En tu grabación se ve que al
  pulsarlo se apagaba la vista de avión pero la orden de ir al marcador nunca llegaba: el botón manda «F11» y justo después «ir a
  marcador N», y el mod tomaba los dos como cambios de vista seguidos e ignoraba el segundo (regla de los 0,35 s). Antes no pasaba
  porque desde la F2 de DCS el primero sí era un cambio de vista de verdad. Ahora, en F11, el botón de F11 e «ir a marcador N» no
  cuentan como cambio de vista. Además, desde la vista de avión (persecución **y** onboard) «ir a marcador N» es siempre el marcador
  de **F11**: apaga la vista de avión y la cámara viaja al marcador desde donde esté (en onboard iba a la cámara N del avión).
- **Corregido: en onboard, los textos de los botones de marcador siguiente / anterior** de Touch Portal mostraban los marcadores de
  F11 (o nada); ahora muestran las cámaras del avión que vas a ver (nombre y «2/3»).
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** desde persecución y desde onboard, el botón «Centro Airshow»: debe apagar la vista de avión y llevarte al marcador
  de F11. En onboard, los textos de los botones de marcador siguiente / anterior. Si «Centro Airshow» sigue sin ir, mándame
  `Logs\Camera6DOF_Hook.log` (ahí se ve si la orden llega).

## v0.9.5
- **Corregido: la cámara onboard no iba fija en el avión (y el «detrás» de la persecución salía girado).** Con tu grabación he
  encontrado la causa: la orientación del avión que da DCS en `PositionAsMatrix` no vale (su tercera componente repite la segunda y su
  eje «adelante» no apunta hacia donde vuela el avión: coincide con la dirección del vuelo en un 25 %, frente al 99,5 % de
  `Heading / Pitch / Bank`). El mod la usaba para los ejes del avión; ahora usa rumbo, cabeceo y alabeo. En el arnés de pruebas la
  matriz era correcta y por eso no salía. Ahora las pruebas usan una matriz rota como la de DCS: con la v0.9.4 la cámara se iba a
  kilómetros; con la v0.9.5 se aparta menos de 2 cm del sitio aunque el avión gire y alabee.
- **El giro del avión se prevé aunque DCS lo dé a saltos:** DCS pone al día el rumbo / cabeceo / alabeo uno de cada dos fotogramas
  (la posición, en todos). La cámara onboard mide el giro entre dos cambios y lo lleva hasta el fotograma en que se dibuja.
- **Botones F2 / onboard sin mirar a ningún avión** (por ejemplo después de ir a un marcador de F11): antes no hacían nada (se encendía
  y se apagaba en el mismo fotograma, lo vi en tu grabación entre los 23 y los 34 s); ahora vuelven al **último avión elegido**.
- **Importante sobre tus cámaras guardadas:** las cámaras onboard que hayas **guardado con el mod** (en la vista de objeto con
  versiones anteriores, o con la v0.9.3 / v0.9.4) se calcularon con esa orientación rota: puede que salgan descolocadas. Las que
  guardaste con DCS van bien. Si alguna sale mal, colócala con los ejes y guárdala de nuevo (y borra la mala).
- Los saltitos sueltos de unos 8–11 cm que quedan (vista de avión y onboard) son los fotogramas en que DCS da el paso de 12 ms uno
  antes o después; he comprobado con tu grabación que antes de cada fotograma DCS todavía no sabe el paso que viene, así que no se
  pueden quitar.
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** onboard con el avión haciendo acrobacias (alabeos, looping): la cámara no debe moverse respecto al avión.
  Persecución: la cámara debe quedar detrás del avión. Y los botones F2 / onboard justo después de ir a un marcador de F11.

## v0.9.4
**La vista de avión pasa a tener dos modos separados**, como me pediste:
- **Persecución** (botón F2 de Touch Portal / del mod): detrás del avión, orbitando con los ejes. Aquí «marcador siguiente / anterior»
  ya **no** cambian a las cámaras del avión: funcionan como en F11 y te llevan al marcador de F11 (y apagan la vista de avión).
- **Onboard** (botón de la vista de objeto, Ctrl der.+F2): **cámaras fijas en el avión** tipo GoPro, en tus marcadores de ese tipo de
  avión (los de la vista de objeto de DCS). Entra siempre en **la última cámara que usaste en ese avión**; «marcador siguiente /
  anterior» cambian de cámara, «guardar» guarda la actual.
- **Corregido: la cámara onboard no se quedaba fija en el avión.** Ahora va en los ejes del avión con su posición **y su giro**
  previstos para el fotograma siguiente: en la prueba, con el avión girando y alabeando ±60°, la cámara se aparta menos de 2 cm y
  0,06° de su sitio (sin prever el giro eran 59 cm y 1,6°). Además, en la v0.9.3 cualquier movimiento de los ejes (aunque fuera
  pequeño) la sacaba del marcador y la devolvía a la persecución.
- **Los ejes mueven la cámara onboard respecto al avión**: adelante / derecha / arriba en los ejes de la propia cámara y sus giros,
  con dos opciones nuevas: `chase.onboard_speed` (5 m/s a fondo) y `chase.onboard_turn` (45°/s). Para quedarte una cámara, guárdala.
- **Para instalar:** copia la carpeta `Scripts` y el `Camera6DOF.lua` que te mando (o añade `onboard_speed = 5, onboard_turn = 45` a
  la línea `chase` del tuyo, en las dos instancias). El plugin de Touch Portal no cambia (tus botones F2 y Objeto ya hacen esto).
- **Para probar:** onboard en un avión haciendo acrobacias (la cámara no debe moverse respecto al avión); cambiar de cámara; moverla
  con los ejes y guardarla; pasar a otro avión y volver (debe salir la última cámara usada en cada uno); en persecución, marcador
  siguiente (va al de F11).

## v0.9.3
Fin del paso 3 del plan (modelo de movimiento único) y la **vista junto al avión**.
- **Marcadores del avión en la vista de avión** (lo que me dijiste: la vista de objeto, Ctrl der.+F2, con los marcadores de cada
  avión). Con la vista de avión encendida, guardar / siguiente / anterior / borrar / ir a marcador N usan los marcadores del **tipo de
  avión seguido**, en los **mismos archivos** que la vista de objeto de DCS (`Config\View\Bookmarks\CameraObject\<tipo>.lua`): los
  que ya tenías guardados valen tal cual. La cámara viaja al marcador (`bookmarks.duration`, saliendo con la velocidad que llevaba) y
  se queda pegada al avión en sus ejes, con su alabeo, como en la vista de objeto de DCS, y sin vibración (posición prevista). Al
  cambiar de avión se queda en el mismo marcador sobre el avión nuevo. Si mueves los ejes, vuelve a la vista de persecución desde
  donde está. Para los marcadores de F11, apaga antes la vista de avión. Antes, un marcador apagaba la vista de avión.
- **Transiciones entre vistas de DCS con el modelo de movimiento** (las que hay al entrar o salir de F2 / Ctrl der.+F2 con el
  teclado): salen con la velocidad que llevaba la cámara en la vista anterior y llegan al destino aunque vaya con su avión. Con esto
  el modelo de movimiento nuevo lleva ya todo: marcadores, salto de grupo, vista de avión, seguimiento y transiciones.
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** con la vista de avión, «marcador siguiente / anterior» (deben salir tus marcadores de Ctrl der.+F2 de ese avión);
  guarda uno nuevo; cambia de avión estando en un marcador; mueve un eje para volver a la persecución.

## v0.9.2
Paso 3 del plan, tercera pieza: **el seguimiento usa el modelo de movimiento al empezar y al cambiar de objetivo.**
- Al encender el seguimiento en F11, o cuando cambia de objetivo (otro grupo más cercano, avión siguiente / anterior), si la cámara
  tiene que girar más de 3°, el giro arranca suave (con el giro que ya llevaba la cámara, normalmente parada) y llega mirando al
  avión en unas 3 veces `track.smoothing` (con tu configuración, unos 3 s). Antes arrancaba de golpe: el giro era más rápido justo al
  principio. Después sigue igual que siempre.
- En la prueba: con el avión a 60°, el primer fotograma gira menos de 0,1°/s (antes, 117°/s de golpe) y al final apunta al avión.
- Con esto el modelo de movimiento nuevo lleva ya los marcadores, el salto de grupo, la vista de avión y el seguimiento. Solo quedan
  las transiciones entre las vistas de DCS (cuando entras o sales de F2 con el teclado).
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** enciende el seguimiento con el avión lejos del centro de la imagen, y deja que cambie de grupo solo o con «avión
  siguiente». El giro debe empezar y terminar suave.

## v0.9.1
Paso 3 del plan, segunda pieza: **la vista de avión usa el modelo de movimiento nuevo.**
- Al encender la vista de avión y al pasar a otro avión (siguiente / anterior / líder), el viaje **sale con la velocidad que llevaba
  la cámara** y va acercándose al avión mientras este vuela, hasta quedarse a su lado yendo con él, sin tirones ni al salir ni al
  llegar. Antes la cámara salía siempre desde parada (si la movías con el mando, se frenaba de golpe) y al cambiar de avión daba un
  pequeño frenazo. La cámara gira para mirar al avión en la primera cuarta parte del viaje, como antes.
- En la prueba: con la cámara a 80 m/s y un avión a 100 m/s, la velocidad no cambia de golpe en ningún fotograma y al final va con el
  avión a 60 m.
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** enciende la vista de avión mientras mueves la cámara con el mando, y cambia de avión (siguiente / anterior) varias
  veces seguidas, también a mitad de un viaje. Si puedes, con el grabador encendido.

## v0.9.0
Fin del paso 2 del plan y primera pieza del paso 3 (`dev/PLAN.md`).
- **El mod deja de usar la F2 y la vista de objeto (Ctrl der.+F2) de DCS**, como decidimos. Los botones de esas vistas (en el mando y
  en Touch Portal → *Vista* → F2 / Objeto) **encienden la vista de avión** en F11: si no estás en F11, entran antes y la vista empieza
  en el avión que miras. El botón F11 la apaga (la cámara se queda donde está). Fuera de F11 (si entras en la F2 de DCS con el
  teclado, o desde la cabina), «avión siguiente / anterior» pasan siempre a F11 con la vista de avión sobre el líder del grupo
  siguiente / anterior. Ya no se pulsa F2 en bucle para cambiar de avión. La opción `chase.from_f2` desaparece (ahora es siempre así).
  Las teclas de DCS siguen funcionando si las pulsas tú.
- **Nuevo modelo de movimiento (paso 3, primera pieza): marcadores y salto de grupo.** El viaje a un marcador o a otro grupo **sale
  con la velocidad que llevaba la cámara** (si la estabas moviendo con los ejes, o iba a mitad de otro viaje, ya no se para en seco
  para volver a arrancar) y llega sin velocidad justo al terminar `bookmarks.duration`. Pedir otro marcador a mitad de viaje empieza
  un viaje nuevo desde donde va la cámara, con su velocidad. La curva es algo más suave al salir y al llegar que la de antes. Las
  transiciones entre vistas, la entrada en la vista de avión y el seguimiento pasarán a este modelo en las siguientes versiones.
- **Para instalar:** copia la carpeta `Scripts` (hay un archivo nuevo, `motion.lua`) y quita `from_f2 = true` de la línea `chase` de
  tu `Config\Camera6DOF.lua` (o usa el que te mando; si lo dejas no pasa nada, se ignora). El plugin de Touch Portal no cambia.
- **Para probar:** en F11, los botones F2 / Objeto de Touch Portal (vista de avión) y F11 (la apaga); desde la cabina o la F2 de DCS,
  «avión siguiente». Marcadores y salto de grupo: mientras mueves la cámara con el mando, pide un marcador; y pide otro a mitad de
  viaje. Debe salir y cambiar de rumbo sin tirones.

## v0.8.3
- **Vista de avión: menos saltos sueltos.** Con tu grabación de la v0.8.2 he medido lo que queda: la cámara va con el avión del
  fotograma siguiente con menos de 2 mm de diferencia en casi todos los fotogramas. Los saltos sueltos salen de dos sitios:
  - DCS a veces da un fotograma un poco antes o después (el paso de 12 ms llega uno tarde y el siguiente uno pronto). Eso no se puede
    prever y da un saltito de unos 8 cm de vez en cuando (en tu grabación, a los 13 y a los 25 s): es el «pequeño salto cada 5 o
    10 segundos»;
  - los **tirones del propio DCS** (fotogramas que tardan 15–90 ms en vez de 11; en tu grabación a los 6 s y entre los 29,6 y los
    30,5 s, justo cuando el avión empezaba a girar). Ahí la imagen da un tirón en cualquier vista. Tras un tirón, la v0.8.2 podía
    quedarse varios fotogramas seguidos esperando el paso largo que no llegaba (y la cámara se adelantaba al avión): corregido. También
    se ignoran los pasos desordenados de justo después de un tirón al calcular el ritmo, y el reloj del mod salta con el tirón en vez
    de desajustarse un par de segundos.
- **Al girar el avión:** la vista va con `chase.lag = 0,6` s de retraso en los giros (la cámara se queda un poco por fuera del giro y
  luego vuelve detrás). Si la quieres más pegada, bájalo (0,3) o ponlo a 0 (rígida).
- El grabador anota también el tiempo de simulación justo antes de cada fotograma (líneas `U`), para comprobar si ahí DCS ya sabe el
  paso que viene (si es así, se podrían quitar también los saltitos de 8 cm).
- **Para instalar:** copia la carpeta `Scripts`. La configuración y el plugin de Touch Portal no cambian.
- **Para probar:** lo mismo que antes (vista de avión con zoom, recto y girando). Mándame otra grabación, que con las líneas nuevas
  sabré si se puede ir más allá.

## v0.8.2
- **Corregido (esta vez de raíz): el avión vibraba adelante y atrás en la vista de avión y en el seguimiento.** Con tu última
  grabación he comparado la cámara de DCS en F2 (que se ve bien) con la del mod. La F2 de DCS pone su cámara con la posición del
  avión **del mismo fotograma**; la que pone el mod en un fotograma, en cambio, se dibuja en el **siguiente**, con el avión ya un paso
  más allá. Y ese paso no es igual siempre: el tiempo de simulación va en milisegundos enteros, así que a 90 fps el avión avanza
  11 ms en ocho fotogramas y 12 ms en el noveno (1,36 m o 1,48 m a 440 km/h). Con la cámara pegada al avión (v0.8.0) eso daba un
  tirón de 12 cm cada nueve fotogramas; suavizando la posición (v0.8.1) se cambiaba por un diente de sierra, igual de visible o más.
  Ahora el mod lee el tiempo de simulación (`LoGetModelTime`), sabe qué paso toca en el fotograma siguiente (el raro llega con un
  ritmo fijo) y pone la cámara con la posición que tendrá el avión cuando se dibuje:
  - **vista de avión:** `chase.predict = true` y `chase.stabilize = 0` (la cámara va rígida con el avión). Con tu grabación de la
    v0.8.0 (añadiéndole el tiempo de simulación, que entonces no se grababa), los tirones de más de 5 cm pasan de un 34 % de los
    fotogramas a un 4 %, y esos son los tirones del propio DCS (fotogramas perdidos);
  - **seguimiento en F11:** `track.predict = true` y `track.stabilize = 0`: apunta al avión del fotograma siguiente y el giro con el
    que acompaña al avión usa ese mismo paso. En la prueba, la sacudida del encuadre baja unas diez veces.
  El reloj suavizado de la v0.8.1 se queda (no estorba). El grabador guarda también el tiempo de simulación (líneas `T`).
- **Multijugador:** allí los aviones de otros llegan por red. Si en multijugador ves que el avión salta, sube `track.stabilize`
  (p. ej. 0,2) o `chase.stabilize` (p. ej. 0,3) y cuéntame.
- **Para instalar:** copia la carpeta `Scripts` y el `Config\Camera6DOF.lua` que te mando (o, en el tuyo, en las líneas `track` y
  `chase`: `stabilize = 0, predict = true`), en las dos instancias. El plugin de Touch Portal no cambia.
- **Para probar:** la vista de avión y el seguimiento en F11, con zoom: el avión no debería vibrar adelante y atrás. Si aún vibra,
  prueba `chase.predict = false` para comparar y mándame una grabación (`debug.record = true`), que ahora lleva el tiempo de
  simulación y me deja medirlo exacto.

## v0.8.1
- **Corregido: el avión vibraba adelante y atrás en la vista de avión.** Con tu grabación he visto de dónde sale: DCS da la posición
  de los aviones a saltos de 1 ms de tiempo de simulación (a 90 fps, un fotograma de cada nueve avanza 12 ms en vez de 11), y el reloj
  que tiene el mod (`os.clock`) también va a saltos de 1 ms, pero sin coincidir con los de la posición. Una cámara pegada a esa
  posición, o que se mueve con esa hora, da un tirón de unos 12 cm cada pocos fotogramas, y con zoom se nota mucho. Ahora:
  - el mod usa un **reloj suavizado** (la media de los últimos fotogramas, que en realidad duran todos lo mismo). Esto afecta a todo lo
    que se mueve con la velocidad: también al **seguimiento en F11** y a los marcadores, así que puede notarse menos la vibración que
    teníamos ahí;
  - la vista de avión **filtra la posición del avión** (`chase.stabilize`, 0,85 en el paquete; 0 = tal cual).
  Reproduciendo tu grabación, el recorrido de la cámara en la vista de avión es unas 4 veces más suave (los tirones pasan de 13 cm a
  menos de 3 cm). Queda como prueba del mod.
- **Nuevo: desde F2, avión siguiente / anterior con la vista de avión** (`chase.from_f2 = true`, lo que me dijiste que te
  interesaba): en F2, «avión siguiente / anterior» pasan a F11 con la vista de avión sobre el líder del grupo siguiente / anterior,
  con viaje suave desde la F2 y sin pasar por los aviones de en medio. Con `false`, como antes (F2 hasta llegar).
- **Para instalar:** copia la carpeta `Scripts` y añade a la línea `chase` de tu `Config\Camera6DOF.lua` (las dos instancias)
  `stabilize = 0.85, from_f2 = true` (o copia el del paquete). El plugin de Touch Portal no cambia.
- **Para probar:** la vista de avión con zoom: el avión no debería vibrar. En F2, «avión siguiente / anterior»: debe pasar a F11 y
  viajar hasta el líder del grupo siguiente / anterior. Y el seguimiento en F11 con zoom, a ver si se nota menos la vibración. Si no
  te convence, una grabación (`debug.record = true`) me permite medirlo.

## v0.8.0
Paso 2 del plan (`dev/PLAN.md`): **vista de avión propia dentro de F11**. Es la primera versión; convive con F2 y Ctrl der.+F2.
- **Nuevo: vista de avión.** Con Touch Portal → *Cámara* → *Vista de avión* (estando en F11), la cámara libre sigue a un avión
  leyendo su posición, sin F2: viaja suave hasta detrás y un poco por encima de él (60 m, 8°) y lo mira siempre. Sigue al avión del
  seguimiento si está activo; si no, al que mira la cámara. Con los ejes: giro y cabeceo **orbitan** alrededor del avión, adelante /
  atrás **acercan y alejan**. Al no depender de la F2 de DCS no tiene su límite de 200 m: el viaje es suave desde cualquier
  distancia (hasta `view_transition.max_distance`).
- **Avión siguiente / anterior en la vista de avión:** pasan directamente al **líder** del grupo siguiente / anterior (orden de los
  nombres: #1, #2… #10), con viaje suave y **sin pasar por los aviones de en medio**. Es lo que pediste el 2-11 («saltar al líder del
  grupo»). Touch Portal → *Vista* → *Líder del grupo (vista de avión)* pasa al líder del grupo que se sigue.
- Se apaga con el mismo botón, con un marcador, con un salto de grupo y al salir de F11.
- **Opciones** (`chase` en `Config\Camera6DOF.lua` y en el configurador, *Botones* → *Vista de avión*): distancia, altura y ángulo al
  empezar, referencia (`heading`: gira con el rumbo; `world`: fija; `attitude`: también con el alabeo), retraso, velocidad de órbita
  y de acercamiento, distancias mínima y máxima.
- **Plugin de Touch Portal v15**: *Vista de avión* en *Cámara* y *Líder del grupo (vista de avión)* en *Vista*. **Hay que
  reimportarlo.** El estado lleva `chase` y `chase_grp`.
- **Para instalar:** copia la carpeta `Scripts`, reimporta el plugin y añade a tu `Config\Camera6DOF.lua` (las dos instancias) la línea
  `chase = { toggle = true, distance = 60, elevation = 8, azimuth = 180, frame = 'heading', lag = 0.6, orbit_rate = 60, zoom_rate = 1, min_distance = 10, max_distance = 3000 },`
  (o copia el del paquete).
- **Para probar:** en F11, mira a un avión y activa *Vista de avión*: debe viajar detrás de él y seguirlo. Orbita con el stick,
  acércate y aléjate, prueba *Avión siguiente / anterior* (al líder de cada grupo) y *Líder del grupo*. Si algo no va bien, graba con
  `debug.record = true` y mándame el `.c6r`: con la grabación veo exactamente qué hizo cada fotograma.

## v0.7.4
- **El grabador está terminado: tu grabación de las 09:29 se reproduce entera, 7667 fotogramas, sin ninguna diferencia** con lo que
  hizo DCS (diferencia máxima 1 mm, del redondeo del archivo). Queda guardada como prueba del mod: cada cambio futuro se comprueba
  contra lo que hizo tu DCS de verdad.
- **Lo que enseñó la grabación (y corregido):** DCS no actualiza la cámara que devuelve hasta el fotograma siguiente: si el mod la
  pone y la vuelve a leer en el mismo fotograma, le da la de antes. En el fotograma en que termina un marcador, con la cámara en mano
  encendida, el movimiento normal leía esa pose vieja y la volvía a poner, deshaciendo el último paso del marcador (en tu grabación,
  5,5 cm al llegar al grupo, a los 67 s). Ahora el mod recuerda la cámara que ha puesto en cada fotograma y la usan todas sus partes.
  Es casi invisible, pero podía notarse como un pequeño tirón al final de los marcadores y saltos de grupo.
- **Para instalar:** copia la carpeta `Scripts`.
- **Para probar:** nada especial: marcadores y saltos de grupo con la cámara en mano encendida deberían terminar sin tirón. Si
  quieres, sigue grabando (`debug.record = true`): cada grabación me sirve para comprobar los cambios del paso siguiente del plan.

## v0.7.3
- **Corregido: avión siguiente / anterior en F2 con tus nombres de grupo.** Tus grupos se llaman `#1 - No1`, `#2 - No2umf`… y no
  siguen el patrón `Prefijo-N` (`VTS-1`, `VTS-2`), así que el mod hacía lo de reserva: «siguiente» era una sola pulsación de F2 en
  el orden de DCS (en tu grabación saltó a un avión a 4,9 km y luego a otro a 11,5 km, no al siguiente de la exhibición) y
  «anterior» no hacía nada («DCS solo sabe ir al siguiente»). Desde la vista de objeto, esa pulsación solo entraba en F2 del mismo
  avión y se volvía a él, así que no cambiaba nada. Ahora, sin el patrón, el mod ordena **todos los grupos de aeronaves por su
  nombre** (`#1`, `#2`, … `#10`, con los números como números), elige el siguiente o el anterior (dando la vuelta al final) y pulsa
  F2 hasta que la vista sigue a ese grupo, igual que con `Prefijo-N`. Funcionan los dos sentidos y también desde Ctrl der.+F2.
  Mientras busca, se ven pasar los aviones que DCS pone entre medias.
- **El avión de la vista es el que mira la cámara**, no el más cercano: con aviones de grupos distintos en formación, el más
  cercano a la cámara podía ser otro y el mod creía estar en otro grupo. También lo usan los datos de Touch Portal (grupo en vista,
  siguiente y anterior, que ahora salen también sin el patrón).
- **Para instalar:** copia la carpeta `Scripts`.
- **Para probar:** en F2, pulsa varias veces «avión siguiente» y «avión anterior»: debe ir #1 → #2 → #3… y volver; en el log,
  «navegacion: de #1 - No1 … a #2 - No2umf (orden de los nombres…)» y «llegado a …». Lo mismo desde Ctrl der.+F2.

## v0.7.2
- **Logs bloqueados: el mod espera antes de pasar al `.alt1.log`.** En todas tus sesiones el bloqueo de `Camera6DOF_Hook.log`
  coincide con la carga de la misión, y con solo el antivirus de Windows lo más probable es que sea él revisando el archivo (el mod
  lo abre y lo cierra en cada línea, y en la carga de la misión el disco va cargado). Ahora, si el log no se puede abrir, el mod
  guarda las líneas y lo vuelve a probar una vez por segundo: si se desbloquea en menos de 15 s, las escribe en su sitio con el aviso
  «estuvo bloqueado por otro programa unos N s». Solo si sigue bloqueado pasa al `.alt1.log`, como antes. Así sabremos también
  cuánto dura el bloqueo.
- **Para instalar:** copia la carpeta `Scripts`.
- **Para probar:** carga una misión y mira `Logs\Camera6DOF_Hook.log`: debería seguir ahí (sin `.alt1.log`) y, si hubo bloqueo,
  tener la línea «estuvo bloqueado… unos N s». Si sale `.alt1.log`, el bloqueo dura más de 15 s y ya no parece el antivirus: en ese
  caso, prueba a añadir `Saved Games\DCS\Logs` a las exclusiones de Seguridad de Windows (Protección contra virus y amenazas →
  Configuración → Exclusiones) y mira si desaparece.

## v0.7.1
- **Grabador: tu primera grabación (08:52) se reproduce igual que en DCS durante los primeros 16 s (1437 fotogramas sin ninguna
  diferencia).** Después aparecían diferencias de unos centímetros en fotogramas sueltos, siempre los mismos: los fotogramas en los
  que el mod hace algo más pesado antes de mover la cámara (pedir la lista de aviones cada 0,5 s, el seguimiento…). La causa: cada
  parte del mod leía su propia hora (`os.clock`) y esa hora avanza dentro del fotograma lo que tardan el mod y Tacview; la
  grabación solo guarda la hora del comienzo del fotograma. Ahora todo el mod usa la misma hora en cada fotograma (la de su
  comienzo), así que no depende de lo que tarden los demás scripts y las grabaciones nuevas se reproducen exactas. En la cámara no
  se nota (son milisegundos). Una prueba nueva lo comprueba con un reloj que avanza dentro del fotograma, como en DCS.
- **Resumen de grabaciones:** los fotogramas seguidos en los que DCS mueve la cámara por su cuenta salen en una sola línea.
- **Logs bloqueados:** el `dcs.log` confirma que es otro programa: a las 07:51:59 (UTC), justo al cargar la misión, Windows dice
  «The process cannot access the file because it is being used by another process» para `Camera6DOF_Hook.log`. El mod no lo tiene
  abierto (abre y cierra el archivo en cada línea). Suele ser un antivirus, una copia de seguridad o sincronización en la nube de
  `Saved Games`, o un visor de logs abierto.
- **Para instalar:** copia la carpeta `Scripts` (el plugin de Touch Portal no cambia).
- **Para probar:** haz otra grabación como la de hoy (mejor con `debug.record = true`, desde el inicio de la misión) y mándamela:
  con esta versión debería reproducirse entera sin diferencias.

## v0.7.0
Primer paso del plan de actuación (`dev/PLAN.md`): el **grabador**.
- **Nuevo: grabador de sesiones.** Guarda, fotograma a fotograma, lo que el mod lee de DCS (la cámara, los aviones cercanos) y lo
  que hace (la cámara que pone, las órdenes del hook, la vista y quién lleva la cámara) en `Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r`.
  Con ese archivo puedo volver a pasar la escena por el código del mod fuera de DCS y ver exactamente dónde falla, en vez de
  deducirlo de los logs. Se enciende y apaga desde Touch Portal (acción *Cámara* → *Grabador*) o con `debug.record = true` (graba
  cada misión desde que empieza; es lo más fiable). Se para solo a los `debug.record_minutes` minutos (10) y al terminar la misión.
  Ocupa de 5 a 20 MB por minuto. Sin encenderlo no hace nada (ni gasta nada).
- **Herramientas (para mí):** `dev/grabador/resumen.py` (línea de tiempo de una grabación) y `dev/grabador/reproducir.py` (la vuelve
  a pasar por el código actual y compara la cámara fotograma a fotograma). Una prueba nueva comprueba que una misión simulada se
  reproduce sin ninguna diferencia y que un cambio en el código se detecta.
- **Plugin de Touch Portal v14:** opción *Grabador* en la acción *Cámara*. **Hay que reimportarlo** (`TouchPortal\Camera6DOF.tpp`).
- **Configurador:** pestaña *Avanzado*, tres opciones del grabador.
- **Para instalar:** copia la carpeta `Scripts`, reimporta el plugin de Touch Portal y, si quieres, añade a tu `Config\Camera6DOF.lua`
  (de las dos instancias) `debug = { overlay = false, record = false, record_minutes = 10, record_radius = 20000 }` (sin eso, el
  grabador funciona igual desde Touch Portal con 10 minutos y 20 km).
- **Para probar:** pon un botón de Touch Portal con *Cámara → Grabador → Alternar*, púlsalo en una misión (en pantalla:
  «Camera6DOF: grabando…»), mueve la cámara, cambia de vista, ve a un marcador, y vuelve a pulsarlo. Mándame el `.c6r` de `Logs` con
  los logs y compruebo que se reproduce bien con lo que hace DCS de verdad.

## v0.6.7
Revisión completa del mod (depuración, optimización y mantenimiento), a partir de los logs de la v0.6.6.
- **Corregido: en la vista de objeto, el mod podía quedarse con otro avión como «objeto de la cámara».** Durante la transición
  hacia Ctrl der.+F2, el mod volvía a elegir el objeto más cercano a la cámara mientras esta viajaba, y cogía los del camino. En tu
  log, a las 20:51:29 la vista era del A-10A 16802816 y acabó siguiendo al 16802560 («la camara salto … ahora sigue a …»). Con eso,
  los marcadores de la vista de objeto y «avión siguiente» partían del avión equivocado. Ahora no se vigila el objeto durante la
  transición y se elige al llegar.
- **Corregido: F2 otra vez a mitad de una transición hacia F2 dejaba la F2 lejos de su avión.** DCS pasaba al avión siguiente, pero
  el mod terminaba el viaje hacia el anterior, y DCS se queda con esa posición como su distancia al avión nuevo (te pasó a las
  20:53:44; lo he reproducido en las pruebas). Ahora la transición se deja y la F2 se queda con el avión nuevo.
- **Control remoto: los cambios de vista que llegan casi a la vez se ignoran.** A las 20:49:54 llegaron nueve órdenes de vista en el
  mismo segundo (F2, Ctrl der.+F2, F2…) y se ejecutaron todas, una encima de otra. Ahora, una orden de cambio de vista que llega a
  menos de 0,35 s de otra se ignora (y queda en el log).
- **Transición entre el F2 de dos aviones:** en tu prueba DCS no aceptó la cámara del mod tras cambiar de avión y la transición se
  canceló a los 0,2 s. Ahora espera hasta 0,5 s antes de cancelar y el log dice cuántos fotogramas la recolocó DCS y a qué
  distancia: si vuelve a pasar, con ese dato se puede ver qué hace DCS.
- **Logs:** cuando un log no se puede escribir y se pasa al `.alt1.log`, la primera línea dice ahora el motivo que da Windows (tus
  logs de esta sesión están todos en `.alt1`: otro programa tiene abiertos los principales). `Camera6DOF_Commands.log` ya no repite
  la lista de los 460 comandos de vista en cada misión, solo en la primera de cada sesión de DCS.
- **Optimización:** la pila de entrada (que el hook mira en cada fotograma desde la v0.6.6) ya no crea tablas ni textos si no ha
  cambiado, y las muestras de FOV van en un anillo fijo.
- **Configuración del paquete:** `bookmarks.duration = 5` (marcadores y saltos de grupo en F11 en 5 s).
- **Para instalar:** copia la carpeta `Scripts`. Si quieres los 5 s de los marcadores, cambia `bookmarks.duration` en tu
  `Config\Camera6DOF.lua` (de las dos instancias) o copia el del paquete.
- **Para probar:** F11 → Ctrl der.+F2 sobre un avión de una formación (en el log, «objeto de la camara» debe ser el mismo avión
  antes y después de la transición, sin «la camara salto»); F2 dos veces seguidas con Touch Portal; y, si vuelve a salir
  `.alt1.log`, mándame su primera línea.

## v0.6.6
- **Nuevo: transición suave entre el F2 de un avión y el de otro.** Estando en F2, el botón de F2 del mod (o el de Touch Portal) hace
  que DCS pase al avión siguiente; ahora la cámara viaja suave hasta él, mirándolo. Igual que el resto de transiciones hacia F2,
  solo si el otro avión está a 200 m como mucho (DCS se quedaría con la distancia del viaje); con la tecla F2 del teclado no hay
  transición, porque el mod solo sabe que es un cambio de avión cuando lo pide él.
- **Menos «salto» antes de la transición.** Antes, al cambiar de vista desde F2, se veían 1-3 fotogramas de la vista nueva hasta que
  el hook avisaba del cambio de capa (miraba la pila de entrada cada 0,05 s). Ahora: cuando la vista la pide el mod (botón o Touch
  Portal), Export sabe cuál es y vuelve a la pose anterior en el mismo fotograma en que la ve; y el hook mira la pila en cada
  fotograma, así que con el teclado el aviso llega antes. Puede quedar un fotograma: el que DCS ya ha dibujado cuando Export se
  entera del cambio.
- **Corregido:** después de abrir el mapa (F10) y pasar a F11, el mod podía seguir creyendo que estaba en el mapa al volver a F2 y
  no hacer la transición.
- **Para instalar:** copia la carpeta `Scripts`.
- **Para probar:** en F2 de un avión de una formación, pulsa el botón de F2 de Touch Portal: la cámara debe viajar al avión
  siguiente (en el log: «(F2 de otro avion)»). Y los cambios de vista desde F2 con Touch Portal (F2 → Ctrl der.+F2, F2 → F11): no
  deberían verse fotogramas de la vista nueva antes de la transición.

## v0.6.5
- **Corregido: tras cambiar de instancia, la cámara seguía girando sola y no se podía cambiar de grupo ni ir a un marcador.** En
  tu log, al pulsar el botón de cambio de instancia (20:30:06) el stick estaba desviado (giro −0,48, cabeceo −0,40). DCS deja de
  mandar los cambios de los ejes a la ventana que pierde el foco, así que ese valor se quedó fijo hasta el final de la misión: la
  cámara giraba sola, el seguimiento llevaba el encuadre al borde (por eso «no encontraba» el grupo) y cada salto de grupo o de
  marcador se cancelaba en el mismo instante, porque un eje desviado cancela el marcador (por eso se quedaba en otro sitio).
  Ahora:
  - al pulsar el botón de cambio de instancia, y cada vez que el vigilante ve que la ventana activa pasa a ser otra, los ejes de
    esa instancia se ponen a 0 hasta que los vuelvas a mover (y se sueltan los botones mantenidos);
  - un marcador o un salto de grupo solo se cancela si **mueves** un eje, no por un eje que se queda fijo desviado.
- **Para instalar:** copia la carpeta `Scripts`.
- **Para probar:** con el stick desviado, pulsa el botón de cambio de instancia y vuelve: la cámara de la primera instancia debe
  quedarse quieta (en `Camera6DOF_Hook.log`: «foco: cambio de instancia: ejes a 0…»). Con el stick ligeramente desviado (sin
  moverlo), un salto de grupo o un marcador deben llegar hasta el final.

## v0.6.4
- **Tu configuración en el paquete.** El `Camera6DOF.lua` del paquete (y los valores por defecto del configurador) pasan a ser los
  tuyos: transiciones de vista de 5 s, que crecen hasta 10 s a 20 km, y marcadores sin botones de la VKB (se manejan desde Touch
  Portal).
- **Corregido: «cabina» un instante al pasar de Ctrl der.+F2 a F2.** Al dejar F11 o la vista de objeto, Export tardaba un momento en
  medir si la vista nueva es F2, cabina o mapa, y mientras tanto la daba por cabina (en tu log: «vista: ext / cockpit / ext» en el
  mismo segundo). Ahora esa vista queda «pendiente» hasta la primera medida (como mucho 1 s): ni se anuncia ni cuenta para
  `cockpit_release`.
- **El log del hook vuelve a su archivo en cada misión.** Si `Camera6DOF_Hook.log` está abierto en otro programa al empezar una
  misión, el mod escribe en `Camera6DOF_Hook.alt1.log` (como antes), pero en la misión siguiente vuelve a probar el archivo normal
  en lugar de quedarse en el alternativo hasta cerrar DCS. Lo mismo para los demás logs del mod.
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. Tu `Camera6DOF.lua` no cambia (el del
  paquete ya es igual).
- **Para probar:** pasa de Ctrl der.+F2 a F2: en `Camera6DOF_Hook.log` debe salir «vista: ext» sin «vista: cockpit» entre medias
  (y en `Camera6DOF_Export.log`, «director: vista ext» sin «director: vista cockpit»).

## v0.6.3
- **Corregido: el zoom se podía quedar sin bajar de un FOV (78° en tu log del 30-10).** Al pedir una vista con un botón o desde
  Touch Portal mientras hacías zoom, DCS ponía el FOV de la vista nueva antes de que el mod viera el cambio de vista, y el mod lo
  tomaba por un límite («DCS no deja bajar el FOV de 78 grados»). Ahora, al pedir una vista, durante 1,5 s no se aprende ningún
  límite. Una prueba nueva reproduce exactamente ese mensaje con la versión anterior y comprueba que ya no sale.
- **Quitados los modos de zoom antiguos (`'auto'`, `'keys'`, `'axis'`).** Emulaban las teclas o el eje de zoom de DCS; el modo por
  campo de visión (`'fov'`) los sustituyó hace tiempo y `'axis'` ni siquiera funcionaba en F11. Queda `mode = 'fov'` (o `'off'`).
  Un `Camera6DOF.lua` que todavía tenga uno de esos modos usa el campo de visión, y sus opciones (`set`, `threshold`,
  `proportional`, `period`, `axis_mode`, `rate`, `axis_symbol`, `axis_action`, `dump`, `in_cmd`, `out_cmd`) se ignoran y el
  configurador las quita al guardar. El hook pierde unas 350 líneas y Export la orden `Camera6DOF_Cmd`, que solo usaban esos modos.
- **Refactorización: `bookmarks.lua` repartido en partes.** Tenía 1400 líneas con cinco cosas distintas; ahora `bookmarks.lua`
  lleva los marcadores y carga `bm_files.lua` (archivos), `bm_world.lua` (objetos del mundo), `bm_track.lua` (seguimiento de
  objetivo), `bm_groups.lua` (salto de grupo y datos para Touch Portal) y `bm_nav.lua` (avión siguiente / anterior en F2). Usa los
  mismos cálculos de vectores que el resto (`vec.lua`). La prueba de 1750 fotogramas (ahora también con salto de grupo) da la misma
  cámara que con el `bookmarks.lua` de la v0.6.2.
- **Tu `Camera6DOF.lua`:** quita de la línea `zoom` las opciones `set`, `threshold`, `proportional` y `period` (o ábrelo y guárdalo
  con el configurador). Si no lo haces, no pasa nada: se ignoran.
- **Para instalar:** copia la carpeta `Scripts` entera (cinco archivos nuevos `bm_*.lua`) y el nuevo `Camera6DOF-Configurador.html`.
- **Para probar:** haz zoom y, sin soltar el eje, pulsa el botón de Ctrl der.+F2 (o el de Touch Portal): en la vista nueva el zoom
  debe seguir bajando y en `Camera6DOF_Hook.log` no debe salir «DCS no deja bajar el FOV de …». Y lo de siempre con los
  marcadores: guardar, siguiente / anterior, ir a marcador N, salto de grupo en F11, avión siguiente en F2 y el seguimiento.

## v0.6.2
- **El hook y Export usan la misma vista.** Hasta ahora cada uno deducía la suya: el hook miraba su pila de entrada y el aviso de
  «vista externa sí / no», y Export medía la distancia al avión y reconocía el mapa. Ahora Export manda al hook su clasificación
  (F2, mapa o cabina) cada vez que cambia y cada segundo; el hook la junta con lo que solo él ve (F11 y Ctrl der.+F2) en una sola
  función, y es la que anota en el log («vista: …»).
- **Comprobación de la capa.** Export sabe en qué capa está (F11, vista de objeto u otra) porque se lo avisa el hook. Si durante
  1,5 s no coinciden (un aviso perdido, Export recargado…), el hook se lo vuelve a avisar y lo anota («AVISO vista: Export tiene
  la capa … y el hook ve …»). Antes ese desajuste duraba hasta el siguiente cambio de vista.
- **`cockpit_release` ya no quita la capa en el mapa (F10).** Antes el mapa contaba como cabina; ahora solo la cabina de verdad.
  Así los botones del mod (p. ej. el de F11) también funcionan desde el mapa.
- **Para instalar:** copia la carpeta `Scripts` entera. La configuración y el configurador no cambian.
- **Para probar:** lo de la v0.6.1 y además: entra en F1, F2, F10 y F11 y mira `Camera6DOF_Hook.log`: debe salir «vista: cockpit»,
  «vista: ext», «vista: map» y «vista: free» en el momento justo, igual que las líneas «director: vista …» de
  `Camera6DOF_Export.log`. En la cabina (F1) tus mandos deben ir a DCS; en el mapa, no. No debería salir ningún «AVISO vista».

## v0.6.1
- **Refactorización, fase 3 (segunda parte): el hook también se reparte en módulos.** `Camera6DOF-hook.lua` (2150 líneas) queda
  en unas 650 con la configuración, el canal con Export, los marcadores y el bucle de cada fotograma; el resto va a
  `Scripts\Camera6DOF`: `hook_input.lua` (botones, capa de entrada, ejes), `hook_zoom.lua` (zoom y zoom automático),
  `hook_viewcmd.lua` (botones de vista y cambio de avión), `hook_remote.lua` (Touch Portal) y `hook_instance.lua` (cambio de
  instancia). Van en `Scripts\Camera6DOF` y no en `Scripts\Hooks` porque DCS ejecuta como hook cualquier archivo de esa carpeta.
- **El comportamiento no cambia:** la prueba de 1500 fotogramas (ahora también con zoom) da la misma cámara y el mismo FOV que
  con el hook de la v0.6.0, y pasan todas las pruebas.
- **Nuevo en `Camera6DOF_Hook.log`:** una línea «vista: free / object / ext / map / cockpit» cada vez que cambia la vista, con la
  misma clasificación que las líneas «director:» de `Camera6DOF_Export.log`, para poder comparar los dos logs.
- Si falta un módulo del hook, `Camera6DOF_Hook.log` dice cuál («no se pudo cargar …») y el mod no actúa, pero DCS sigue normal.
- **Para instalar:** copia la carpeta `Scripts` **entera** (cinco archivos nuevos `hook_*.lua` en `Scripts\Camera6DOF`, además de
  los de la v0.6.0). La configuración y el configurador no cambian.
- **Para probar:** lo mismo que en la v0.6.0: que todo funcione como antes (ejes, botones con y sin shift, zoom, zoom automático,
  seguimiento, transiciones, marcadores, Touch Portal, cambio de instancia, cabina F1). Si algo falla, mándame
  `Camera6DOF_Hook.log` y `Camera6DOF_Export.log`.

## v0.6.0
- **Refactorización, fase 3: `export.lua` repartido en módulos con un «director de cámara».** El archivo de 1400 líneas que movía
  la cámara queda dividido por funciones: `views.lua` (en qué vista está la cámara: F11, vista de objeto, F2, cabina o mapa),
  `transition.lua` (transiciones entre vistas), `freecam.lua` (ejes, seguimiento, nivelado, cámara en mano), `vec.lua` (cálculos)
  y `director.lua`, que decide en cada fotograma quién mueve la cámara (transición, marcador o ejes). `export.lua` solo los carga
  y atiende las órdenes del hook. Así cada parte se puede tocar sin riesgo para las demás.
- **El comportamiento no cambia:** una prueba nueva repite un recorrido de 1400 fotogramas (ejes, nivelado, seguimiento, cámara en
  mano, marcadores y transiciones F11 ↔ vista de objeto ↔ F2) con el `export.lua` de la v0.5.1 y con el nuevo, y la cámara queda
  igual en cada fotograma.
- **Nuevo en el log de Export:** líneas «director: vista …, camara: …» cada vez que cambia la vista (free, object, ext, cockpit,
  map) o quién lleva la cámara (transicion, marcador, navegacion, ejes / DCS). Sirven para entender un fallo de transición.
- Si falta algún archivo de `Scripts\Camera6DOF`, Export lo dice en `Camera6DOF_Export.log` («no se pudieron cargar los
  módulos») y el mod no mueve la cámara, pero no rompe Export.lua ni a otros scripts (SRS, Tacview…).
- **Para instalar:** copia la carpeta `Scripts` **entera** (hay cinco archivos nuevos en `Scripts\Camera6DOF`). La configuración
  y el configurador no cambian.
- **Para probar:** lo mismo que en la v0.5.1 (que todo funcione igual): ejes, seguimiento, transiciones F11 ↔ F2 ↔ Ctrl der.+F2,
  marcadores, ir a marcador desde F2, las dos instancias. Si algo falla, mándame `Camera6DOF_Export.log`: ahora trae las líneas
  «director:».

## v0.5.1
- **Nuevo: en la cabina (F1) los mandos vuelven a DCS (`cockpit_release`).** Hasta ahora, en F1 el mod no movía la cámara pero
  seguía quedándose con los ejes de sus mandos y con sus botones. Con `cockpit_release = true`, medio segundo después de entrar en la
  cabina el mod quita su capa de entrada y DCS recibe esos ejes y botones; al salir de la cabina (F2, F11, Ctrl der.+F2…) la vuelve a
  poner. Mientras estás en F1 los botones del mod no actúan (Touch Portal sí). El archivo del paquete lo trae activado; en el
  configurador está en *Dispositivos y vistas*.
- **Nuevo: botón shift para combinaciones.** `shift = { src = 'JOY_BTNn' }` define un botón que, mientras se mantiene, cambia lo
  que hacen los botones y ejes marcados con `shift = true`: shift + botón hace otra función con el mismo botón, y shift + eje usa
  el mismo eje para otra cosa (p. ej., giro con el stick y zoom con shift + stick). Un botón sin combinación con shift funciona
  igual con o sin shift. En el configurador: *Botones* → «Botón shift», la casilla «+ shift» junto a cada botón y «Solo con el
  botón shift» en las opciones de cada eje. El archivo del paquete no le asigna botón: elige tú cuál.
- Son las dos primeras opciones añadidas con el esquema único de la v0.5.0 (límites y textos en un solo sitio).
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. En tu `Camera6DOF.lua` añade
  `cockpit_release = true,` (o ábrelo y guárdalo con el configurador) y, si quieres, el botón `shift`.
- **Para probar:** entra en la cabina (F1) y comprueba que los ejes y botones de tus mandos funcionan en DCS; pasa a F2 o F11 y
  que el mod vuelva a mover la cámara. Asigna un botón shift y una combinación (p. ej., «+ shift» en el seguimiento con el botón del
  nivelado) y prueba el botón con y sin shift; y un eje con «Solo con el botón shift». En `Camera6DOF_Hook.log`: «cabina (F1):
  capa del mod quitada», «capa construida (fuera de cabina)» y «boton shift + …».

## v0.5.0
- **Refactorización, fase 2: un solo esquema para todas las opciones.** Cada opción de `Camera6DOF.lua` (tipo, límites, valor
  de seguridad y texto) está ahora descrita una sola vez (`dev/schema/opciones.py`) y de ahí salen el saneado del mod, la
  normalización y los valores por defecto del configurador y una tabla nueva en el LEEME («Referencia de opciones», con el valor
  del paquete y el que se usa si falta cada opción). Así el mod y el configurador ya no pueden tener límites distintos. El
  comportamiento no cambia: una prueba compara el saneado con el de la v0.4.2 en el archivo del paquete, uno vacío y 400
  configuraciones al azar con valores fuera de límites, y lo que escribe el configurador con el de la v0.4.2.
- **El configurador recorta como el mod.** Antes solo corregía algunas opciones al abrir un archivo; ahora todas: un valor fuera
  de límites se recorta, un `device` vacío se quita, si `min` es mayor que `max` en el cambio de velocidad se intercambian, sin
  alabeo ni cabeceo en el nivelado se usa el alabeo y el watchdog no baja de 2,5 / `send_hz` (lo mismo que ya hacía el mod).
- **Cambio menor:** en las opciones de sí/no cuyo valor de seguridad es `false` (`zoom.dump`, `boost.*.toggle`, `level.pitch`),
  ahora solo `true` las activa (antes cualquier valor que no fuera `false`, p. ej. `1`). Con el configurador no cambia nada.
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. Tu `Camera6DOF.lua` no cambia.
- **Para probar:** que todo funcione como en la v0.4.2 (ejes, botones, zoom, seguimiento, transiciones, marcadores, las dos
  instancias). En `Logs\Camera6DOF_Hook.log` no debe salir ningún aviso de configuración nuevo. Abre tu `Camera6DOF.lua` en el
  configurador y guárdalo: debe quedar igual.

## v0.4.2
- **Transiciones entre vistas con FOV suave.** DCS pone el FOV de la vista nueva de golpe; ahora, durante la transición, el mod
  lo lleva del FOV de la vista anterior al de la nueva en el mismo tiempo. Al volver a tu F11 de antes (desde F2 o Ctrl der.+F2)
  vuelve también al FOV que tenías en ella.
- **De F11 a Ctrl der.+F2, mirando al avión durante el viaje.** La cámara gira hacia el avión de destino en el primer cuarto del
  viaje, lo sigue mirando y, ya muy cerca del final (último 20 %), gira al encuadre de la vista de objeto. De Ctrl der.+F2 a F11
  es lo mismo al revés (ya lo hacía desde la v0.3.62). Va con `view_transition.look_origin`.
- **Ir a marcador N desde F2 o Ctrl der.+F2, con las reglas de las transiciones a F11.** El botón de Touch Portal entra en F11
  y la cámara viaja desde donde estás hasta el marcador (en lugar de volver a tu F11 de antes): mirando al avión que estabas
  viendo, con el FOV yendo suave hasta el del marcador y, al llegar, con el seguimiento de ese grupo activado (`look_origin`,
  `track_origin`). Si la transición no se puede hacer (desde la cabina, a más de `max_distance`…), salta al marcador como en F11.
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. Tu `Camera6DOF.lua` no cambia.
- **Para probar:** con zoom en F11 (p. ej. 20°), pasa a Ctrl der.+F2 y vuelve: el FOV debe ir y volver suave, la ida debe
  mirar al avión todo el viaje y girar al final, y la vuelta debe dejarte en tu F11 con su FOV. Desde F2 o Ctrl der.+F2, un
  botón de «Ir a marcador N» debe llevarte volando a ese marcador mirando al avión y seguirlo al llegar. En los logs: «transicion
  de vista: FOV … -> …» (Hook), «(mirando al objeto de destino)» y «hacia el marcador elegido (ir a marcador N)» (Export).

## v0.4.1
- **Corregido: el zoom se quedaba sin poder bajar de un FOV (78° en tu log).** Si hacías zoom justo mientras cambiabas de vista
  (en tu caso, de F11 a Ctrl der.+F2), DCS ponía el FOV de la vista nueva y durante un momento no aceptaba otro; el mod lo tomaba
  por el límite de View.lua («DCS no deja bajar el FOV de 78 grados») y lo aplicaba ya en todas las vistas hasta el final de la
  misión. Ahora, al cambiar de vista, el movimiento de zoom se corta (el siguiente parte del FOV de la vista nueva), se olvidan
  los límites aprendidos (vuelven los de View.lua) y durante 1,5 s no se aprende ninguno.
- **Aviso «Export no responde» solo cuando de verdad falla.** Salía también con DCS en pausa (briefing al cargar la misión, menú
  de opciones), porque entonces Export no corre. Ahora solo se avisa si Export no ha dicho nada en los 10 primeros segundos de
  la misión.
- La configuración del paquete lleva tus valores (marcadores y transiciones entre vistas en 2 s).
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. Tu `Camera6DOF.lua` no cambia.
- **Para probar:** haz zoom en F11 y, con el eje aún pulsado, pasa a Ctrl der.+F2: el zoom debe seguir funcionando en la vista
  nueva y al volver a F11 debe llegar a 3°. En el log: «zoom fov: movimiento cortado por el cambio de vista». No debe salir
  «Export no responde» al cargar la misión ni al abrir el menú de opciones.

## v0.4.0
Primera versión de la refactorización (fase 1: canal único entre el hook y Export). **No cambia nada de lo que hace el mod**;
cambia cómo se hablan sus dos partes.
- **Un solo canal, UDP local, en un jugador y en multijugador.** El hook (lee los mandos) y Export (mueve la cámara) se hablan
  siempre por `127.0.0.1`: Export escucha en `udp_port` (47613) y el hook en `udp_port` + 200 (47813). Desaparecen
  `net.dostring_in`, el archivo puente, la confirmación por archivo y los seis archivos de estado de `Logs\` (`ext`, `bm`, `tgt`,
  `view`, `az`, `req`): todo va por el mismo canal (`Scripts\Camera6DOF\link.lua`). Así un jugador y multijugador funcionan
  exactamente igual y desaparecen los fallos de leer un archivo a destiempo.
- Si Export no contesta en 6 s durante una misión, el hook lo anota (`AVISO canal: Export no responde…`) y lo muestra en pantalla.
- La opción `bridge` ya no existe (se ignora si sigue en tu archivo; el configurador la quita al guardar).
- Cada instancia de DCS usa ahora tres puertos: `udp_port`, +100 (Touch Portal) y +200 (canal). Con tus instancias: 47613/47713/47813
  y 47614/47714/47814.
- Pruebas: el simulador de DCS lleva una red UDP simulada y todas las pruebas pasan sin fallos conocidos.
- **Para instalar:** copia la carpeta `Scripts` **entera** (hay un archivo nuevo, `Camera6DOF\link.lua`) y el nuevo
  `Camera6DOF-Configurador.html`. Si quieres, quita la línea `bridge = 'auto',` de tu `Config\Camera6DOF.lua`. No cambia el plugin.
- **Para probar:** las dos instancias, en un jugador y en multijugador. Todo debe funcionar como en la v0.3.62: mando, marcadores,
  Touch Portal (estado, objetivo, aeronave en vista), transiciones, seguimiento y zoom automático. En `Camera6DOF_Hook.log` debe
  salir «canal: Export conectado (v0.4.0)» al empezar cada misión, y no debe salir «Export no responde».

## v0.3.62
- **De F2 o Ctrl der.+F2 a F11: llega mirando al avión de partida y lo sigue.** Con `view_transition.look_origin` la cámara ya no
  gira al final hacia la orientación de tu F11 de antes: viaja a la posición de F11 mirando al avión (o al centro de su grupo) y
  llega mirándolo. Nueva opción `view_transition.track_origin` (activada en el archivo del paquete): al terminar el viaje se activa
  el seguimiento de objetivo con ese grupo, como si pulsaras el botón de seguimiento (se apaga con el mismo botón; el grupo se
  mantiene `track.hop_hold` segundos y después vuelve la elección automática, salvo con seguimiento fijo).
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`, y añade `track_origin = true` a
  `view_transition` en tu `Config\Camera6DOF.lua` (o en el configurador: *Botones* → «Y al llegar, seguir ese grupo»). No cambia
  el plugin.
- **Para probar:** con un avión en F2 o Ctrl der.+F2, vuelve a F11: la cámara debe viajar mirando al avión, llegar mirándolo y
  seguir siguiéndolo (Touch Portal debe mostrar el seguimiento activo). En los logs: «al llegar se activa el seguimiento…»
  (Export) y «seguimiento ACTIVADO (grupo de partida)» (Hook).

## v0.3.61
- **De F2 o Ctrl der.+F2 a F11, la cámara viaja mirando al avión de partida** (nueva opción `view_transition.look_origin`,
  activada en el archivo del paquete). Durante el viaje mira al avión que estabas viendo (al centro de su grupo si tiene varios
  aviones), como si la recolocaras, y en el último 30 % gira hacia la orientación de F11. Vale para la vuelta a tu F11 de antes y
  para cualquier transición hacia F11 desde esas vistas. `false` = giro directo, como antes.
- Al terminar una transición hacia F2, el mod vuelve a darle a DCS su posición hasta que la F2 llega a su sitio (antes, solo medio
  segundo si se cancelaba) y lo anota en el log: «F2 tras un viaje de … m: en su sitio (camara a … m del avion)».
- Hacia F2 sigue habiendo transición solo desde 200 m o menos: en DCS 2.9.31 la F2 sigue con retraso la posición que le da el
  mod, y en un viaje largo la imagen saldría hacia la F11 y volvería.
- **Para instalar:** copia la carpeta `Scripts`, el nuevo `Camera6DOF-Configurador.html` y añade `look_origin = true` a
  `view_transition` en tu `Config\Camera6DOF.lua` (o actívalo en el configurador: *Botones* → «Hacia F11, mirar al avión de
  partida»). No cambia el plugin.
- **Para probar:** en F2 o Ctrl der.+F2 con un avión, vuelve a F11: la cámara debe ir hacia tu F11 sin dejar de mirar al avión y
  girar al final. Prueba también `duration = 1.5` y `2` (deja `duration_long` en 2,5 o más).

## v0.3.60
- **De F2 a F11, vuelta suave a tu F11 de antes.** Igual que desde Ctrl der.+F2: al pasar de F11 a F2 el mod guarda la posición
  de F11 y, al volver a F11, la cámara viaja suave hasta ella. No vuelve si DCS lleva la cámara libre a otro sitio al entrar en
  F11, ni al volver desde la cabina.
- **Configurador: nueva pestaña «Marcadores» (editor de marcadores).** La lista de marcadores guardados sale de la pestaña del
  mod y pasa aquí, con edición a mano de coordenadas (metros), rumbo, cabeceo y FOV; el campo «Formato DCS (km)» para pegar o
  copiar posiciones del juego; orden con ↑/↓ (el número es el de «Ir a marcador N»); añadir, duplicar y quitar marcadores;
  archivos nuevos para otros mapas o unidades; importar y exportar. Los cambios no se escriben hasta «Guardar» / «Guardar todo»
  (Ctrl+S); sin carpeta conectada, «Guardar» descarga el archivo.
- **Para instalar:** copia la carpeta `Scripts` y el nuevo `Camera6DOF-Configurador.html`. No cambia la configuración ni el plugin.
- **Para probar:** F11 → F2 → F11 (con Touch Portal o teclado): la cámara debe volver volando a donde la tenías (en el log:
  «vuelta a la camara libre de antes de F2»). En el configurador, pestaña Marcadores: cambia la altitud o el orden de un
  marcador, guarda y salta a él en F11 con «Ir a marcador N»; crea un mapa nuevo y expórtalo.

## v0.3.59
- **Nuevo: Ir a marcador N.** Nueva acción de Touch Portal «Ir a marcador N (cámara libre F11)»: salta directamente al marcador
  que elijas por su número (el de la lista: `2/5` en pantalla, o el orden del configurador), sin pasar por los demás. Así puedes
  tener un botón por cada vista guardada. Si no estás en F11, entra antes en F11 y luego viaja al marcador con la transición de
  `bookmarks.duration`. Si el marcador no existe, avisa («No existe el marcador 7 (hay 5)») y no mueve la cámara. Solo para la
  cámara libre: en la vista de objeto los saltos los hace DCS. Orden remota nueva: `C6R1 <ms> bm_goto <N>`.
- **Para instalar:** copia la carpeta `Scripts` y **reimporta el plugin de Touch Portal** (`TouchPortal\Camera6DOF.tpp`, v13). No
  cambia la configuración.
- **Para probar:** guarda varios marcadores en F11 y crea un botón por marcador con la acción «Ir a marcador N» (campo número:
  1, 2, 3…). Púlsalos en cualquier orden: la cámara debe viajar a cada uno. Desde F2 o Ctrl der.+F2, el botón debe entrar en F11
  y luego ir al marcador. En `Camera6DOF_Hook.log`: «boton remoto: ir a marcador N».

## v0.3.58
- **De Ctrl der.+F2 a F11, vuelta suave a tu F11 de antes.** Al pasar de F11 a la vista de objeto el mod guarda la posición de
  F11; al volver a F11 desde la vista de objeto, la cámara viaja suave hasta esa posición (antes se quedaba donde estaba la
  cámara de objeto). Usa la duración de `view_transition` (más larga cuanto más lejos) y, a más de `max_distance`, va de golpe.
  Solo al volver desde la vista de objeto; de F2 a F11 no cambia nada.
- **Para instalar:** copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** coloca la cámara en F11, pasa a Ctrl der.+F2 y vuelve a F11 (con Touch Portal o con el teclado): debe volver
  volando a donde la tenías. En el log: «vuelta a la camara libre de antes de la vista de objeto».

## v0.3.57
- **Corregido de raíz: Ctrl der.+F2 desde Touch Portal en F11.** No era la distancia: en todos los logs, Ctrl der.+F2 con el botón
  entraba 12 de 14 veces cuando se había entrado en F11 con la tecla y 0 de 60 cuando se había entrado con el botón F11 del mod.
  El mod usaba «F11 Airport free camera» (la F11 del perfil por defecto de DCS), que lleva la cámara a un aeropuerto (los saltos
  de 126 km) y pierde el objeto de F2. Ahora la vista F11 del mod es «F11 Jump to free camera» (`iCommandViewFreeJump`): entra
  desde la vista actual, como tu tecla F11. `views.codes.free` lo puede cambiar.
- **Quitado el vuelo F11 → objeto** de la v0.3.55/0.3.56: Ctrl der.+F2 va siempre al último objeto elegido en F2, así que no hacía
  falta y volaba hacia un avión que podía no ser ese.
- La búsqueda de comandos por tecla ahora lee los modificadores (Ctrl, Alt…; en DCS se llaman *reformers*). Antes los ignoraba y
  se quedaba con el primer comando de cada tecla.
- **Para instalar:** copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** con Touch Portal, pasa de F2 a F11 (no debe saltar a un aeropuerto, sino viajar desde donde estás) y de F11 a
  Ctrl der.+F2 (debe entrar en el último avión de F2, con transición). En `Camera6DOF_Commands.log` debe salir
  «vista free: iCommandViewFreeJump = 158».

## v0.3.56
- **F11 → Ctrl der.+F2 con Touch Portal:** en la v0.3.55 la cámara se acercaba volando pero DCS casi nunca entraba en la vista de
  objeto, mientras que con el teclado entra incluso a más de 1 km. En los logs, todos los intentos que funcionaron con el botón
  fueron con la cámara quieta; tras el vuelo, el mod pulsaba en el mismo fotograma en que colocaba la cámara. Ahora, al llegar,
  la cámara se queda quieta 0,3 s (ni ejes, ni seguimiento, ni nivelado, ni cámara en mano) y luego pulsa; si DCS no entra en
  0,6 s, lo reintenta hasta 3 veces. Queda en `Camera6DOF_Export.log` («intento N», «DCS entro en la vista de objeto» o
  «no entro… tras 3 intentos»).
- **Para instalar:** copia la carpeta `Scripts`. No cambia la configuración ni el plugin.
- **Para probar:** en F11 lejos de los aviones, pulsa Ctrl der.+F2 en Touch Portal varias veces y envía `Camera6DOF_Export.log`
  (con las líneas «intento» se ve si funciona y a la cuántas).

## v0.3.55
- **F11 → Ctrl der.+F2 suave, también desde lejos.** DCS solo entra en la vista de objeto desde F11 si hay un avión cerca de la
  cámara: desde lejos no hacía nada (en el log, Ctrl der.+F2 pulsado once veces sin cambiar de vista). Ahora, con el botón del mod
  (mando o Touch Portal), si el avión está a más de 150 m la cámara vuela antes, suave y mirándolo, hasta unos 120 m del avión
  que sigues o del grupo más cercano, y entonces entra; el último tramo es la transición entre vistas. Con la tecla de DCS no hay
  vuelo.
- **Avión anterior en F2 mucho más rápido.** Como DCS no tiene «avión anterior», el mod pulsa F2 hasta dar la vuelta. La pausa
  entre pulsaciones baja de 0,4 s a 0,1 s (`views.aircraft_gap`; ahora se puede bajar hasta 0,05 s en el configurador).
- **Para instalar:** copia la carpeta `Scripts`. En tu `Config\Camera6DOF.lua` añade `aircraft_gap = 0.1` dentro de `views`:
  `views = { next_aircraft = { src = 'JOY_BTN2' }, prev_aircraft = { src = 'JOY_BTN1' }, aircraft_gap = 0.1 },`
  (o con el configurador nuevo). El plugin de Touch Portal no cambia.
- **Para probar:** en F11 lejos de los aviones pulsa Ctrl der.+F2 en Touch Portal: la cámara debe acercarse volando y entrar en la
  vista de objeto. En F2, *avión anterior*: debe llegar casi al momento. Si se salta el grupo o se pasa, sube `aircraft_gap` a 0,15.

## v0.3.54
- **Mapa (F10): el mod vuelve a no hacer nada** (como en la v0.3.50): ni mueve la cámara, ni cambia el zoom, ni hace transiciones.
- **Corregido otra vez: la F2 se quedaba lejos del avión** en algunos cambios desde F11 (y al pulsar F2 estando ya en F2). En
  DCS 2.9.31 la F2 se queda con la posición que le da el mod como su distancia al avión y la sigue con retraso. Había tres
  momentos en que el mod le daba una posición lejana:
  - mientras espera el aviso del cambio de vista aguantaba la pose anterior;
  - al llegar el aviso volvía a empezar y tomaba como destino la F2 ya desplazada;
  - al pulsar F2 en F2 (cambio de avión de DCS) también aguantaba la pose anterior.
  Ahora: desde F2 no se aguanta nada; hacia F2 solo hay transición desde cerca (200 m como mucho) y, si no la hay, el mod vuelve a
  fijar la F2 de DCS durante medio segundo. Desde F2 hacia F11 o la vista de objeto la transición sigue igual.
- **Para instalar:** copia la carpeta `Scripts`. No cambia la configuración ni el plugin de Touch Portal.
- **Para probar:** pasa muchas veces de F11 (lejos y cerca del avión) a F2, y pulsa F2 estando en F2: la F2 debe quedar siempre a
  su distancia. En el mapa el mando no debe hacer nada. Si la F2 se aleja, envía `Camera6DOF_Export.log`.

## v0.3.53
- **Corregido: al pasar de F11 a F2 la cámara F2 se quedaba cada vez más lejos del avión** (en el log: 30 m, 2,3 km, 2,6 km,
  3,1 km…). En DCS 2.9.31 la F2 acepta la posición que le da el mod (la guarda como su distancia al avión) pero apunta ella sola
  al avión. El mod veía que la orientación no era la suya, lo tomaba por «DCS no acepta la cámara», cancelaba la transición a
  medias y la F2 se quedaba donde iba el viaje.
  - Ahora, si DCS solo cambia la orientación, la transición sigue moviendo la posición y deja que DCS apunte al avión: el viaje
    se ve completo y termina a la distancia de siempre («DCS orienta la camara en esta vista…» en el log).
  - Si alguna vez hay que cancelar una transición, la cámara vuelve a la posición que eligió DCS.
- **Para instalar:** copia la carpeta `Scripts`. No cambia la configuración ni el plugin de Touch Portal.
- **Para probar:** pasa varias veces de F11 a F2 y vuelta: la F2 debe quedar siempre a la misma distancia del avión y el viaje
  verse suave. Envía `Camera6DOF_Export.log` si ves «transicion cancelada».

## v0.3.52
- **Corregido: el mapa (F10) temblaba al empezar la misión.** Al abrirse, DCS anima la cámara del mapa (saltos de kilómetros entre
  fotogramas) y, si el mando tenía un eje un poco movido, el mod escribía la cámara a la vez. Ahora, en F2 y en el mapa, si DCS mueve
  la cámara a saltos por su cuenta, el mod no la toca hasta medio segundo después del último salto («DCS mueve la camara por su
  cuenta; el mod espera…» en `Camera6DOF_Export.log`).
- **Transición suave en más casos:**
  - Viajes largos: la distancia máxima pasa de 3 km a 20 km y los viajes de más de 1 km tardan más, hasta 2,5 s a 20 km
    (opción nueva `view_transition.duration_long`; configurador → *Botones* → «Vistas y cambio de avión»).
  - F2 lejos de cualquier avión (vista de otro objeto o cámara alejada): antes se tomaba por la cabina y cortaba; ahora viaja,
    pegada al objeto más cercano. Solo la cabina de verdad (a menos de `external_min_distance` de un avión) corta.
- **Para instalar:** copia la carpeta `Scripts`. En tu `Config\Camera6DOF.lua` cambia la línea de `view_transition` por
  `view_transition = { duration = 0.8, duration_long = 2.5, max_distance = 20000 },` (o hazlo con el configurador nuevo).
  El plugin de Touch Portal no cambia.
- **Para probar:** empieza una misión en el mapa con el mando tocado: no debe temblar. Cambia entre F11 y F2 con la cámara lejos
  (más de 3 km): ahora viaja, algo más despacio. Entra en F2 de un avión lejano o de otro objeto desde F11.

## v0.3.51
- **Corregido: la cámara temblaba al cambiar de vista** (F11 ↔ F2 ↔ Ctrl der.+F2). Desde DCS 2.9.31, en algunas vistas DCS vuelve a
  poner su propia cámara en cada fotograma y no acepta la del mod. La transición suave lo tomaba por otro cambio de vista y volvía a
  empezar sin parar (en el log, decenas de «transicion de vista: free -> none» en el mismo segundo). Ahora solo empieza otra transición
  si de verdad hay otro cambio de vista; si DCS no acepta la cámara, la transición se cancela a los 0,2 s y queda la cámara de DCS.
  Queda en `Logs\Camera6DOF_Export.log` («DCS no acepta la camara del mod en esta vista…»).
- **Mapa (F10): vuelve el mando.** Los ejes y el zoom mueven el mapa como en F2. En el mapa siguen sin actuar el seguimiento, el
  nivelado, la cámara en mano, el zoom automático y las transiciones al entrar o salir.
- **Para instalar:** copia la carpeta `Scripts` (sin sobrescribir tu `Config\Camera6DOF.lua`). El plugin de Touch Portal no cambia.
- **Para probar:** cambia muchas veces entre F11, F2 y Ctrl der.+F2 (teclado y Touch Portal): no debe temblar. Si en alguna vista
  la transición no se ve, busca en `Camera6DOF_Export.log` la línea «DCS no acepta la camara» y envíamela. En F10, mueve el mapa con
  el mando y el zoom.

## v0.3.50
- **El mod no actúa en el mapa (F10)**: ni mueve la cámara, ni cambia el zoom (tampoco el automático), ni hace la transición
  suave al entrar o salir del mapa. Antes el mapa se tomaba por una vista externa (F2), porque tampoco activa ninguna capa de
  entrada y su cámara está lejos de los aviones.
- El mapa se reconoce porque la cámara mira casi en vertical hacia abajo desde más de 1000 m sobre el suelo y a más de 1500 m
  de cualquier avión. Queda en `Logs\Camera6DOF_Export.log` («mapa (F10): SI / no», con altura, ángulo y distancia).
- **Para instalar:** copia la carpeta `Scripts` (sin sobrescribir tu `Config\Camera6DOF.lua`). El plugin de Touch Portal no cambia.
- **Para probar:** entra en F10 con el mando y los pedales tocados y con seguimiento / zoom automático activos: la cámara y el
  zoom del mapa no deben cambiar. Vuelve a F2 y F11 y comprueba que todo funciona. Si algo no va, envía `Camera6DOF_Export.log`.

## v0.3.49
- El destino de Touch Portal sigue a la ventana de DCS activa: al hacer clic con el ratón (o Alt+Tab) en una instancia,
  esa pasa a ser el *destino actual*. Lo detecta el vigilante `Camera6DOF-SwitchHelper.cmd` (`%TEMP%\Camera6DOF_focus.txt`).
- Plugin de Touch Portal **v12**: ajuste *Destino = ventana de DCS activa (Sí / No)* y estado *ventana de DCS activa*.
- Página `Camera6DOF-Airshow.tpz2` (7×6) actualizada: corregido *SMOOTH TRASLACIÓN* de la instancia 1 (mandaba la orden a la
  instancia 2) y listas de opciones de la acción *Cámara* al día.

## v0.3.48
- **Encuadre de grupo** (`group_fit`) con interruptor propio, separado del zoom automático: abre el zoom lo justo para que todo
  el grupo seguido quepa en el `autozoom.fit` % central de la imagen. Sin zoom automático, vuelve al encuadre de referencia.
- Plugin de Touch Portal **v11**: opción *Encuadre de grupo* en la acción *Cámara*, con estado y evento.
- Configurador: grupo *Encuadre de grupo*; la etiqueta de las funciones sin botón dice «solo Touch Portal».

## v0.3.47
- Zoom automático: mantener todo el grupo en cámara (`autozoom.fit`, 75 %).

## v0.3.46
- Marcadores: nombre por defecto sin repetir tras borrar; escritura segura de los archivos (temporal + sustitución).
- El log del hook tiene cupo de líneas por misión (antes se quedaba mudo en sesiones largas).
- Los comandos de las vistas solo se vuelven a buscar si cambia `views.codes`.

## v0.3.45
- El mod ya no lleva valores por defecto en el código: el paquete trae `Config\Camera6DOF.lua` completo (la configuración
  real de airshow: mando `Controller`, pedales Saitek Pro, botonera VKB). Si falta, el mod lo avisa y no lo crea.
- FOV mínimo 3° en mod y configurador (límite del motor de DCS, comprobado: `View.lua`, `DCS.setCurrentFOV`, `LoForceCamera`).
- La lista de objetos del mundo se pide una vez por fotograma como mucho (menos carga en misiones grandes).

## v0.3.36 – v0.3.44
- Marcadores de F11 en el archivo nativo de DCS `terrains\CameraBookmarks<Mapa>.lua` (km, sin alabeo), con migración del formato antiguo.
- Seguimiento fijo (*sticky follow*), elección de objetivo que prefiere los grupos que se acercan, histéresis de grupo.
- Transición suave entre F2, Ctrl der.+F2 y F11; cambio de instancia que deja la ventana activa (teclado y ratón).
- Compensación del retraso del seguimiento, encuadre relativo a la imagen (`offset_frame`), salto de grupo izquierda/derecha.
- Datos del objetivo y de la aeronave en vista para Touch Portal (nombres del editor de misiones).
- Configurador: guardar `View.lua` / `Server.lua` también en la instalación de DCS.

## v0.3.27 – v0.3.35
- Control remoto por UDP (órdenes en `udp_port + 100`, estado en 47700) y plugin de Touch Portal con página *Airshow*.
- Filtro de estabilización del objetivo, cámara en mano compatible con cambios de avión, solo aeronaves en el seguimiento.

## v0.3.0 – v0.3.26
- Marcadores de cámara (F11 y *Object local camera*), zoom por campo de visión (`DCS.setCurrentFOV`), vistas externas (F2…),
  cambio de avión por nombre de grupo `Prefijo-N`, seguimiento de objetivo, zoom automático, cámara en mano, varias instancias
  de DCS con vigilante de cambio de ventana, puente hook → Export por UDP / archivo para multijugador.

## v0.1 – v0.2.x
- Primeras versiones: seis ejes con suavizado, zona muerta y curva; zoom; botones de boost, nivelado y velocidad base;
  configurador HTML con perfiles y edición de `View.lua` / `Server.lua`; funcionamiento en multijugador.
