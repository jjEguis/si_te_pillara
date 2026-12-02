# Backend Go — especificación de implementación
## Stack
Go estable compatible con entorno (fijar versión en go.mod), Chi, pgx, sqlc, Goose, PostgreSQL, Gorilla WebSocket, slog. Contrato OpenAPI antes de conectar Flutter. Dependencias mínimas. UUID, UTC, JSON camelCase, API /v1.

## Implementación de F3

La [API base](../backend/README.md) cubre sesiones, perfiles, vínculos y
categorías. El [contrato OpenAPI](../contracts/openapi.yaml) describe las
rutas disponibles. El catálogo inicial usa las seis categorías y las
180 preguntas provisionales de F2. La lista pública entrega solo
categorías y cantidades por tipo de pregunta.

## Implementación de F4

Las partidas remotas se guardan en PostgreSQL con sus turnos, puntos y
confirmaciones de avance. La reejecución con una misma clave devuelve
el snapshot vigente sin volver a aplicar el comando. Una clave usada
para otra solicitud devuelve conflicto. El historial entrega resúmenes
y excluye las respuestas, que se borran cuando la partida termina o
se abandona. Desvincular cancela las partidas pendientes en la misma
transacción. Este recorrido sigue disponible para partidas anteriores.
El [contrato de avisos](../contracts/realtime.md) cubre
la conexión de Flutter y la recuperación de avisos perdidos.

## Beta por bloques

Las partidas nuevas son competitivas y tienen 10 preguntas. El `snapshot`
expone `phase`, `ownProgress`, `partnerProgress` y `phaseTotal`. Durante
`ANSWER` cada persona confirma sus propias respuestas y durante `PREDICT`
confirma sus predicciones. La siguiente fase se desbloquea cuando ambos
terminan. La fase `REVIEW` solo presenta al titular la siguiente predicción
abierta para validar. Si no quedan preguntas abiertas, se publican los
resultados directamente. En `RESULTS`, el detalle de respuestas está
disponible para los participantes durante 24 horas. Go borra las respuestas
caducadas al arrancar y cada hora, y elimina las de la pareja al desvincularla.
El historial sigue usando resúmenes sin respuestas.

La ruleta se solicita con `{ "categorySelection": "roulette" }`. Go elige
entre las categorías activas con preguntas suficientes y prioriza las que
tengan el sorteo más antiguo o todavía no hayan salido. Las partidas de
selección manual no alteran esa rotación.

## Modelo relacional inicial
- users(id, email UNIQUE normalizado, display_name, created_at); credentials(user_id, password_hash) pertenece a auth
- sessions(id, user_id, access_hash, refresh_hash, access_expires_at, expires_at, revoked_at)
- couples(id, status, created_at, ended_at); couple_members(couple_id,user_id,active), índice único parcial user_id WHERE active
- invitations(id,couple_id,code_hash,expires_at,used_at,created_by), código aleatorio de alta entropía y rate limit
- categories(id,slug UNIQUE,title,description,active)
- questions(id,category_id,slug,version,prompt,type,active), opciones question_options(id,question_id,label,position); cambios de contenido crean nueva versión, no mutar preguntas usadas
- games(id,couple_id,category_id,status,version,mode,question_type,created_by,question_count,current_turn,created_at,completed_at)
- game_players(game_id,user_id), PK compuesta; los puntos se obtienen de score_events
- turns(id,game_id,question_id,ordinal,subject_id,predictor_id,status,accepted), UNIQUE(game_id,ordinal)
- answers(turn_id,user_id,option_id,answer_text,created_at), PK(turn_id,user_id); exactamente uno según tipo de pregunta
- turn_acknowledgements(turn_id,user_id), PK compuesta
- score_events(turn_id,user_id,delta,reason), UNIQUE(turn_id,user_id,reason)
- game_commands(user_id,key,request_hash,game_id,expires_at), PK compuesta; se devuelve el snapshot vigente y no se cachea el cuerpo.
Restricciones FK, CHECK de estados, puntos no negativos, roles distintos, pertenencia de opción a pregunta validada en servicio o FK compuesta. Índices por pareja/estado, categoría activa y sesiones. Migraciones versionadas y seed ficticio.

## API propuesta
| Método y ruta | Acción |
|---|---|
| POST /v1/auth/register | Crear cuenta |
| POST /v1/auth/login | Emitir sesión |
| POST /v1/auth/google | [Crear cuenta o emitir sesión con Google](07-auth-google.md) |
| POST /v1/auth/refresh | Rotar refresh |
| POST /v1/auth/logout | Revocar sesión |
| GET/PATCH /v1/me | Perfil |
| DELETE /v1/me | Solicitar eliminación (definir política antes de release) |
| POST /v1/couples/invitations | Crear invitación |
| POST /v1/couples/join | Consumir código |
| GET /v1/couples/me | Vínculo actual |
| DELETE /v1/couples/me | Desvincular |
| GET /v1/categories | Catálogo |
| POST /v1/games | Crear partida |
| POST /v1/games/{id}/join | Aceptar |
| GET /v1/games/{id} | Snapshot filtrado |
| POST /v1/games/{id}/turns/{turnId}/answers | Confirmar respuesta |
| POST /v1/games/{id}/turns/{turnId}/skip | Omitir pregunta |
| POST /v1/games/{id}/turns/{turnId}/validate | Validar acierto abierto |
| POST /v1/games/{id}/turns/{turnId}/ack | Confirmar avance |
| POST /v1/games/{id}/cancel | Abandonar |
| GET /v1/games?status=completed&cursor=... | Historial |
| GET /v1/statistics/me | Estadísticas de pareja |
| GET /v1/realtime | Upgrade WSS autenticado |
| POST /v1/realtime/tickets | Emitir ticket de un solo uso para el navegador |

Ejemplo creación: `{ "categoryId":"uuid", "questionCount":5 }`. Respuesta 201 con snapshot. Enviar respuesta: `{ "optionId":"uuid" }` o `{ "answerText":"texto" }`, header Idempotency-Key. Snapshot contiene gameId,status,version,players,turn (id,ordinal,prompt,options,role,ownAnswered,partnerAnswered). Solo REVEALED incluye ambas opciones y puntos del turno. No enviar preguntas futuras ni respuestas privadas. Error uniforme `{ "error": { "code":"TURN_CLOSED", "message":"...", "requestId":"..." } }`. 400 entrada, 401 sesión, 403 permiso, 404 recurso no visible, 409 conflicto, 429 límite. Cursor opaco y límite máximo 50.

## Concurrencia
En transacción: bloquear fila game SELECT FOR UPDATE, verificar membresía vigente/estado/turno, insertar respuesta única, si ambas existen revelar; en selección competitiva comparar y registrar evento de puntos único; en abierta competitiva esperar validación autorizada del titular (propuesta); en casual no puntuar, actualizar score y estado, incrementar version, commit; publicar aviso después. Repetición de misma opción devuelve estado actual sin puntuar otra vez; opción diferente tras confirmación devuelve 409. Idempotency-Key con hash de solicitud evita reutilización incompatible. Aplicar patrón equivalente a skip/ack/join. Orden de bloqueos uniforme. Si falla commit, no publicar. Probar con dos conexiones SQL concurrentes y go test -race.

## WebSocket
REST para comandos; WSS para avisos `{ "type":"game.updated", "gameId":"uuid", "version":12 }`. Otros tipos: `game.invited`, `couple.changed`. No incluir respuestas en eventos. Autenticar handshake con Authorization Bearer en cliente móvil; validar sesión y pertenencia al suscribir y antes de difundir; cerrar conexiones revocadas. Ping/pong, deadlines, cola acotada, un escritor por conexión, desconectar consumidor lento. Cliente reconecta con backoff+jitter y consulta snapshot; ignora versiones viejas y refresca ante saltos o aviso. En espera, refresco REST periódico (propuesta 15 s) para recuperar eventos perdidos. No prometer entrega exactamente una vez.

## Seguridad y operación
Argon2id con parámetros calibrados, tokens de acceso cortos (propuesta 15 min), refresh aleatorio rotado y hash en DB (30 días propuestos), revocación, HTTPS, secretos fuera del repo, SQL parametrizado, límites de tamaño, rate limit login/invitaciones, no loggear respuestas ni tokens. Validar autorización a nivel de objeto en cada endpoint. Definir política de privacidad, borrado y retención antes de release; minimizar respuestas persistidas y excluirlas del historial por defecto. TLS proxy con soporte upgrade, DB privada, backups, healthz/readyz, graceful shutdown. VPS o plataforma de contenedores con WSS; hosting web compartido no asumido compatible.

## Extensión por decisiones de producto
Definir contrato para mode (competitive/casual), questionType (multiple/open/mixed), validación de respuesta abierta por titular tras revelación (propuesta: POST /v1/games/{id}/turns/{turnId}/validate con accepted boolean), idempotencia y autorización. No avanzar ni finalizar puntuación abierta hasta validar. No persistir texto íntimo en historial ni logs. Ajustar migraciones y pruebas antes de F3/F4.
