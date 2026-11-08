# Iluminación y encendido de plafones

## Distribución

Los cuatro auditorios comparten `cinema_ceiling_plafon_grid.gd` y el modelo
`assets/pipeline/props/ceiling_plafon_gray.glb`. El pivote está en el plano de
contacto con el techo: Y=7 m en los auditorios y Y=4,4 m en las zonas de paso.

| Zona | Distribución |
| --- | --- |
| Sala 1 | 6 filas de 4 |
| Sala 2 | 6 filas de 5 |
| Sala 3 | 6 filas de 5 |
| Sala 4 | 10 filas de 3 |
| Pasillo derecho | Una línea de 5 |
| Pasillo izquierdo | Una línea de 4 |
| Entrada y vestíbulo | Una línea de 8 |
| Despacho del manager | Un plafón central |

Las zonas de paso y el despacho están iluminados desde el inicio. Los auditorios
mantienen la iluminación ambiental tenue y los plafones apagados hasta activar
su palanca.

## Secuencia de activación

`cinema_room_lights.gd` escucha `GameplayManager.room_activated`, emitida al
terminar el movimiento de la palanca. El jugador conserva el control para ir a
la sala. Las esperas iniciales permiten recorrer el camino desde el despacho:

| Sala | Espera desde la activación |
| --- | ---: |
| 1 | 8 s |
| 2 | 9 s |
| 3 | 5 s |
| 4 | 14 s |

Después se enciende una fila completa cada 0,65 s, desde la entrada hacia la
pantalla. Las salas 1 y 4 avanzan hacia -Z; las salas 2 y 3 hacia +Z. Los tiempos
son configurables en el controlador. Las esperas y la secuencia respetan la pausa.

Cada fila activa su malla con difusor emisivo y sus focos hacia abajo, y reproduce
un único sonido espacial desde el centro de la fila. El clip aprobado es el 01
de la tercera revisión: `assets/audio/sfx/world/ceiling_light_on_01.wav`, 0,55 s,
procedente de Stable Audio 3 Small-SFX local (TFLite CPU, decoder same-s, seed 601),
recortado y con el ataque suavizado. Bus `World`, volumen predeterminado -10 dB,
variación mínima de pitch (1,01) y de volumen (0,2 dB).

El estado se apoya en `activated_rooms`, ya persistido por el juego. Al continuar,
las salas activadas recuperan todas sus filas encendidas en silencio. Esto también
se aplica si se guardó durante la espera o el encendido. Una segunda señal de
activación no reinicia ni duplica la secuencia.

## Renderizado y validación

Las mallas se agrupan mediante MultiMesh. Al encender una fila, la malla encendida
reemplaza las instancias apagadas de esa fila para evitar superficies superpuestas.
Los 114 focos de auditorios y las 18 luces de paso funcionan sin sombras dinámicas.
Los focos de auditorios usan desvanecimiento por distancia a partir de 40 m.

`tests/ceiling_light_sequence_smoke.gd` prueba las cuatro palancas reales,
la espera, la pausa, el orden desde la entrada, un evento de sonido por fila,
la protección contra señales duplicadas y la restauración silenciosa al cargar.
Usa un guardado independiente bajo `.godot/`.

Validación realizada: prueba automatizada correcta, WAV validado como PCM16
estéreo a 44,1 kHz sin clipping, y ejecución Forward+ con capturas antes,
durante y después del encendido en las cuatro salas. Godot MCP no estaba
conectado en esta revisión; las capturas se obtuvieron ejecutando Godot directamente.
