# CinemaCleaner: La última sesión

Proyecto de TFG: juego de limpieza en primera persona desarrollado con Godot y GDScript para Windows. Estética low-poly, cuatro salas construidas y una sala final pendiente de completar.

## Versión actual — pec2-v0.2.0-alpha.1

1. Abre la [release pec2-v0.2.0-alpha.1](https://github.com/cristhianfg05/TFG_CINEMA/releases/tag/pec2-v0.2.0-alpha.1) y descarga **pec2-v0.2.0-alpha.1-windows-x86_64.zip**.
2. Extrae el ZIP completo en una carpeta de Windows de 64 bits.
3. Ejecuta **CinemaCleaner.exe**. Conserva **CinemaCleaner.pck** en la misma carpeta; no ejecutes el juego desde dentro del ZIP.

La descarga es portable: **no necesitas instalar Godot, Blender ni Python para jugar**. El repositorio y la release son públicos; puedes descargar el juego sin iniciar sesión en GitHub.

Controles básicos: **WASD** para moverse, ratón para mirar, **clic derecho** para recoger con la mano, barrer o aspirar según la herramienta equipada, **E** para interactuar y entregar, **Q** para cambiar de herramienta, **Tab** para el diario y **Esc** para pausar.

Atajos de prueba: **Ctrl + Shift + F7** abre todas las persianas durante la sesión, sin limpiar zonas, dar monedas ni desbloquear mejoras. **Ctrl + Shift + F8** mantiene el desbloqueo completo y la limpieza de las zonas. La apertura de F7 no se guarda al salir de la partida.

Para recompilar esta entrega, usa Godot 4.7.2 Standard y Python 3, descarga los assets con Git LFS y ejecuta `./tools/build/export_pec2_windows.ps1`. El script verifica las plantillas oficiales de Windows y genera el ZIP bajo `builds/`. Puedes indicar la ruta de Python mediante `-Python`. La [release anterior](https://github.com/cristhianfg05/TFG_CINEMA/releases/tag/pec2-v0.1.0) permanece disponible.

## Requisitos

- **Godot 4.7.2 Standard**, edición de 64 bits. Es la versión con la que se valida el proyecto; no necesita .NET.
- **Git y Git LFS**, para descargar los modelos, texturas, vídeos y sonidos del repositorio.
- El proyecto utiliza el renderizador **Forward+**.

Blender, los modelos locales de audio y las conexiones MCP son herramientas de producción. No hace falta instalarlas ni conectar sus servicios para abrir el juego: Godot utiliza los assets ya exportados. El directorio `addons/` forma parte del proyecto y debe conservarse.

## Descargar los assets

Clona este repositorio y abre una terminal en su carpeta raíz, donde está `project.godot`. Después ejecuta:

```powershell
git lfs install
git lfs pull
```

La carpeta `.godot/` contiene cachés locales y se genera automáticamente. Los originales pesados de `source_assets/local_originals/` no se versionan y no son necesarios para jugar.

## Abrir el proyecto en Godot

Desde la raíz del repositorio:

```powershell
godot -e
```

El comando equivalente, indicando expresamente la carpeta, es:

```powershell
godot --editor --path .
```

Para disponer del comando `godot` en Windows, puedes guardar el ejecutable de Godot como `godot.exe` en una carpeta fija y añadir esa carpeta al `PATH` de usuario. Abre una terminal nueva y comprueba que `godot --version` muestra `4.7.2.stable`. Si ya tienes un lanzador `godot.cmd`, sirve igualmente.

También puedes abrirlo sin configurar el `PATH`:

- Desde el **Project Manager** de Godot, pulsa **Importar** y selecciona el archivo `project.godot` de este repositorio.
- Desde PowerShell, ejecuta el editor con su ruta completa, sustituyendo la ruta del ejemplo por la de tu instalación:

```powershell
& 'C:\ruta\a\Godot_v4.7.2-stable_win64.exe' --editor --path .
```

Espera a que termine la primera importación de assets. Pulsa **F5** para ejecutar el proyecto completo: la escena principal es `scenes/main/main_menu.tscn`. **Nueva partida** pide confirmación antes de sustituir la única partida guardada y **Continuar** carga el autoguardado. F6 ejecuta únicamente la escena que tengas abierta en el editor.

Para ejecutar el juego directamente desde la terminal:

```powershell
godot --path .
```

Si Windows no reconoce `godot`, revisa el `PATH` o utiliza la ruta completa. Si faltan modelos, sonidos o vídeos después de clonar, comprueba que Git LFS está instalado y repite `git lfs pull` antes de reimportar el proyecto.

## Ajustes de la versión de desarrollo

El menú muestra **v0.2.0-alpha.1**. Su número procede de `application/config/version` en `project.godot`. La cabecera y el espacio reservado para capturas se describen en [MAIN_MENU_AND_VERSIONING.md](docs/pipeline/MAIN_MENU_AND_VERSIONING.md).

Abre **Esc → Ajustes** durante la partida o **Ajustes** en el menú principal. Incluye volúmenes, modo de pantalla, resolución, VSync, límite de FPS, brillo, sensibilidad, inversión vertical, campo de visión y balanceo de cámara. Los cambios de pantalla se revierten a los 15 segundos si no se confirman. **Controles** muestra el PNG del teclado y ratón con las acciones del cine y de las dos recreativas.

Los menús se manejan con ratón o con flechas/Tab y Enter; el elemento seleccionado queda resaltado. Esc vuelve al menú anterior. Las preferencias se conservan al cerrar el juego y al empezar otra partida, en un archivo independiente del progreso. Los parámetros y rangos están centralizados en `resources/settings/settings_catalog.gd`; el funcionamiento y las pruebas se explican en [GAME_SETTINGS.md](docs/pipeline/GAME_SETTINGS.md).

## Pruebas

Las pruebas recientes del sistema incremental usan guardados propios. Para aislar además los datos de Godot, ejecuta desde la raíz este bloque de PowerShell; al terminar restaura `APPDATA`:

```powershell
$previousAppData = $env:APPDATA
try {
	$env:APPDATA = Join-Path (Get-Location) '.godot/readme_test_appdata'
	godot --headless --path . --script tests/incremental_update_smoke.gd
	if ($LASTEXITCODE -ne 0) {
		throw 'Ha fallado la prueba del sistema incremental.'
	}
} finally {
	$env:APPDATA = $previousAppData
}
```

Las pruebas de renderizado necesitan una ventana y no deben ejecutarse con `--headless`. Los tests históricos de las primeras fases describen versiones anteriores del juego; no todos representan su comportamiento actual.

## Documentación

- [Sistemas incrementales, economía y herramientas](docs/balance/INCREMENTAL_PHASE_B_IMPLEMENTATION.md).
- [Distribución de salas](docs/pipeline/CINEMA_MAP_EXPANSION.md).
- [Sistema de grabaciones](docs/pipeline/GAME_RECORDING_SYSTEM.md).
- [Pipeline de assets](docs/pipeline/ASSET_PIPELINE.md).
- [Pipeline de audio](docs/pipeline/AUDIO_PIPELINE.md) y [criterios de generación y mezcla](docs/pipeline/AUDIO_BIBLE.md).
- [Registro de pruebas](docs/TEST_LOG.md).

Los informes de Fase 4 y las referencias a builds `0.4.0-playtest.*` documentan pilotos anteriores. Los ejecutables se distribuyen como adjuntos de las releases; la carpeta local `builds/` no se versiona y no es necesaria para abrir `project.godot` en el editor.
