# Correcciones de interacción y primeros usos — 7 de noviembre de 2026

## Bolsas junto a los muros

Crear una bolsa consultaba el suelo, pero no comprobaba su volumen contra las
paredes. Ahora reutiliza las comprobaciones de soltar/lanzar: esfera del saco,
margen de seguridad y rayo desde el jugador que impide colocarlo al otro lado
de un muro. Si delante no cabe, busca a los lados o detrás; si no existe una
posición accesible, cancela sin consumir basura ni valor acumulado.

Se aplica a la geometría de todas las zonas, sin excepciones por sala. Se
conserva la detección continua de colisiones al lanzar. Al cargar una partida,
las bolsas permanecen congeladas hasta que las paredes están registradas en
física: las que solapan geometría se recolocan en un punto accesible, conservando
su contenido. Una bolsa ya guardada al otro lado de un muro, pero sin solaparlo,
no puede identificarse como incorrecta mediante esta comprobación.

## Tirones al recoger documentos y activar el Ojo

- El material de enfoque del documento y los avisos de documento/objetivo se
  dibujan una vez en viewports fuera de pantalla durante el arranque. No se
  descubre contenido ni se reproduce sonido durante esta preparación.
- La liberación del primer documento enfocado provocaba otro bloqueo de render.
  Al recogerlo se oculta, pierde sus capas de interacción, sale del grupo de
  documentos y se desactiva su procesamiento. Sus recursos se liberan con la
  escena, no durante la recogida. Solo se conservan los pocos documentos de esa
  partida; al cargar, los ya recogidos se eliminan durante la preparación.
- El Ojo prepara previamente su material usando los formatos MultiMesh reales
  y el MSAA del viewport. Al activarlo solo modifica los lotes de la sala
  afectada; al cambiar de sala también limpia los de la anterior.
- Documento y Ojo marcan el progreso pendiente. El autoguardado toma una
  instantánea JSON en el hilo principal y escribe en segundo plano. El worker
  no accede a nodos ni a diccionarios de juego. La pausa, salida y los guardados
  explícitos esperan cualquier escritura anterior; una instantánea antigua no
  puede sobrescribir el estado más reciente. Si falla la escritura se conserva
  la marca de guardado pendiente. Se mantiene el formato de partida y el
  reemplazo mediante archivo temporal.

Los viewports de preparación se destruyen después del primer dibujo y no
añaden pases permanentes a la escena.

## Recogida agachado

Las animaciones de basura densa y de objetos físicos consultan en cada paso un
destino relativo a la cámara real. Se actualiza si el jugador se agacha, se
levanta o mueve la mirada durante el vuelo. La comprobación de visibilidad de
recogida usa también esa altura, en lugar de una altura de pie fija.

## Verificación

Godot 4.7.2, Windows, Forward+/Vulkan, Intel Arc 130V de 8 GB, viewport
1280 × 720. Partida y preferencias de pruebas separadas de las del jugador.

Pruebas completadas sin errores de runtime:

- `cleanup_feedback_regressions.gd`: sellar y lanzar junto a cuatro
  orientaciones de pared, esquina, recinto sin espacio, contenido conservado,
  recuperación de bolsa incrustada, animación al cambiar a agachado, revelado
  por sala, documento único y guardados concurrentes/salida.
- `document_sheet_smoke.gd`: modelo, enfoque, recogida y sonido aprobado.
- `incremental_update_smoke.gd`: economía, basura densa, persistencia y entrega.
- `tool_actions_and_vacuum_capture_smoke.gd`: acciones y captura de aspiradora.
- `cleanup_feedback_profile.gd`: ejecución gráfica, medidas de primeros usos y
  captura del revelado, inspeccionada visualmente.

Muestras locales de 45 intervalos entre frames después de cada acción:

| Acción | Máximo antes | Máximo después |
| --- | ---: | ---: |
| Primer documento | 84,96 ms | 29,22 ms |
| Primer Ojo | 186,90 ms | 19,62 ms |

La llamada de activación del Ojo pasó de 58,25 a 0,98 ms de CPU. Estas son
muestras de diagnóstico, no un benchmark controlado de caché fría ni una
garantía para otros equipos. No se reprodujo una pausa de un segundo en este
equipo; sí se aislaron los bloqueos de primeros usos descritos arriba.

Para repetir desde la raíz, con el alias local de Godot:

```powershell
godot --headless --path . --script tests/cleanup_feedback_regressions.gd
godot --path . --script tests/cleanup_feedback_profile.gd
```

El perfil guarda su captura en `.godot/cleanup_eye_profile.png`. Ninguna prueba
modifica la partida real, los modelos ni los sonidos existentes.

## Figuras y carga del cine — 8 de noviembre de 2026

La primera figura importada también podía bloquear el renderizador al estrenar
sus materiales. Las diez figuras se dibujan una vez en un viewport temporal al
arrancar la partida, y este se destruye después. Recoger una figura ahora la
oculta y desactiva sin liberar el GLB durante la interacción. El estado de
encontrada/vista se guarda mediante el autoguardado existente, con vaciado
obligatorio al pausar o salir. El diario conserva su vista 3D interactiva.

En una prueba aislada, la llamada a recoger la primera figura pasó de 96 ms a
1–16 ms y la apertura de su ficha consumió 8–10 ms de CPU. La prueba de los
nueve modelos en escena y su recogida terminó con `COLLECTIBLE_MODELS_SMOKE_OK`.
La vista inicial de una figura no tuvo un pico de un segundo en la prueba
gráfica, aunque la captura no deja aislar visualmente la figura de los residuos
del suelo; no se atribuye a esa muestra una validación completa del encuadre.

Al pulsar «Nueva partida» o «Continuar» se lee y construye la misma escena
principal. En este equipo, con caché y carga variables, leer sus dependencias
tardó entre 6,8 y 16,5 s, crear nodos de la escena entre 1,5 y 2,7 s y el
resto de la distribución de 6.270 residuos continuó durante los primeros
fotogramas. El tiempo de CPU medido en esa distribución fue de 0,16–0,20 s;
la mayor parte de la espera es carga de recursos y preparación gráfica, no la
lectura del JSON de la partida. El menú muestra «Preparando el cine…» antes
de iniciar la carga y «Abriendo las puertas…» al crear la escena. La carga
de recursos en segundo plano se descartó al comprobar que, con las
dependencias actuales, Godot 4.7.2 no resolvió varias precargas durante la
prueba. Reducir sustancialmente la espera requerirá separar la construcción
de las salas y la carga de recursos por zonas.
