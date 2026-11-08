# Menús y ajustes

## Alcance

El menú principal y la pausa comparten `scripts/settings_panel.gd`, con la fuente
PalaceHUD y la paleta carbón, burdeos y oro de la interfaz. Incluye los ajustes
imprescindibles aprobados: Audio, Pantalla, Cámara y una pantalla estática de
Controles. El progreso utiliza un único slot.

`scripts/user_settings.gd` es el autoload `UserSettings`. Conserva preferencias en
`user://cinema_cleaner_settings.cfg`, independientemente de
`user://cinema_cleaner_save.json`. Empezar una nueva partida conserva los ajustes.
El menú pide confirmación si existe progreso y selecciona inicialmente la opción
de conservarlo. Volver al menú o salir desde pausa guarda el progreso pendiente.

## Parámetros

`resources/settings/settings_catalog.gd` centraliza los valores predeterminados,
rangos, pasos, buses, resoluciones candidatas, límite de FPS y tiempo de confirmación.
Los ajustes se aplican al momento. Las escrituras de preferencias se agrupan
tras 0,3 s sin cambios, al soltar un slider o al cerrar Ajustes; así el arrastre
no realiza una escritura por movimiento ni vuelve a configurar VSync. Modo y
resolución requieren pulsar Aplicar y confirmar.

| Ajuste | Predeterminado | Rango / opciones |
| --- | --- | --- |
| Volumen general | 100 % | 0–100 %, bus Master |
| Música | 100 % | 0–100 %, bus Music |
| Efectos | 100 % | 0–100 %, bus SFX y sus hijos |
| Ambiente | 100 % | 0–100 %, bus Ambience |
| Interfaz | 100 % | 0–100 %, bus UI |
| Pantalla | Ventana | Ventana, completa exclusiva, completa sin bordes |
| Resolución | 1280 × 720 | Opciones que caben en el monitor y resolución nativa |
| VSync | Activado | Activado / desactivado |
| FPS | 60 | 30, 60, 120, sin límite |
| Brillo | 100 % | 75–130 % |
| Sensibilidad | 0,12 | 0,03–0,50 |
| Invertir vertical | Desactivado | Activado / desactivado |
| Campo de visión | 75° | 65–100° |
| Balanceo al caminar | 100 % | 0–100 %; 0 desactiva desplazamiento y giro de cámara |

El volumen modifica los buses, manteniendo la mezcla relativa de los assets. Cero
silencia el bus. La cámara recibe los ajustes al crearse y cuando cambian, incluso
durante la pausa. El brillo actúa sobre una copia del Environment de la escena;
los materiales y recursos de iluminación originales no se sobrescriben.

En ventana, la resolución cambia el tamaño de la ventana, limitado al espacio
disponible del escritorio. En pantalla completa, Godot conserva la resolución
nativa del monitor y el selector ajusta la escala de renderizado 3D; la interfaz
conserva su nitidez. El tooltip de Resolución explica este comportamiento.

El cambio de modo usa las propiedades de Window, manteniendo sincronizado el
estado de Godot con el del sistema operativo. La ventana de confirmación dispone
de 15 segundos. Cancelar, pulsar Esc, cerrar Ajustes o agotar el tiempo restaura
el modo anterior. Mientras dura la prueba, el archivo conserva el último modo
aceptado, aunque se cambie otro ajuste. Una interrupción del programa tampoco
guarda un modo de pantalla sin confirmar. El temporizador funciona en pausa.

Restablecer actúa solo sobre el apartado actual. En Pantalla deja el modo y la
resolución predeterminados seleccionados para aplicar y confirmar después.

## Controles y navegación

### Revisión visual B — 2026-11-08

Inicio y pausa utilizan el mismo panel de ajustes aprobado: consola carbón y
bronce, pestañas burdeos con selección crema, lámpara cálida superior, rejilla
lateral y un indicador con dial decorativo. `scripts/settings_panel_chrome.gd`
dibuja estos adornos con primitivas 2D y un degradado radial pequeño. No hay
luces 3D, texturas externas nuevas ni dependencias adicionales; la decoración
ignora el ratón. Se conserva PalaceHUD y el logotipo del inicio no se modifica.

El contenido y su marco se escalan juntos desde un ancho de diseño de 1440 px.
Cada apartado ocupa la altura necesaria; la posición de la cabecera permanece
fija. Las filas tienen fondo oscuro y separación fina, los valores se muestran
en recuadros de bronce y los interruptores usan un indicador crema/dorado.
El tema pertenece solo a Ajustes, incluyendo sus confirmaciones: no cambia los
botones del inicio, de la pausa ni el menú Tab.

La pantalla de Controles sigue mostrando el PNG completo. El marco decorativo
se oculta al abrirla y vuelve al regresar al apartado anterior.

El panel de ajustes está centrado horizontalmente y su altura depende del apartado.
La cabecera permanece fija al cambiar de pestaña para no desplazar los botones
bajo el cursor. Usa pestañas
burdeos con la selección en crema y borde dorado, siguiendo el menú de Tab. Los
selectores tienen anchos acordes a su contenido y Aplicar queda junto a Resolución.
Los sliders tienen un carril de 8 px, tirador de 24 × 32 px y valor destacado.
El arrastre tiene pasos de 0,001 (0,1° en FOV), mientras el teclado mantiene pasos
prácticos de 1 %, 0,01 de sensibilidad, 1° de FOV y 5 % de balanceo.

Brillo conserva el rango 75–130 % y la referencia del 100 %. Una ilustración 2D
compara el brillo original y el elegido sobre sombras y luces, usando el mismo
multiplicador del Environment. Es una guía de calibración, no una captura de la
sala; se dibuja con Godot y la paleta del HUD, sin recursos externos. Los textos
y porcentajes permanecen legibles independientemente del brillo de la escena.

La imagen final está en `assets/pipeline/ui/controls_keyboard_mouse.png`:
1920 × 1080, teclado y ratón gris claro, flechas doradas, fuente del HUD y etiquetas
en castellano. Incluye las acciones habituales y ambas recreativas. Se presenta
a pantalla completa para conservar la legibilidad; Esc o Volver regresa al menú
de origen. No muestra atajos internos de depuración.

La fuente editable es `art_source/ui/controls_diagram.gd`. Es un diagrama dibujado
con Godot que exporta el PNG, sin dependencias adicionales ni generación por IA.
Para regenerarlo desde la raíz:

```powershell
godot --path . --script art_source/ui/controls_diagram.gd
```

Las flechas y Tab recorren el foco y Enter activa los botones. Los sliders usan
izquierda/derecha. El ratón lleva el foco al control señalado, con marco dorado.
Los controles de páginas ocultas no participan en la navegación. Tab durante la
pausa no abre el archivo del juego. Esc desde Ajustes vuelve a Pausa, y otro Esc
reanuda el juego. Se conservan los flujos propios de documentos y recreativas.

## Verificación

`tests/settings_menu_smoke.gd` comprueba el bus de audio real, silencio a cero,
valores inválidos, persistencia, protección del slot antes de confirmar,
conservación al cancelar, nueva partida, FOV/sensibilidad/inversión reales,
desactivación de balanceo, brillo del Environment, retorno automático de pantalla
durante pausa, confirmación persistida y navegación Tab/Esc.

La iteración visual también se ha comprobado con arrastre real de ratón durante
pausa (61 posiciones sucesivas, sin saltos de valor), paso de teclado de 1 %,
comparación de brillo al 75/100/130 % y capturas de todos los apartados. La
configuración y el progreso de estas pruebas se mantienen aislados del usuario.

```powershell
godot --headless --path . --script tests/settings_menu_smoke.gd
```

La prueba usa archivos temporales bajo `.godot/`. El servicio admite
`CINEMA_CLEANER_TEST_SETTINGS_PATH` para aislar las preferencias y el menú utiliza
el `CINEMA_CLEANER_TEST_SAVE_PATH` existente para aislar el progreso.

Validado en Godot 4.7.2: prueba completa correcta; capturas de menú principal,
pausa, los cuatro apartados y confirmaciones; operación de sliders con teclado
durante pausa; modos de ventana, completa exclusiva y sin bordes, restauración y
VSync comprobados con el renderizador real. Revisado a 1280 × 720 y 1920 × 1080,
incluida captura mediante Godot MCP, con cero errores del editor.

Revisión visual B: `SETTINGS_MENU_SMOKE_OK` y `SETTINGS_CONSOLE_REVIEW_OK`, ambos
con salida 0 y stderr vacío. Revisión Vulkan/Forward+ de Audio, Pantalla y Cámara
a 1920 × 1080, 960 × 540 y 1280 × 960, comprobando también el retorno de Pantalla
a Audio para detectar alturas sobrantes. Sin recortes, solapamientos ni scroll
innecesario. El arrastre real de 61 posiciones a escala reducida es continuo y
llega al extremo; el teclado conserva su paso de 1 % y modifica el bus SFX real.
Comprobados brillo al 75/100/130 %, cancelación de Restablecer, restablecimiento
limitado al apartado y apertura de Controles con clic y retorno con Esc. Las
preferencias y el progreso de estas pruebas están aislados en `.godot/`.
