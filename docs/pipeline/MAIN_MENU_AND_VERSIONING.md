# Menú principal y versión de desarrollo

Actualizado: 2026-11-08.

## Presentación

El menú usa la cabecera aprobada de La última sesión y los botones, la tipografía y los estados de foco de `scripts/menu_ui.gd`. La columna izquierda contiene el título, Continuar, Nueva partida, Ajustes, Controles, Salir del juego y la versión. Continuar se desactiva si no existe guardado. Se conserva la confirmación antes de reemplazar la única partida.

La revisión visual aplica la propuesta B aprobada: cortina granate en el lateral izquierdo, fondo negro cálido y haz de proyección tenue hacia la derecha. No lleva rótulo «Inicio» ni marco exterior dorado. Se reutilizan el PNG original del logotipo y la fuente PalaceHUD. Los botones tienen fondo carbón, borde bronce, foco dorado y estados distintos de pulsación y desactivación; estas sobreescrituras son locales al inicio, sin cambiar el tema de Ajustes, pausa o Tab.

El fondo se dibuja con `assets/pipeline/ui/main_menu/palace_projection.gdshader`: pliegues amplios, grano suave y una variación casi imperceptible del haz. No usa imágenes adicionales, luces 3D ni dependencias nuevas. El origen del haz se ajusta a la posición real del primer botón.

La derecha queda vacía y oscura, delimitada solo por cuatro esquinas discretas. Para poner una captura sin HUD, asignar una `Texture2D` a `preview_image` en la raíz de `scenes/main/main_menu.tscn`. El área conserva proporciones y recorta el exceso para cubrir su espacio. Logotipo, separación, botones y tipografía se ajustan al ancho y alto disponibles. La versión sigue debajo de las opciones.

Las flechas arriba/abajo y Tab recorren las opciones de forma circular, omitiendo Continuar cuando no existe guardado. El ratón también marca el botón. Al volver de Ajustes o Controles se recupera el foco del botón desde el que se entró.

## Versión

La fuente única de la versión mostrada es `application/config/version` en `project.godot`; el menú añade el prefijo `v` automáticamente. La versión actual es **0.2.0-alpha.1**. Se considera alpha porque la sala final y parte del contenido todavía están en desarrollo. La entrega histórica `pec2-v0.1.0` conserva su etiqueta y sus archivos publicados.

- `0.2.0`: siguiente versión de contenido respecto a la entrega PEC 2.
- `alpha.1`: primera revisión de esta etapa. Siguientes revisiones: `alpha.2`, `alpha.3`, etc.
- `beta.1`: usar cuando el contenido previsto esté completo y el trabajo se centre en validación, equilibrio y correcciones.
- La primera versión final podrá usar `1.0.0`, sin sufijo de desarrollo.

Para actualizar el número del menú, cambiar solo `config/version`. No es el `config_version` del formato del proyecto ni el `SAVE_VERSION` del guardado. Estos dos valores tienen funciones técnicas independientes.

Este cambio no genera builds, etiquetas ni releases. Los presets y el script de exportación PEC 2 siguen describiendo aquella entrega; una nueva publicación debe usar su propio nombre de paquete y metadatos Windows acordes a la versión publicada.

## Validación

Revisión de la propuesta B (2026-11-08):

- Escena ejecutada y capturada con Godot MCP; editor con 0 errores y 0 avisos.
- Inspección visual Vulkan/Forward+ en 1920 × 1080, 960 × 540, 1280 × 960 y 2560 × 1080; contenido completo y sin invadir el área de capturas.
- Comprobación de entrada real de teclado y ratón, retorno desde Ajustes/Controles, foco circular, estados con/sin guardado y cancelación del reemplazo de partida: `MAIN_MENU_PROJECTION_REVIEW_OK`.
- Regresión existente `tests/settings_menu_smoke.gd`: `SETTINGS_MENU_SMOKE_OK`, salida 0 y sin errores en stderr. Incluye ajustes, nueva partida confirmada y transición al juego.
- Guardado y preferencias aislados en `.godot/`; las capturas de revisión están en `.godot/main_menu_projection_*.png`.

Validación de la primera versión del menú (2026-11-07):

Comprobado en Godot 4.7.2, con guardados y preferencias de prueba dentro de `.godot/`, para conservar la partida real:

- `tests/settings_menu_smoke.gd`: `SETTINGS_MENU_SMOKE_OK`; ajustes, controles, teclado, confirmación de nueva partida y conservación de preferencias.
- Clic real simulado sobre Controles y retorno al mismo botón: `MAIN_MENU_MOUSE_OK`.
- Capturas mediante el puente runtime de Godot MCP a 1280 × 720 y 960 × 540: cabecera completa, opciones legibles, versión visible y derecha negra.
- Sin guardado, Continuar desactivado y Nueva partida seleccionada. Con guardado, Continuar activo y seleccionado.

El puente de entrada MCP emitió un aviso al reutilizar su evento de ratón. Se repitió la comprobación con eventos independientes, que pasó sin errores. El editor mostró `Safe save failed` durante la restauración de su diseño, también al repetir la apertura sin recursos nuevos; la importación del PNG completó y las pruebas del juego no mostraron errores de escritura. El mensaje del editor no identifica el archivo afectado, por lo que no se atribuye a una ruta concreta.
