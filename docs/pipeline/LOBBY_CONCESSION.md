# Puesto de palomitas del vestíbulo

Se reutilizan los GLB existentes, sin modificar sus fuentes, materiales ni importaciones:

- `assets/models/source/decoration/Palomitero.glb`: 7.022 triángulos, un material, tres texturas. Mueble con máquina, vasos y cubos de palomitas.
- `assets/models/source/decoration/MostradorPalomitas.glb`: 346 triángulos, un material, tres texturas. Mostrador rojo con encimera oscura.

`CinemaExpansionBlockout._build_concession_stand()` coloca el palomitero en `(14.95, 0, 24.08)`, junto a la pared opuesta a la entrada principal del vestíbulo, y el mostrador en `(14.95, 0, 21.55)`. Ambos miran hacia la entrada, con giro Y de 180°. El palomitero ocupa ahora unos 6,68 m de ancho y 2,34 m de alto, con escala de instancia `(2, 1.3, 1)` y la profundidad original para conservar el paso. El mostrador mantiene su posición, escala uniforme 1,6 y altura aproximada de 1,12 m. Quedan 1,22 m de paso entre ambos y acceso por los dos laterales. Las puertas de los corredores y los documentos existentes permanecen accesibles.

Cada mueble tiene una única colisión de caja que llega al suelo. No se generan colisiones trianguladas. El registro de basura reserva sus volúmenes completos, con 1,5 cm de margen, además de las comprobaciones físicas anteriores. Tras ampliar el palomitero, se excluye también toda la franja posterior de pared a pared para evitar basura inaccesible en las estrechas holguras laterales. Esto evita intersecciones de residuos inclinados entre puntos de muestreo. Se aplica también al restaurar posiciones desplazadas: si una posición guardada ahora cae dentro de un mueble, se conserva el residuo y se le asigna una posición válida. Se mantienen los 1.500 residuos del vestíbulo y sus identificadores; no se borra progreso de limpieza.

Validación: `tests/lobby_concession_smoke.gd` comprueba pared, orientación, separación, puertas, paso del jugador, colisión del mostrador, ausencia de intersecciones de los 1.500 residuos y recolocación de un residuo guardado dentro del mostrador. Resultado `LOBBY_CONCESSION_SMOKE_OK`. Regresión de las ocho zonas: `INCREMENTAL_DENSITY_SAFETY_OK`, sin fallos de suelo, densidad ni gravedad al acercarse. Escena segura `tests/lobby_concession_playtest.tscn` revisada con Godot MCP desde delante y dentro del hueco, sin errores de runtime. Capturas: `docs/pipeline/screenshots/palace_exterior/07_lobby_concession.png` y `08_lobby_staff_gap.png`.

Ampliación posterior: validación de ancho casi completo sin clipping lateral, paso conservado y recolocación de basura guardada en la holgura de la pared. LOBBY_CONCESSION_SMOKE_OK, sin errores nuevos en Godot MCP. Captura actual: docs/pipeline/screenshots/palace_exterior/09_lobby_concession_wide.png.
