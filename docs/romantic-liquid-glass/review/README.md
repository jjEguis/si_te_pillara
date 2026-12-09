# Revisión de Romantic Liquid Glass · F0 y F1

La rama `feat/romantic-liquid-glass` parte de `92709d3`, el último commit de `main` obtenido de GitHub el 8 de diciembre de 2026 y merge del PR #10. Se trabajó en un worktree separado de `beta-render`.

[Entrega de juego, revelación, resultados y QA de F2–F4](juego/README.md)

## Auditoría

- `mobile/lib/app/router/app_router.dart` monta Inicio, Categorías, Estadísticas y Pareja en el mismo shell. El flujo de Categorías abre una vista previa y desde allí lleva a la configuración con la categoría elegida.
- `mobile/lib/app/theme/pillara_theme.dart` y `mobile/lib/shared/widgets/` reúnen los tokens, el vidrio, los botones, la nav y el selector. Las fuentes locales son Playfair Display y Manrope, con licencias OFL. Inicio utiliza `mobile/assets/images/couple-hero.webp`.
- El PR #10 ya animaba la nav, el selector, las tarjetas, algunos controles de partida y el marcador. F1 trabaja sobre los componentes existentes. Los recorridos local y remoto, los datos del catálogo, la persistencia y el servidor conservan su implementación.
- Las pruebas base cubrían el recorrido local por bloques, la entrega privada, la revancha y el historial. La auditoría visual encontró una composición de escritorio que usaba todo el ancho. El selector fallaba con cero o una opción y dibujaba un indicador para un valor inexistente.

| Skill | Aplicación |
| --- | --- |
| `~/.codex/skills/impeccable/SKILL.md` | Dirección visual y UI/UX en Flutter. Se conservaron la foto, las fuentes, el contenido y la estructura y se revisaron las capturas renderizadas. |
| `~/.codex/skills/ponytail/SKILL.md` | Reutilización de componentes y APIs existentes, sin nuevas dependencias. |
| `~/.codex/plugins/cache/openai-curated/superpowers/d420d130/skills/` | Worktree aislado, plan incremental, pruebas de regresión con fallo observado y verificación final. |
| `~/.codex/plugins/cache/googlechrome/modern-web-guidance/1.0.4/skills/modern-web-guidance/SKILL.md` | Consultada para delimitar el alcance. La implementación nativa de Flutter usa sus propios mecanismos de adaptación y movimiento reducido. |

`frontend-design`, `ui-ux` y `ui-ux-pro-max` no aparecieron como skills instaladas. Impeccable cubrió sus objetivos de composición, accesibilidad y revisión.

## Evidencia visual de la primera versión

Brave headless sobre Linux, Chromium, DPR 1, fuentes locales de la app y la misma configuración de render en ambos builds. Las capturas fijas usan la preferencia de movimiento reducido para que el punto de comparación sea estable.

| Viewport lógico | Inicio · main | Inicio · F1 | Categorías · main | Categorías · F1 |
| --- | --- | --- | --- | --- |
| 360 × 800 | [Inicio](baseline/inicio-360x800.png) | [Inicio](f1/inicio-360x800.png) | [Categorías](baseline/categorias-360x800.png) | [Categorías](f1/categorias-360x800.png) |
| 390 × 844 | [Inicio](baseline/inicio-390x844.png) | [Inicio](f1/inicio-390x844.png) | [Categorías](baseline/categorias-390x844.png) | [Categorías](f1/categorias-390x844.png) |
| 768 × 1024 | [Inicio](baseline/inicio-768x1024.png) | [Inicio](f1/inicio-768x1024.png) | [Categorías](baseline/categorias-768x1024.png) | [Categorías](f1/categorias-768x1024.png) |
| 1440 × 900 | [Inicio](baseline/inicio-1440x900.png) | [Inicio](f1/inicio-1440x900.png) | [Categorías](baseline/categorias-1440x900.png) | [Categorías](f1/categorias-1440x900.png) |

- Filtro Nuevas. [Main](baseline/categorias-seleccion-390x844.png) · [F1](f1/categorias-seleccion-390x844.png)
- Vista previa de Nuestro futuro. [Main](baseline/categorias-vista-previa-390x844.png) · [F1](f1/categorias-vista-previa-390x844.png)
- Foco de teclado sobre Nuevas. [F1](f1/categorias-foco-390x844.png)
- Movimiento con la preferencia estándar. [Clip de 6 s](f1/movimiento-390x844.mp4)

## Revisión de Inicio · composición del concepto aprobado

La marca editorial y la pregunta quedan centradas arriba. La foto existente ocupa el centro y se funde con el fondo oscuro. El botón principal lleva el icono de reproducción y se superpone al tramo inferior. El corazón iluminado es decorativo. «Vincular pareja» queda como acceso secundario.

| Viewport lógico | Primera versión | Revisión |
| --- | --- | --- |
| 360 × 800 | [Captura](f1/inicio-360x800.png) | [Captura](inicio/inicio-360x800.png) |
| 390 × 844 | [Captura](f1/inicio-390x844.png) | [Captura](inicio/inicio-390x844.png) |
| 1440 × 900 | [Captura](f1/inicio-1440x900.png) | [Captura](inicio/inicio-1440x900.png) |

[Video de Inicio y sus transiciones](inicio/movimiento-390x844.mp4)

Las 27 pruebas de Flutter cubren la posición del título y del botón a cuatro tamaños, el acceso con texto ampliado y el movimiento reducido. La revisión de Categorías está aprobada. Inicio queda pendiente de la revisión visual de esta composición antes de F2.

## Revisión de Categorías · cuadrícula adaptable

Se aprobó cambiar Categorías a dos columnas. Las tarjetas sitúan el icono y el acceso a la vista previa arriba y alinean los títulos entre columnas. El ancho y la escala de texto determinan cuándo cada tarjeta ocupa una fila completa. El catálogo mantiene los seis nombres, iconos y descripciones.

| Viewport lógico | Captura |
| --- | --- |
| 320 × 800 | [Una columna](cuadricula/categorias-320x800.png) |
| 360 × 800 | [Dos columnas](cuadricula/categorias-360x800.png) |
| 390 × 844 | [Dos columnas](cuadricula/categorias-390x844.png) |
| 1024 × 853 | [Escritorio](cuadricula/categorias-1024x853.png) |

[Filtro Nuevas](cuadricula/categorias-seleccion-390x844.png) · [Vista previa](cuadricula/categorias-vista-previa-390x844.png) · [Foco de teclado](cuadricula/categorias-foco-390x844.png)

Las 27 pruebas de Flutter cubren la cuadrícula a 360, 390 y 1024 px, la lista a 320 px y la lista al 200 % en móvil, además de los filtros y la apertura de la vista previa. En Brave, Tab llega a Nuevas y Enter aplica el filtro. En el muestreo de los fondos compuestos junto al texto de las tarjetas de 390 × 844, el contraste mínimo fue 11,06:1 para títulos y 7,79:1 para descripciones. La revisión de estas capturas corresponde a F1.

## Verificación de la primera versión

| Estado | Hallazgo o evidencia |
| --- | --- |
| PASS | Baseline de Flutter 3.50.1 y Dart 3.14.0. Análisis limpio, 17 pruebas y compilación web. |
| PASS | F1. Formato y análisis limpios, 25 pruebas y compilación web. El selector cubre 0, 1, N y valor inválido. |
| PASS | Inicio y Categorías operables al 200 % en pruebas de widgets. Se cubren carga, error, reintento y estado vacío, un solo modal ante doble toque, y el CTA con y sin reducción de movimiento. |
| PASS | Brave recorre el filtro con Tab y activa Nuevas con Enter. La barra conserva texto y estado seleccionado y los controles usan un mínimo de 48 dp. |
| PASS | Muestreo de contraste sobre fondos de las capturas de 390 × 844 con color de texto del tema y píxeles contiguos sin glifos. CTA 8,20:1, descripción de Inicio 10,56:1, filtro activo 6,84:1, filtro inactivo 15,21:1, descripción de tarjeta 10,60:1, chevron 7,76:1, texto de vista previa 13,54:1. |
| PASS | Pruebas Go con PostgreSQL 17 desechable y `go vet`. La suite Flutter confirma la partida local, la entrega privada, el historial y la revancha. |
| PENDIENTE | Aprobación explícita de Inicio y Categorías. F2 se inicia después de esta revisión. |
| PENDIENTE | Pruebas físicas Android/iOS y medición de tiempos de UI y raster en profile. Flutter detectó solo Linux. |
| PENDIENTE | Ejecución de CI en GitHub para esta rama y recorrido online de extremo a extremo con dos sesiones como parte de F3. |

Comandos de Flutter en `mobile/`:

```sh
flutter pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub
flutter devices --machine
```

Comandos de Go en `backend/` con `TEST_DATABASE_URL` configurada en el PostgreSQL desechable:

```sh
go test -count=1 -race ./...
go vet ./...
```

Para descartar la propuesta antes de integrarla, usa `main` o el commit base `92709d3`. La rama de revisión agrupa los cambios de F1 y sus pruebas sin migraciones ni dependencias adicionales.
