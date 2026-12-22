# Espacio final de recuerdos — 11/11/2026

## Historia confirmada

Mateo y Elena son los padres de Clara. Elena se marchó antes de conocer la enfermedad de Mateo; regresó para ayudar a Clara a cuidarlo. Mateo murió tras un tiempo enfermo. Las grabaciones son anteriores a su muerte y Clara las conectó al edificio. La figura 10 representa a Elena (E. R.).

El hueco tapiado contiene recuerdos que Mateo mandó esconder. Ya no es una quinta sala de proyección ni una zona de limpieza. Se conservan los identificadores de las diez figuras y de los doce documentos para partidas existentes.

## Implementación

- Hueco de 6 m de ancho (el muro existente) y 0,50 m de profundidad libre entre x=37,03 y x=37,53. Tres paredes, suelo, techo y marco negro. No añade basura ni requisitos a la maza.
- Balda de 2,75 × 0,26 m con tres fotos de 0,42 × 0,315 m; figura 10 en el suelo y documento 11 pegado al muro trasero.
- Un plafón existente en el centro del techo, con materiales propios y una sola luz. Alterna tramos estables de 2–6,5 s con grupos de 2–5 fluctuaciones, de duración y profundidad aleatorias; emisión y luz cambian juntas. Sin creación de materiales ni geometría por frame.
- Documentos 3–10 colocados en sus zonas. Documentos 6–9 adaptados a la numeración actual: Sala 3 Acción, Sala 4 Miedo.
- Documento 12 en la cara exterior de la entrada principal del Palace, todavía pendiente del acceso exterior y la secuencia de salida.
- 13 coleccionables: diez figuras y tres fotografías. Las grabaciones de 1/5/10 figuras filtran las fotografías. El objetivo de colección completa comprende los 13 objetos.
- El diario permite arrastrar las fotos para girarlas, leer su reverso y consultar su transcripción. La rejilla tiene scroll para la tercera fila. Los materiales de las fotos solo se neutralizan en el visor; en el mundo reciben la luz de la sala.

## Assets

Modelados con Blender MCP; fuente `art_source/blender/family_memories.blend`, script reproducible `family_memories_build.py`. Cada foto tiene 248 triángulos y tres materiales (anverso, reverso y canto); la balda, 132 triángulos y dos materiales. Pivote centrado en las fotos, transforms aplicados, eje frontal +Z en Godot. El reverso es una textura de 1024×768 renderizada en Blender con escritura y trazos; la fuente Segoe Print del sistema se rasteriza y no se distribuye. Anversos generados con ImageGen y aprobados por el usuario. Colisión de balda con caja simple; fotos con áreas de interacción simples.

## Validación

`tests/final_memories_smoke.gd`: doce documentos, trece coleccionables, profundidad, luz encendida y fluctuante, bloqueo inicial por ladrillos, cierre trasero, apoyo de documentos, hitos de figuras independientes de fotos, grabación 16 al cerrar la carta y persistencia tras recargar.

Escena segura `tests/final_memories_playtest.tscn`: ejecución Godot MCP y capturas de hueco, anverso y reverso; simula el arrastre de 180° del modelo. Evidencias en `docs/pipeline/screenshots/final_memories/`.

Resultado: `FINAL_MEMORIES_SMOKE_OK`, `FINAL_MEMORIES_PHOTO_ROTATION_OK` y `HAMMER_PROGRESSION_SMOKE_OK`. Corregida además la visibilidad inicial del menú TAB: su primer layout ocultaba el HUD aunque el menú todavía no estuviera abierto, lo que hacía que la maza recordase un estado de HUD oculto. El overlay nace oculto y el test de la maza vuelve a verificar recogida, pausa, rotura, colocación y restauración del HUD. Sin errores de runtime nuevos en las pruebas finales. No se ha medido un FPS comparativo; el coste añadido previsto es de 876 triángulos de props, una luz sin sombras y un temporizador de parpadeo.

## Grabaciones propuestas, pendientes de aprobación

15 — al descubrir el hueco después de dejar la maza; dejar terminar la presentación de la maza y no solaparla con las grabaciones 16/17.

Guardé estas fotos cuando Elena se fue. Después escondí la carta y mandé cerrar el hueco.
Creía que así dejaría de mirar lo que había perdido.
Cuando supieron lo que me pasaba, volvieron a cuidarme. Clara y su madre. Las dos.
Me costaba encontrar las palabras para darles las gracias.
Si Clara vuelve por aquí, que se lleve las fotos. Son suyas.

18 — despedida antes de la salida final; independiente de haber encontrado las otras nueve figuras o escuchado la 17.

Clara, hay días en los que tengo que leer tu nombre antes de llamarte.
Hoy no. Hoy sé que estás en la habitación de al lado y que tu madre está preparando café.
Quería grabar esto mientras todavía pudiera decirlo bien.
Gracias por volver. Por quedaros.
Lo mejor de todos estos años fue teneros aquí conmigo.
Cuando cierres el Palace, llévate las fotos. Y sal un rato al sol.

La grabación 18 ya está integrada: se descubre una sola vez cuando se poseen las tres fotos y el documento 11, en cualquier orden, sin exigir las diez figuras. Espera a que termine la grabación en curso y queda detrás de otras grabaciones pendientes (incluida la 16 si se cierra la carta mientras se consulta TAB). El desbloqueo persiste y las partidas antiguas se evalúan al cargar. La 15 sigue pendiente de aprobación. La calle y la despedida exterior quedan para el siguiente paso.

Todas las secciones de TAB pausan ahora el texto y los sonidos de las grabaciones, aunque Habilidades y Objetivos mantengan el mundo activo. ESC también las pausa. Se oculta el cuadro temporalmente y al cerrar se reanuda desde el mismo punto; el test cubre las cinco pestañas y ESC.
