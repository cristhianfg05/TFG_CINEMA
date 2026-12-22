# Música y proyección de las salas — 20 de diciembre de 2026

Las cuatro palancas siguen requiriendo su sala al 100 %. Al activarlas se
reproduce en bucle la música aprobada desde los altavoces frontales y laterales.
El sistema de proyección se ha retirado de `main.tscn`: no se crean decodificadores,
superficies de vídeo ni viewports de película. Los archivos originales se conservan
como fuentes; el controlador de vídeo anterior queda fuera de la escena jugable.
Las luces no cambian en este paso.

| Sala | Música asignada |
| --- | --- |
| 1 | `assets/audio/music/music_room1_02_loop.wav` |
| 2, romance | `assets/audio/music/music_room2_03.wav` |
| 3, acción | `assets/audio/music/music_room3_action_01.wav` |
| 4, miedo | `assets/audio/music/music_room4_fear_03.wav` |
| 5, final | Pendiente de construir y de elegir música propia |

El ambiente global conserva `music_room1_03.wav` y se atenúa al entrar en una sala
con música activada. La palanca de la Sala 1 inicia la variante 02 en los dos
altavoces frontales y los doce laterales. El bus Music y los niveles se mantienen.
Para preparar la copia circular de 19,197 s a partir del WAV existente se usó
`tools/audio/make_loop.py` con `--crossfade-seconds 0.0452`. El ajuste al punto
de empalme da 48 ms de fundido y una diferencia de una unidad PCM por canal.

`cinema_music_listening.gd` completa el objetivo de cada sala tras escuchar
sentado una vuelta completa del bucle musical de esa sala. La duración se lee
del stream reproducido y de su velocidad, con la sala limpia y activada.
Levantarse reinicia ese tiempo; pausar el juego lo detiene. Los textos de objetivos,
interacción de butacas y grabaciones 02/03 reflejan la nueva función musical.
Los IDs `movies_reactivated`, `movie_watched_room_XX` y la clave de guardado
`movie_watched_rooms` se conservan para mantener progreso y recompensas previas.

La señal `listening_progress` lleva ese mismo tiempo al HUD. La nota avanza desde
que el jugador se sienta y el contador redondea hacia arriba los segundos que
faltan. Al completar la escucha se ve 00:00 y la barra se desvanece. El objetivo
ya completado no vuelve a pedir una escucha al sentarse.

`CinemaScreenProjection` aplica el shader de proyección a las cuatro superficies
existentes. El grano, las rayas y la banda de interferencia son más visibles antes
de activar la palanca. Al activarla aparece un carrete giratorio con el color de
cada sala en un fundido de 0,7 s. La carga de partida restaura la señal activa.
No se añaden vídeos, texturas, geometría ni colisiones.

La basura se dibuja hasta 100 m y toda la sala actual permanece visible, incluyendo
la sala de miedo de 54 m de fondo. La creación de proxies cercanos y el límite de
cuerpos físicos no cambian. El vestíbulo y la basura individual usan la misma
distancia de dibujo ampliada.

Validación actual: `tests/cinema_music_only_smoke.gd`,
`tests/cinema_room_audio_smoke.gd` y `tests/movie_objective_copy_smoke.gd`.
Las pruebas antiguas de vídeo (`movie_playback_fixture_smoke.gd`,
`movie_system_preparation_smoke.gd`, `room_1_uploaded_video_smoke.gd`) describen
el sistema retirado y ya no validan la escena principal actual.
