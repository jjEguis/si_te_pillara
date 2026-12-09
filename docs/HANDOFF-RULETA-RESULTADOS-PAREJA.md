# Relevo de Ruleta, Resultados, Pareja y avatares

Trabajar en `/run/media/juane/Datos/si te pillara/si-te-pillara-plan-ruleta-perfil`, rama `feat/ruleta-resultados-pareja`. La base verificada al empezar fue `origin/main` en `7b6305f`. Antes de integrar, refrescar `origin/main` y revisar el estado del PR #20, que corresponde a la precarga de la fuente de emojis.

El [plan aprobado](superpowers/plans/2026-12-09-ruleta-resultados-pareja.md) identifica las referencias del repositorio. Las dos capturas del usuario eran idénticas. La composición de Resultados se tomó del tablero de vidrio líquido archivado. Se conserva el brillo más moderado del tablero final y la racha sigue fuera del alcance.

## Estado al abrir este relevo

- Avatares implementados en el commit local `351bd53`. La migración `00008_user_avatars.sql` conserva retrato subido y último retrato válido de Google. La API entrega la foto al propietario o a su pareja activa. Han pasado las pruebas de Go con PostgreSQL 17, `go vet` y OpenAPI.
- Ruleta implementada como vista propia dentro de Nueva partida. La categoría sigue siendo la elegida por el servidor y se centra por UUID. Revisar los ajustes finales de proporción y volver a ejecutar las pruebas de aterrizaje, reintento y doble toque antes de marcar esta etapa cerrada.
- Resultados locales y remotos usan el marcador compartido rediseñado con dos tarjetas, fotos o iniciales, porcentaje de aciertos y acceso al historial. Las pruebas dedicadas y las capturas de victoria, empate y todas omitidas están listas. Revisar cambios finales del encabezado adaptable.
- Pareja usa los perfiles del vínculo activo, prioriza la acción de juego y ofrece añadir, cambiar y quitar la foto subida. Las dos pruebas dedicadas de Pareja pasaron. El flujo nativo de galería y el inicio de sesión Google real todavía necesitan comprobación en dispositivos o cuentas de prueba.

## Verificación y entrega

- SDK de Flutter usado aquí en `/tmp/pillara-romantic-sdk/flutter/bin`. Ejecutar desde `mobile` y en este orden `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub` y `flutter build web --no-pub`.
- Ejecutar `go test -race ./...` desde `backend` con `TEST_DATABASE_URL` de PostgreSQL local desechable. Regenerar sqlc si se tocan consultas y validar `contracts/openapi.yaml`.
- Capturas de revisión de esta sesión en `/tmp/pillara-redesign-review`. Son fixtures de diseño y pruebas, no imágenes de usuarios reales. Si ese directorio no existe, reproducir los estados desde los tests dedicados.
- Usar `git status` y `git log -5 --oneline` para confirmar qué se alcanzó a guardar después de escribir este relevo. Hacer un commit por etapa y verificar índice limpio. El usuario no ha pedido push, PR ni despliegue en esta ejecución.

## Verificación local completada (2026-12-09)

- Flutter: `pub get --enforce-lockfile`, `analyze` sin issues, 47 pruebas y `build web` correctos. Se corrigió un `GlobalKey` duplicado en `test/pair_capture_preview.dart`.
- Go: `go vet`, `go build` y `go test -race ./...` con PostgreSQL 17 desechable en Docker, incluidas las pruebas de integración de avatares.
- `contracts/openapi.yaml` válido con Redocly y `sqlc generate` sin diferencias.
- Commits locales: `2c2a322` ruleta, `9e61c9e` resultados, `26a198f` pareja y `4b4fdc0` docs. Índice limpio.
- Queda pendiente solo lo que exige dispositivo o cuenta real: galería nativa, inicio de sesión Google y verificación en Android/iOS.
