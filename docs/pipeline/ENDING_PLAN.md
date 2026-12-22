# Cierre del Palace — decisiones confirmadas el 11/11/2026

1. La grabación 18 se descubre al poseer las tres fotos y el documento 11. La salida se habilitará únicamente al terminar su reproducción. La persiana no se abrirá automáticamente.
2. El jugador debe acercarse a la entrada principal y pulsar E para abrirla. Reutilizar la persiana existente y su arquitectura; añadir el adaptador de interacción y persistencia que corresponda.
3. Exterior pequeño y soleado: acera, calzada y edificios simples al fondo. Movimiento y cámara libres hasta terminar de leer el documento de Clara.
4. Fachada de piedra húmeda bajo la lluvia nocturna. Cartel PALACE 3D creado con Blender MCP, siguiendo el arco, escalones, borde granate y dorado y abanico superior de las fotos aprobadas. Letras crema con relieve. Inicialmente apagado.
5. Documento 12 en la pared exterior junto a la entrada. Recogerlo no inicia la cinemática: debe leerse y cerrarse. Evitar que cambiar de pestaña o cerrar sin haberlo leído permita saltar la condición.
6. Secuencia nocturna con lluvia, dos o tres pasos por la acera, giro hacia el cine, parpadeo irregular del cartel, 1,45 s de encendido estable y un fundido de 1,05 s a créditos. Dura unos 7,4 s. HUD oculto y TAB bloqueado; ESC disponible. Después, regresar al menú principal.
7. Continuar tras finalizar devuelve al punto anterior a abrir la persiana, conservando el progreso de limpieza y los descubrimientos. Mantener un único slot; guardar el estado anterior a la salida sin perder la marca de final completado.
8. Créditos: autor confirmado Cristhian Fajardo Gil. Bloque de herramientas aprobado el 11/11/2026 e integrado. No hay más personas confirmadas por ahora.

## Paso completado: créditos y música

Elegida la opción 02, «Salir al sol», de Stable Audio 3 Small-Music / same-s local CPU (semilla 111102). Se conserva el original y el preview en `audio_source/`. Versión circular en `assets/audio/music/ending_piano_02.wav`: 37,210 s, crossfade de 2 s, WAV PCM16 estéreo 44,1 kHz, pico 13450/32767 y salto de unión de 63 unidades PCM. Preparación reproducible mediante `tools/audio/prepare_ending_piano_loop.py`.

`EndingMusicTrack.ensure_started(tree)` crea un reproductor en la raíz, bus Music, que sobrevive al cambio de escena. La llamada es idempotente: entrar en `scenes/ui/ending_credits.tscn` no reinicia el tema que comenzó en la futura cinemática. Se desvanece y libera al volver al menú. No hay un autoload nuevo.

Los créditos muestran seis tarjetas con fundidos durante 43,5 s. Dieciséis modelos existentes (herramientas, bolsa, basura, figuras y las tres fotos) caen y giran por los laterales, con un rebote breve y reciclado. Un único SubViewport a media resolución, sin scripts jugables, luces con sombras ni cuerpos físicos nuevos. El texto ocupa una zona central protegida. ESC permite regresar al menú con fundido. La opción «Créditos» del inicio permite revisarlos sin alterar la partida.

Validación: `tests/ending_credits_smoke.gd` verifica continuidad de reproductor/posición tras retirar la escena anterior, loop y bus, tarjetas, 16 actores fuera del centro, ausencia de rigid bodies, ajuste al viewport y final automático con limpieza de música. Resultado `ENDING_CREDITS_SMOKE_OK`. Capturas gráficas con `tests/ending_credits_capture.gd` en `docs/pipeline/screenshots/ending_credits/`; ejecución e inspección Godot MCP sin errores nuevos.

Exterior, cartel 3D y apertura manual de la persiana tras terminar la 18 implementados: ver `docs/pipeline/PALACE_EXTERIOR.md`.

## Paso completado: lectura de Clara, despedida y continuidad

`PalaceEnding` en la escena principal escucha `UpgradeMenu.document_reader_dismissed`. Solo se emite al cerrar realmente el lector con un documento leído seleccionado; los cambios de pestaña siguen usando el evento de documentos anterior para las grabaciones. El final requiere Doc12 encontrado y leído, grabación 18 terminada, persiana abierta y jugador en el exterior. Recoger la nota, abrirla desde dentro o cambiar de pestaña no dispara la secuencia.

`scripts/palace_ending_controller.gd` bloquea el control, oculta HUD, herramientas, notificaciones y subtítulos y mantiene ESC. La caminata dura 2,1 s y termina en la acera `(14.75, 0.015, -20)`, con un movimiento de cámara muy leve. El giro dura 1,35 s, con la mirada elevada 28°. Tres intentos breves e irregulares encienden el cartel; queda fijo 1,45 s y comienza el fundido de 1,05 s. La emisión y tres luces cálidas sin sombras afectan exclusivamente a la capa exterior. No se añade un nuevo modelo ni se altera la iluminación interior.

El piano 02 comienza al cerrar la carta, mientras música e interferencias del cine desaparecen suavemente. El mismo reproductor de raíz pasa a créditos, conservando la posición de reproducción. ESC pausa tanto la caminata y el parpadeo como la música. Salir al menú desde pausa retira ese reproductor para evitar que quede sonando en el inicio.

Guardado v16, compatible con v15 y anteriores: `ending_checkpoint_ready` se arma al abrir manualmente la salida tras escuchar la 18; `ending_completed` se registra al terminar el fundido. La posición cinematográfica no sustituye el punto de retorno: Continuar conserva limpieza, compras, documentos, fotos y grabaciones y coloca al jugador dentro ante la persiana cerrada. Omite la introducción sentada. La nota ya recogida puede releerse desde el diario, fuera, para repetir el final.

Validación: `tests/palace_ending_smoke.gd` comprueba las condiciones de inicio, cambio de pestaña, HUD/control/TAB, pausa ESC, encendido previo al fundido, caminata corta, créditos con el mismo reproductor, guardado y recarga en el punto interior, repetición con Doc12 ya leído y limpieza del audio al abandonar la secuencia. Resultado `PALACE_ENDING_SMOKE_OK`. Regresiones `PALACE_EXTERIOR_SMOKE_OK` y `FINAL_MEMORIES_SMOKE_OK`. Inspección visual mediante Godot MCP de la versión corta y paso a créditos, sin errores ni warnings de runtime. Evidencia: `docs/pipeline/screenshots/palace_exterior/05_ending_palace_lit.png`.

## Acceso a créditos desde el inicio

La opción «Créditos» del menú principal permanece oculta hasta completar el juego al menos una vez. El final registra un desbloqueo permanente en la sección `progress` de las preferencias (`game_completed_once`), independiente del único slot de partida. Nueva partida y restablecer ajustes no lo eliminan. Los guardados anteriores con `ending_completed=true` lo migran al volver al menú. `tests/credits_unlock_smoke.gd` valida ocultación, migración, persistencia tras borrar el slot, recarga de preferencias y una nueva partida sin finalizar (`CREDITS_UNLOCK_SMOKE_OK`).

## Bloque de herramientas aprobado

Un videojuego de Cristhian Fajardo Gil

Herramientas utilizadas
- Motor de juego: Godot Engine.
- Modelado y preparación 3D: Blender; Meshy para parte de los modelos.
- Asistencia en programación y producción: OpenAI Codex.
- Generación de imágenes: herramientas de imagen de OpenAI.
- Generación local de música y efectos: Stable Audio 3, de Stability AI.

El bloque explica las funciones de las herramientas. Las atribuciones concretas de recursos, autores y licencias se conservan aparte en el registro de procedencia; no se sustituyen por este texto.

Fuentes consultadas el 11/11/2026:
- UOC: https://uoc2thefuture.uoc.edu/es/recursos-conozco/citar-ia-trabajos-academicos/
- Meshy: https://help.meshy.ai/en/articles/10137554-what-is-the-ownership-of-the-generated-models
- Stable Audio local: https://kb.stability.ai/knowledge-base/stable-audio-commerical-and-usage-licensing
