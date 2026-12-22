# Piano del final — opción 02 aprobada e integrada

Generados el 11/11/2026 con Stable Audio 3 Small-Music (`sm-music`) y decoder `same-s`, TFLite/XNNPACK local CPU. Sin servicios de generación de pago. Se solicitaron 40 s por toma, 12 pasos, CFG 2,5, ocho hilos. Los prompts y la guía negativa se conservan completos en el manifiesto `audio_source/generated/music/final_piano/candidates.json` y en el script reproducible `generate_candidates.py`.

| Opción | Título de trabajo | Dirección solicitada | Semilla | Duración procesada |
| --- | --- | --- | ---: | ---: |
| 01 | El recuerdo | Piano solo íntimo, acordes sencillos, nostalgia cálida que se vuelve esperanzadora | 111101 | 38,429 s |
| 02 | Salir al sol | Arpegios delicados, melodía tierna y sensación de alivio | 111102 | 39,210 s |
| 03 | La última luz | Piano más espaciado, notas agudas suaves y pausas para respirar | 111103 | 39,432 s |

Fuentes intactas: `audio_source/raw/music/final_piano/ending_piano_candidate_0X.wav`. Previews: `audio_source/generated/music/final_piano/ending_piano_0X.wav`.

Procesado con `tools/audio/process_audio.py` a -20 LUFS y techo de -1,5 dBTP; se retiran solo silencios de los extremos. Entrada suave de 150 ms y salida de 1,5 s para presentar el final sin corte brusco. WAV PCM16, estéreo a 44,1 kHz. Los tres pasan `validate_audio.py`: no son silencio total y no presentan clipping de muestras. La selección artística queda a la escucha del usuario.

Los tres previews se conservan como pruebas de una pieza de despedida. El usuario eligió la 02 para el final y su continuidad durante los créditos. La versión circular de producción es `assets/audio/music/ending_piano_02.wav`, preparada a partir del raw sin modificarlo: crossfade circular de 2 s, duración 37,210 s y salto de unión de 63 unidades PCM16. Pasa `validate_audio.py`. Las opciones 01 y 03 permanecen sin integrar.

La reproducción vive en `EndingMusicTrack`, bus Music, y se conserva entre la futura cinemática y los créditos sin reiniciar el tema. Los créditos ya la usan. Fuentes, scripts, parámetros y métricas se conservan junto a los candidatos y en `ending_piano_02_integration.json`.
