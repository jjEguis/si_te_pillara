# Romantic Liquid Glass · Juego, resultados y verificación

La revisión parte de `f890bc5` en `feat/romantic-liquid-glass`. El propietario autorizó continuar con los demás specs el 8 de diciembre de 2026 y dejó Inicio en su versión actual.

- **F2 · `bfcbe68`**. Configuración, selección y respuestas de juego local y en línea. Pregunta editorial, progreso segmentado, tarjetas de respuesta, entrada por ronda y entrega privada del teléfono. El doble toque en Enviar u Omitir consume como máximo una pregunta.
- **F3 · `5269794`**. Revelación, espera, resultado de ruleta, marcador, Pareja, acceso e historial. La revelación compara datos ya autorizados y muestra puntos competitivos confirmados. El marcador histórico abre con la puntuación final. La ruleta sigue el resultado del servidor.
- **F4**. Capturas, prueba de dos sesiones reales y control de privacidad en el navegador. Las respuestas abiertas desactivan el autocompletado para que Flutter Web libere el formulario de la respuesta anterior. La prueba con el lector de accesibilidad inspecciona la entrega de teléfono entre bloques. El caso de texto escalado al 200 % cubre una respuesta extensa y su revelación.

## Capturas

Comparar con las revisiones anteriores de [juego local](../../../review/beta-experiencia/local/README.md) y [juego en línea](../../../review/beta-experiencia/online/README.md). Las capturas nuevas provienen de Flutter Web en Brave, con datos de prueba locales. El detalle de las partidas contiene únicamente las respuestas de esa prueba.

| Vista | Evidencia |
| --- | --- |
| Configuración | [360 × 800](local-configuracion-360x800.png) · [390 × 844](local-configuracion-390x844.png) · [768 × 1024](local-configuracion-768x1024.png) · [1440 × 900](local-configuracion-1440x900.png) |
| Pregunta de selección | [360 × 800](local-seleccion-360x800.png) · [390 × 844](local-seleccion-390x844.png) · [768 × 1024](local-seleccion-768x1024.png) · [1440 × 900](local-seleccion-1440x900.png) |
| Pregunta abierta y entrega | [Abierta](local-pregunta-abierta-390x844.png) · [Entrega](local-entrega-privada-390x844.png) |
| Revelación local | [Pendiente de confirmar](local-revelacion-390x844.png) · [Acierto confirmado](local-acierto-390x844.png) |
| Resultados y estadísticas locales | [Empate](local-resultados-390x844.png) · [Resumen](local-estadisticas-390x844.png) · [Historial](local-historial-390x844.png) |
| Partida en línea | [Ruleta](online-ruleta-390x844.png) · [Responde](online-responde-390x844.png) · [Espera](online-espera-390x844.png) · [Adivina](online-adivina-390x844.png) |
| Revisión y resultado en línea | [Revisión](online-revelacion-390x844.png) · [Marcador](online-resultados-390x844.png) · [Historial](online-historial-390x844.png) |

## Verificación

| Estado | Evidencia |
| --- | --- |
| PASS | 29 pruebas de Flutter. Incluyen el recorrido local, doble toque, texto largo y escalado al 200 %, entrega privada, puntuación, empate, historial, revancha, resultados recuperados y movimiento reducido. |
| PASS | Brave completó una partida local mixta por bloques. Se comprobó el árbol de accesibilidad de la entrega privada, la corrección de abiertas, el empate 10–10 y el historial. |
| PASS | Dos contextos de Brave con sesiones independientes frente a la API real. Se navegó la interfaz y se usó la API local para avanzar los 40 envíos. Se verificaron ruleta, espera, recarga durante la partida, revisión, resultado 10–5 y restauración del marcador. |
| PASS | Go con PostgreSQL 17 desechable. Se comprobaron también acceso por participante, ausencia de respuestas ajenas antes de revisión, rotación de ruleta, omisiones y caducidad del detalle. |
| PASS | Contraste muestreado sobre la composición a 390 × 844. Opción seleccionada 6,75:1, CTA 6,57:1 y texto de la respuesta confirmada 8,96:1. |
| PASS | Formato, análisis y build web de Flutter. El análisis de compatibilidad Wasm que ejecuta el build también pasó. |
| PENDIENTE | Revisión visual del propietario de Inicio y de las pantallas de juego. |
| PENDIENTE | Pruebas en dispositivos físicos Android/iOS, OAuth con Google y medición de tiempos de UI y raster en profile. El entorno de Flutter enumeró únicamente Linux. |
| PENDIENTE | CI de la rama en GitHub. La entrega está en commits locales. |

Flutter 3.50.1 y Dart 3.14.0. Comandos desde `mobile/`:

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub
flutter devices --machine
```

Comandos desde `backend/` con `TEST_DATABASE_URL` apuntando a PostgreSQL 17:

```sh
go test -count=1 -race ./...
go vet ./...
```

No se añadieron dependencias de producción ni recursos con licencias nuevas. Para volver al estado anterior a F2, la referencia es `f890bc5`. El rango de revisión es `f890bc5..HEAD` y reúne cambios de presentación, pruebas y evidencias.
