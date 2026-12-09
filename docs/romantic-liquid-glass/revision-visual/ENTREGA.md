# Entrega · Revisión de fidelidad visual (Inicio, Categorías, Estadísticas y Nueva partida)

Fecha: 8 dic 2026. Rama `feat/romantic-liquid-glass`. Base visual `157e85d`.

## Alcance ejecutado

Se recorrió el paquete `revision-visual/` y las cuatro referencias de `docs/romantic-liquid-glass/references/`.
La fuente principal fue `Si te pillara_ Conexión en pareja.png`; `Romance en cuatro pantallas.png`
aclaró curvas y agrupaciones; el tablero de diseño y el showcase se usaron para el resto de estados.

Cambios de presentación (sin tocar rutas, catálogo, API, DB ni reglas):

- **Inicio.** Corazón lineal junto al wordmark en un solo grupo superior, pregunta en serif editorial,
  subtítulo, retrato central integrado y CTA principal con acción secundaria menor. La nav flotante se conserva.
- **Categorías.** Título editorial con frase de orientación, filtros en una pista y cuadrícula de dos
  columnas con tarjetas más altas, icono lineal con acento y chevron; una columna cuando el ancho o el
  texto ampliado lo exigen.
- **Estadísticas.** Resumen con panel de última partida (nombres disponibles, iniciales y marcador real),
  métrica de aciertos competitivos con aro y porcentaje real, y partidas recientes compactas que abren el
  historial. Sin datos ilustrativos: cuando faltan nombres o categoría se usan etiquetas genéricas o se omite.
- **Nueva partida.** Título serif, nota informativa con icono, iconos en tipo/categoría y en los nombres,
  panel de jugadores glass. Se mantienen las selecciones y borradores del flujo.

## Ajuste de brillo y material

Tras la revisión del propietario se elevó la luminosidad del material manteniendo la composición de los
tableros: fondo ambiental con halos rosa/malva más presentes, vidrio de opción y elevado más claro,
selección más luminosa, aurora de Inicio más intensa y velo fotográfico más amplio. En las pantallas de
partida se añadió la categoría bajo el contador de fase. Capturas regeneradas con el mismo entorno.

## Inicio según la referencia del propietario

Se recompuso Inicio para parecerse a la captura de referencia: marca en minúscula inicial mayúscula y
mayor tamaño, pregunta serif centrada, retrato dominante a sangre, acciones ancladas al pie sobre el
retrato (CTA principal en vidrio rosa con texto claro y secundario más estrecho) y barra flotante sin
pastilla de fondo en el destino activo. La foto se conserva; no se añadieron recursos nuevos.

## Verificación técnica

Ejecutada con Flutter 3.50.1 / Dart 3.14.0 (`/tmp/pillara-romantic-sdk/flutter`).

| Comando | Resultado |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | PASS · 36 archivos, 0 cambiados |
| `flutter analyze --no-pub` | PASS · sin incidencias |
| `flutter test --no-pub` | PASS · 31 pruebas |
| `flutter build web --no-pub` | PASS · `build/web` generado |

Pruebas nuevas o ajustadas: geometría de marca y CTA en Inicio a 320/360/390/1024, subtítulo y
simetría de tarjetas en Categorías, activación por teclado (Tab + Enter) de la acción principal,
resumen de Estadísticas con historial mixto (partida actual con nombres y partida previa sin ellos),
y contador de partidas identificable.

## Capturas

Render local servido desde `mobile/build/web`, Brave headless, DPR 1, movimiento reducido y datos
sintéticos de historial. Guardadas en `docs/romantic-liquid-glass/review/revision-visual/`.

| Pantalla | 390 × 844 | 360 × 800 | 1440 × 900 |
| --- | --- | --- | --- |
| Inicio | `inicio-390x844.png` | `inicio-360-360x800.png` | `inicio-1440-1440x900.png` |
| Categorías | `categorias-390x844.png` | `categorias-360-360x800.png` | `categorias-1440-1440x900.png` |
| Estadísticas | `estadisticas-390x844.png` | `estadisticas-360-360x800.png` | — |
| Nueva partida | `nueva-partida-390x844.png` | `nueva-partida-360-360x800.png` | — |
| Pareja | `pareja-390x844.png` | — | — |
| Acceso | `acceso-390x844.png` | — | — |

Variantes interactivas a 390 × 844: filtro `Nuevas`, vista previa de categoría y pestaña `Historial` en
`categorias-filtro-nuevas-390x844.png`, `categorias-vista-previa-390x844.png` y
`estadisticas-historial-390x844.png`.

Estados en línea con el backend local (`docker compose`, API en `127.0.0.1:8086`) y una pareja de prueba
vinculada: `pareja-conectada-390x844.png`, `nueva-partida-online-390x844.png`,
`nueva-partida-online-ruleta-390x844.png`, `ruleta-lista-390x844.png`,
`ruleta-girando-390x844.png` y `espera-remota-390x844.png`. La ruleta solo existe en el modo En línea:
el servidor decide la categoría; en local no aplica. Se ajustó su rueda (segmentos más vivos, puntero
melocotón y corazón central) sin tocar el aura de fondo.

Las vistas de juego se recorrieron en el navegador con una partida local completa automatizada sobre el
árbol de accesibilidad de Flutter Web. Se capturaron `responde`, `adivina`, `entrega privada`,
`revelación` y `resultados`, tanto con preguntas de selección múltiple como abiertas
(`juego-local-*-390x844.png` y `juego-local-abierta-*-390x844.png`). La entrega no muestra la pregunta
ni la respuesta anterior.

## Skills consultadas

Disponibles en este entorno: `frontend-design`, `ui-ux-pro-max`, `ponytail`, `impeccable`
(`~/.codex/skills`), `writing-plans`, `executing-plans`, `test-driven-development`,
`verification-before-completion`, `systematic-debugging` y `modern-web-guidance`.
Se aplicaron frontend-design (composición), ui-ux-pro-max (contraste, foco, texto al 200 %),
ponytail (reutilizar tokens y widgets) y el ciclo de TDD/verificación.

## Pendiente

- Ruleta, espera remota, conexión online y partidas de dos sesiones requieren el backend en ejecución;
  no se capturaron en esta pasada.
- Android/iOS físicos, lector de pantalla y perfilado siguen pendientes: este entorno solo detecta Linux.
- Aprobación visual del propietario antes de continuar con la Etapa 3.

## Rollback

`git revert f7cfc46 eebf1c9` devuelve la presentación previa a esta revisión.
