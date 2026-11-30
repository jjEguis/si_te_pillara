# Plan de implementación y aceptación
## F0 — preparación
Crear monorepo, Flutter app, Go module, .gitignore, CI, documentación. Fijar versiones reales disponibles, no inventarlas. No introducir infraestructura extra. Entregar comandos reproducibles.
## F1 — frontend visual (primera tarea)
Implementar tokens, fuentes/fallback, componentes, Inicio y Explorar con datos mock. Capturas reales y revisión del propietario. No implementar backend todavía. Aceptación: flutter analyze y flutter test, navegación funcional, sin overflow, contraste y comparación visual documentados.
## F2 — juego local
Setup local/online, competitivo/casual, selección y abiertas, motor determinista, turnos, handoff, reveal, resultados, historial mínimo. Catálogo provisional con 15 preguntas abiertas y 15 de selección múltiple por categoría para habilitar partidas de 5, 10 o 15 rondas. Tests de empate, omisión espejo, abandono, puntuación y ocultación. Pruebas widget e integración.
## F3 — backend base
Compose PostgreSQL, migraciones, auth, users, couples, catalog. OpenAPI validado. Tests integración DB real, autorización, expiración y consumo concurrente de código. `go test ./...`, `go vet ./...`.
## F4 — juego remoto
Games, transacciones, endpoints, snapshots, WSS, reconexión, estadísticas. Tests concurrentes, duplicados, pérdida de aviso, reinicio, usuario ajeno, revocación y salto. Dos clientes reales o simulados. Integrar repositorios Flutter.
## F5 — release
Pruebas carga 50 parejas como objetivo inicial, métricas y documentación de resultados; privacidad, borrado, backups, TLS, accesibilidad, Android/iOS, publicación. No publicar sin resolver retención, licencias, logo y requisitos de tiendas.

## Definition of Done
Código ejecutable, pruebas relevantes, documentación actualizada, sin secretos, sin placeholders ocultos, estados de error y carga, revisión visual para UI. Reportar comandos ejecutados y resultados reales, pendientes y decisiones. No afirmar pruebas no ejecutadas.

## Decisiones pendientes del propietario
Logo y tipografía definitivos; confirmar cantidades 5/10/15, validación abierta y omisiones; alcance de Sin filtros; política de privacidad y retención; proveedor de hosting; acceso macOS; distribución pública o privada. Las propuestas de este paquete son reversibles y no equivalen a aprobación.
