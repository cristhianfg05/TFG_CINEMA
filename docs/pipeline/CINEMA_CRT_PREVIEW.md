# Cámara CRT: monitor viejo del Palace

2026-11-10. CRT fijo aprobado: escenario, HUD, herramientas y diario Tab.

- `scenes/effects/cinema_crt.tscn` se instancia únicamente en `main.tscn`.
- CanvasLayer 60 procesa escenario, herramientas, HUD, grabaciones y diario Tab.
  Al abrir pausa, tienda o recreativa pasa a capa 1. El diario sí queda dentro del
  filtro, incluso cuando su sección pausa el juego.
  BackBufferCopy captura explícitamente las capas previas al filtro.
- El modo completo reserva un margen del 4 % para que los indicadores de esquina
  no queden recortados por el cristal curvado. El centro de apuntado no se desplaza.
- Shader original procedural: curvatura centrada en la retícula, cristal redondeado,
  scanlines adaptadas a resolución, tinte dorado, separación cromática periférica,
  viñeta, suciedad estática en el borde y grano leve. Banda luminosa lenta sin flashes.
- No necesita texturas externas. Parámetros editables en `cinema_crt.gdshader`
  o como overrides del ShaderMaterial de la escena.
- Eliminados los conmutadores F9 y F10.
- Tab muestra únicamente el archivo centrado sobre fondo opaco. Oculta el HUD,
  herramientas y contador flotante mientras está abierto, restaurando su estado
  anterior al cerrarlo. Las grabaciones quedan detrás del fondo del diario.
- Los eventos de ratón de Tab se transforman con la misma curvatura e inset que el
  shader antes de llegar a los controles. El cursor sigue en la posición física;
  clics, movimiento y rueda apuntan al contenido visualmente desplazado.
- `tests/cinema_crt_visual_capture.gd` abre la escena real con archivos de prueba
  bajo `.godot`, comprueba capas, ocultación/restauración del HUD, clic sobre una
  pestaña curvada, cierre con Tab desde una sección pausada y eliminación de los
  conmutadores. Guarda `crt_preview_on.png` y `crt_preview_archive.png`.

La referencia generada es una guía artística, no una captura que garantice el
mismo resultado en todas las salas. La intensidad debe revisarse jugando a recoger
residuos en zonas oscuras.

Validación: Godot 4.7.2, Forward+/Vulkan, Intel Arc 130V, 1280×720.
Capturas reales en `screenshots/crt/`.
La ejecución de control `--baseline`, que elimina el filtro antes de dibujar,
produce los mismos avisos al cerrar (dos ImageTexture y cuatro RID Texture);
son previos al efecto. Sin errores nuevos de compilación ni durante la prueba.
Godot MCP no estaba conectado; comprobación realizada con el ejecutable local.

Las capturas `preview_hud.png` y `preview_world_only.png` documentan la comparación
anterior a la elección definitiva; ya no hay un modo de comparación en el juego.
