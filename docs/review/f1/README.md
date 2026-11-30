# Revisión visual de F1

Capturas de la compilación web de Flutter 3.50.1 ejecutada en Brave, con
viewport móvil y escala de dispositivo 1.

| Tamaño | Inicio | Categorías |
| --- | --- | --- |
| 360 × 800 | [PNG](inicio-360x800.png) | [PNG](categorias-360x800.png) |
| 390 × 844 | [PNG](inicio-390x844.png) | [PNG](categorias-390x844.png) |

Se revisaron la posición de la marca y del título, el encuadre de la foto,
la jerarquía de los botones y la luz ambiental de Inicio. En Categorías
se revisaron la lista de una columna, el filtro activo, el fondo de las
tarjetas y la barra inferior. La sexta categoría está disponible al
desplazarse. Los filtros **Populares** y **Nuevas** usan datos provisionales.
Al tocar una tarjeta se abre una vista previa con los dos tipos de
pregunta. Estadísticas y Pareja indican su disponibilidad futura.

En muestras de las capturas, el contraste del texto del CTA fue 7,3:1,
el del subtítulo de Inicio fue 10,8:1 y el de las descripciones en la
zona de texto de las tarjetas visibles superó 9:1.

Se verificaron la navegación en ambos tamaños, el catálogo local y el
acceso a la acción principal con texto ampliado al 200 % mediante cuatro
pruebas. `flutter analyze` terminó sin incidencias. La validación nativa
queda pendiente. Flutter Doctor detectó que el entorno carece del SDK de
Android y solo listó Linux como dispositivo.

Para reproducir la revisión, desde `mobile/` ejecuta:

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
python3 -m http.server 8000 --directory build/web
```

Abre `http://localhost:8000/#/home` y `http://localhost:8000/#/explore`
en un navegador Chromium con emulación móvil de 360 × 800 o 390 × 844.

## Fotografía de Inicio

La foto `mobile/assets/images/couple-hero.webp` se creó con la herramienta
integrada de generación de imágenes. Se utilizó el siguiente prompt:

> Create one original landscape cinematic photograph, an asset for a Spanish relationship game app, no text, no buttons, no graphic shapes, no UI, no frames. Match this exact framing: two young adult silhouettes face-to-face nose-to-nose but with a small gap in the center, woman with dark wavy hair on the left, slightly taller dark-haired man on the right, shoulder-up tight crop, heads fully visible, man's eye-line slightly higher. Both mostly deep near-black plum silhouetted, clothing dark, subtle visible texture. Dramatic soft dusty pink/mauve and warm peach backlight, spot of peach at the far right behind neck, diffused fading multitone dusty rose atmosphere at the edges, black plum gradient above hair and soft black plum below shoulders. Romantic intimate warm film photography, authentic real people, dark moody contrast, no saturated neon. Subjects occupy central 75 percent width, with woman head ~39% horizontally and man ~64%, their bottoms gently lost in darkness. Landscape 3:2 aspect ratio.
