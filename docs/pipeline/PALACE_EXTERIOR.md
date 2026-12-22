# Calle, fachada y salida manual del Palace — 11/11/2026

## Alcance implementado

Se añade un exterior compacto directamente unido a la entrada existente, sin teletransporte ni desplazamiento de las salas. Calle de unos 46 m de longitud, acera delante del Palace, calzada, acera opuesta y edificios modulados con locales, persianas y balcones. Una continuación entre edificios gira a la derecha por detrás del ala del cine. El ala de Miedo alcanza z=-39: la calle termina contra su lateral y se prolonga al oeste para respetar esa planta. Los edificios y muros extremos cierran físicamente el espacio, con suelo bajo toda la zona transitable.

La fachada combina piedra de tono crema, juntas, manchas de humedad y desgaste procedural, zócalo, divisiones verticales sencillas, marco y marquesina. Las pieles exteriores quedan separadas de los muros existentes para evitar caras coplanares. La nota de Clara (`Doc12`) se ha adelantado a la cara exterior de esta fachada y puede recogerse desde fuera.

Al abrir la persiana se activa la iluminación nocturna en la capa exterior (`1 << 10`). La luna azul contrasta con las farolas cálidas y dos luces bajo la marquesina que permiten leer la nota de Clara. Se conserva la energía ambiental interior de 0,22 y la luz principal existente de 0,08. El cielo sustituye al fondo negro del WorldEnvironment; no se cambia la fuente de luz ambiental del cine. El HUD muestra «EXTERIOR — PALACE» y oculta el porcentaje de limpieza fuera, sin añadir una zona de basura ni recompensas.

La piedra del Palace, el ladrillo de los comercios y el cielo de tormenta comparten una textura de ruido de 256 × 256. Las ventanas alternan estancias encendidas y apagadas, cortinas y persianas. La lluvia se dibuja en un único `MultiMesh` de 4400 gotas, con una zona protegida bajo la marquesina. El pavimento combina ondulaciones y reflejos simulados de las luces. La lluvia y las ondas se detienen al pausar. Se conserva el piano de la despedida.

## Cartel 3D

Modelado con Blender MCP a partir de la foto aprobada: arco, escalones, borde granate/dorado, abanico de tres piezas y letras PALACE con volumen. Ancho 6,4 m, altura 2,31 m, fondo aproximado de 0,33 m. 1.372 triángulos, cuatro materiales, sin texturas externas. Normales revisadas y transforms aplicados. Pivote en el centro de la placa posterior. Colisión sencilla de caja, sin trimesh.

Fuente: `art_source/blender/palace_exterior_sign.blend`; script: `palace_exterior_sign_build.py`; GLB: `assets/pipeline/props/palace_exterior_sign.glb`. Tipografía del sistema convertida a geometría; no se distribuye el archivo de fuente. La inspección visual se hizo en Blender y después en Godot.

`palace_exterior_sign.gd` conserva materiales privados para letras y dorados. El cartel empieza apagado; `set_lit(true)` prepara su encendido futuro sin modificar el GLB ni los materiales compartidos.

## Persiana

Se conserva `CinemaExpansionBlockout/LobbyMainEntranceShutter` y su animación. Un área de interacción hermana, `PalaceManualExit`, resuelve la acción E del controlador existente. No hay apertura automática al cambiar el progreso.

- Antes de descubrir la 18: cerrada.
- Durante la 18: cerrada; pide escuchar la grabación.
- Cuando `is_recording_heard("18")` pasa a verdadero: ofrece `[E] Abrir la persiana de entrada`.
- E, cerca de la puerta: reproduce la animación y el sonido de persiana existente una sola vez, retira el bloqueo físico al terminar y emite `exit_opened` para conectar el siguiente paso.
- La condición de desbloqueo se conserva mediante el estado de grabaciones ya guardado. Cargar una partida no abre la puerta automáticamente.

## Validación de la versión diurna

`tests/palace_exterior_smoke.gd`: bloqueo previo, descubrimiento frente a final de la 18, ausencia de apertura automática, raycast del jugador y prompt E, animación y colisión, paso por el hueco, suelo exterior, límites, acceso a Doc12 desde fuera y bloqueo desde dentro, cartel inicialmente apagado y materiales encendibles, máscaras de iluminación y persistencia del desbloqueo. Resultado `PALACE_EXTERIOR_SMOKE_OK`, sin errores de runtime en la prueba final.

`tests/palace_exterior_playtest.tscn`: escena segura con guardado aislado, empieza ante la persiana con la 18 marcada como escuchada. Ejecutada en Godot MCP; se usó la acción interact para abrir y se caminó hasta el exterior, girando después hacia la fachada. Output sin errores nuevos. Una muestra en esa vista dio 145 FPS y 331 draw calls; es una observación puntual en Intel Arc 130V a 1920×1080, no una comparación antes/después ni garantía de mínimo rendimiento.

`tests/palace_exterior_capture.gd`: cuatro capturas diurnas originales a 1600×900 sin HUD, en `docs/pipeline/screenshots/palace_exterior/`. En el cierre de la captura gráfica persisten los avisos de dos ImageTexture y cuatro RIDs de textura ya observados en capturas previas; no aparecen durante el recorrido. El error de la primera rampa convexa quedó eliminado al sustituirla por dos cajas inclinadas de colisión simple.

## Despedida integrada

La lectura y cierre de Doc12 ya conecta con la caminata corta, el giro, el encendido irregular del cartel, 1,45 s de iluminación estable y un fundido de 1,05 s a créditos. Piano 02 continuo entre escenas, pausa con ESC y guardado v16 con retorno de Continuar al interior, ante la persiana cerrada. Ver `docs/pipeline/ENDING_PLAN.md` para condiciones, tiempos y validación. La prueba gráfica `tests/palace_exterior_capture.gd` genera las vistas nocturnas a 1600 × 900 en `.godot/palace_night/`. Usa un guardado aislado y simula la limpieza completa para los dos últimos planos.

## Revisión previa de la calle diurna y límites de movimiento

Los edificios conservan colisiones sencillas de caja; sus visuales usan tres módulos originales creados e inspeccionados con Blender MCP. Se alternan fachadas salvia, ocre y rosadas, dos plantas superiores con persianas y balcones, locales de barrio, toldos, cornisas, tejados, chimeneas y bajantes. Dos módulos adicionales visten el fondo oeste. Uno de los cinco edificios originales se traslada al fondo para abrir el ramal, y dos fachadas adicionales prolongan el barrio tras la curva. Los escaparates son opacos y los locales no son accesibles.

Fuentes: `art_source/blender/palace_street/build_palace_street.py` y `palace_street_kit.blend`. Entregas: `assets/pipeline/environment/palace_street/`. Dimensiones base: fachada de unos 8,3 × 12 × 7,4 m, pivote a nivel del suelo; frente -Y en Blender / +Z en Godot. Geometría validada antes de exportar, transforms de malla aplicados y sin texturas externas ni dependencia de fuentes de sistema. El texto de los comercios usa la fuente integrada de Blender convertida a geometría.

| Módulo | Triángulos | Materiales |
| --- | ---: | ---: |
| Fachada salvia | 3.178 | 8 |
| Fachada ocre | 3.330 | 8 |
| Fachada rosada | 3.132 | 8 |
| Barandilla | 280 | 2 |
| Farola | 224 | 2 |
| Jardinera | 196 | 5 |

Las fachadas quedan dentro del presupuesto de prop grande de 6.000 triángulos por módulo. Se comparten recursos y materiales al repetirlas. Las farolas son visuales sin luces añadidas, las jardineras usan geometría opaca y no hay partículas ni cuerpos rígidos nuevos. El banco reutiliza `assets/models/source/general/Banco.glb`. Paso de peatones, desagües, bandas y pilastras del Palace completan la calle. Se reutiliza la imagen aprobada de cine cerrado para los avisos exteriores.

La zona transitable se reduce al espacio junto a la entrada: aproximadamente x=7,5..18,5 y z=-21,5..-15,3. Seis tramos de barandilla señalan los límites al oeste y hacia la calzada; sus colisiones simples se prolongan hasta 4 m para evitar que se puedan saltar. El ala del cine cierra el lado este. El jugador conserva movimiento libre dentro de esta zona y puede volver al interior: no se altera su controlador, no se limita la cámara y no se aplica teletransporte. La nota de Clara y el destino de la caminata final `(14.75, -20)` quedan dentro de los límites y su trayectoria directa no atraviesa muebles ni barreras.

Se conserva la capa exterior 1024. El relleno de cielo se orienta al lado contrario del sol para dar lectura a las fachadas sombreadas, sin alterar la iluminación interior. Validaciones: `PALACE_EXTERIOR_SMOKE_OK` comprueba paso, nota, cinco fachadas, farolas, barandillas, bloqueo del movimiento y del salto y camino final libre; `PALACE_ENDING_SMOKE_OK` comprueba la secuencia completa y el guardado. Godot MCP no reporta errores nuevos. Una muestra a 1920×1080 en Intel Arc 130V dio 145 FPS y 316 draw calls en la vista de calle: observación puntual, sin garantizar un mínimo ni representar una comparación de rendimiento. Capturas de la revisión en `docs/pipeline/screenshots/palace_street/`.

La pared del Palace a la derecha al salir lleva el mismo zócalo, molduras, cornisas y pilastras que la fachada frontal, más tres avisos enmarcados. La calle se prolonga por una abertura real junto al ala del cine y gira a la derecha detrás de ella: calzada, aceras, bordillos y marcas curvas conectados. La prueba comprueba suelo continuo y ausencia de edificios bloqueando los dos tramos del giro. Esta continuación es escenografía, fuera de la zona transitable. Captura: docs/pipeline/screenshots/palace_street/03_right_facade_and_bend.png.
