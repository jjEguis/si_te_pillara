# Plan de actualización de la beta

> Para ejecutar el plan, usar `superpowers:executing-plans` y marcar cada tarea al terminar.

El objetivo es permitir el acceso con Google desde la beta web, simplificar la invitación de pareja y crear partidas de 10 rondas con dos fases completas de juego. En línea se puede elegir categoría a mano o con una ruleta. El alcance de producto está descrito en este documento. Se mantienen Flutter, Go, PostgreSQL y las referencias visuales aprobadas.

## 1. Acceso con una cuenta de Google

- [ ] Revisar `mobile/lib/features/online/presentation/online_pair_page.dart` y `account_page.dart`. Verificar en una sesión nueva que **Pareja** muestra **Crear cuenta** e **Iniciar sesión**. En ambas pantallas, dar visibilidad al botón oficial de Google y mantener los formularios por correo. Si falla el SDK, mostrar el error con una opción de reintento.
- [ ] Crear o reutilizar un cliente OAuth web en Google Auth Platform. Autorizar `https://si-te-pillara-beta.si-te-pillara.workers.dev` como origen JavaScript y habilitar las cuentas de prueba si el proyecto está en modo de pruebas. Usar el mismo ID público como `GOOGLE_CLIENT_ID` en Render y en la compilación Flutter. Seguir `docs/07-auth-google.md` y conservar el `API_BASE_URL` actual.
- [ ] En celular, crear el perfil con Gmail desde **Crear cuenta**, cerrar sesión y entrar por **Iniciar sesión** con la misma cuenta. Comprobar que se recupera el mismo perfil. Registrar capturas de las dos pantallas y hacer un commit si hay cambios de código.

## 2. Invitaciones de pareja de seis caracteres

- [ ] En `backend/internal/couples/couples.go` generar seis caracteres con `crypto/rand` y el alfabeto `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, que excluye `I`, `O`, `0` y `1`. Normalizar el código al ingresarlo con `strings.ToUpper(strings.TrimSpace(code))` y validar `^[A-HJ-NP-Z2-9]{6}$`. Conservar la caducidad de 15 minutos, el uso único y el límite de intentos. Los códigos largos ya emitidos podrán canjearse hasta su vencimiento mediante la ruta de validación anterior.
- [ ] Guardar los nuevos códigos como HMAC-SHA256 con una clave estable de Render (`INVITE_CODE_KEY`). En `backend/internal/couples/queries.sql`, usar `ON CONFLICT (code_hash) DO NOTHING RETURNING expires_at` y reintentar con un código nuevo si la consulta no devuelve fila. Regenerar sqlc y actualizar `contracts/openapi.yaml`.
- [ ] En `online_pair_page.dart`, mostrar el código corto completo, conservar la posibilidad de copiarlo y permitir pegarlo o escribirlo en minúsculas. Probar longitud, normalización, colisión, expiración, uso único y canje de una invitación antigua. Verificar el flujo entre dos dispositivos y hacer un commit.

## 3. Diez rondas por partida nueva

- [ ] En `mobile/lib/features/game/domain/local_game.dart`, fijar `roundCount = 10`. En `game_setup_page.dart`, reemplazar el selector 5/10/15 por **10 rondas** y pasar el valor fijo a la selección local y al repositorio online. El catálogo provisional local tiene 15 preguntas de cada tipo en cada categoría. Comprobar que el catálogo de Go tiene cobertura equivalente.
- [ ] En `backend/internal/games/service.go`, usar 10 para toda creación nueva, incluidas las revanchas. Respetar la cantidad guardada al consultar partidas antiguas y devolver el resultado original de un reintento idempotente. Actualizar `contracts/openapi.yaml`. Conservar la restricción de almacenamiento que admite los datos históricos.
- [ ] Probar las diez rondas en local y en línea, con preguntas abiertas y de selección. Comprobar que una partida anterior de 5 o 15 sigue mostrando su total original. Hacer un commit.

## 4. Ruleta y selección manual en línea

- [ ] En `game_setup_page.dart`, ofrecer **Ruleta de categorías** y **Elegir categoría** cuando se juega en línea. La elección manual conserva la lista actual. La ruleta elige una categoría para toda la partida. Usar el catálogo de categorías en línea y los tokens del diseño existente.
- [ ] En `online.dart`, `backend/internal/games/model.go`, `service.go` y `contracts/openapi.yaml`, añadir `categorySelection: "roulette"` como alternativa a `categoryId`. Resolver el sorteo en Go tras comprobar la clave de idempotencia y bajo el bloqueo existente de pareja. Guardar si la categoría proviene de la ruleta. Entre categorías activas con preguntas suficientes, sortear primero las que la pareja todavía no ha jugado por ruleta. Cuando se agoten, priorizar la que lleve más tiempo sin salir. Las elecciones manuales quedan fuera de esa rotación.
- [ ] Cuando Go devuelva la categoría, animar la ruleta hacia ese resultado y entrar a la partida. Mostrar también el nombre en texto y respetar la preferencia de movimiento reducido. La partida conserva una sola categoría y el resultado del servidor se muestra en ambos dispositivos.
- [ ] Probar elección manual, rotación sin repetir durante el primer ciclo, reintento con la misma clave y sincronización entre los dos celulares. Verificar una partida completa tras reconectar y hacer un commit.

## 5. Juego por fases, puntuación y resultados

### Recorrido del jugador

| Fase | En dos celulares | En un celular compartido |
| --- | --- | --- |
| Responder | Cada persona contesta sobre sí misma las mismas 10 preguntas a su ritmo. Al acabar, ve «Tu pareja sigue respondiendo». | Una persona contesta las 10 preguntas y entrega el celular en una pantalla neutra. La otra persona contesta las 10. |
| Adivinar | Cuando ambos terminan de responder, cada persona predice las 10 respuestas de su pareja a su ritmo. Al acabar, ve «Tu pareja sigue adivinando». | Cada persona completa sus 10 predicciones en un bloque, con pantalla neutra al entregar el celular. |
| Revisar | Cuando ambos terminan de adivinar, se revelan todas las respuestas. Cada titular revisa en bloque las predicciones abiertas que recibió y marca cuáles equivalen a su respuesta. Si solo hay selección múltiple, se pasa directo a resultados. | Tras las 20 predicciones, se revisan las preguntas abiertas con la misma regla. |
| Resultados | Al terminar la corrección, ambos ven aciertos, total sobre 10 y ganador o empate. | Se muestra el mismo resumen y se guarda en el historial local. |

El bloque tiene 10 rondas. Durante las respuestas se puede omitir una pregunta para ambos por igual. Un acierto suma 1 punto a quien adivinó. Un fallo suma 0. En selección múltiple se compara la opción elegida. En abiertas, el titular puede dar por válida una respuesta equivalente. Gana quien tenga más puntos. Totales iguales producen un empate. La propuesta es puntuar todas las partidas nuevas y retirar el selector de modo casual de su configuración. Las partidas antiguas conservan su modalidad, duración y reglas originales.

### API y persistencia

- [ ] En la migración siguiente a `00004_google_accounts.sql`, distinguir el flujo anterior del nuevo y guardar la fase del nuevo juego. Reutilizar `turns`, `answers` y `score_events`: cada pregunta ya tiene un turno por titular y las claves distinguen a quien responde de quien predice. Mantener una versión del flujo por partida para que las anteriores se puedan terminar y consultar.
- [ ] En `backend/internal/games/turns.go`, `service.go`, `store.go` y `model.go`, aceptar envíos del participante según la fase y los turnos que le corresponden. Calcular la próxima pregunta con el progreso de esa persona. Guardar cada envío al confirmarlo. Cambiar de fase al confirmar la última entrega requerida en una transacción. Usar la unicidad de los envíos y de los eventos de puntuación para recuperar reintentos sin duplicar datos ni puntos.
- [ ] Ajustar el snapshot y `contracts/openapi.yaml` para devolver la fase, el progreso de cada persona, su pregunta actual y los resultados permitidos para su rol. Antes de completar las predicciones, el servidor solo entrega el contenido propio y el progreso de la pareja. Mantener los avisos de WebSocket sin respuestas y recuperar el estado desde REST al reconectar. Actualizar `contracts/realtime.md`.
- [ ] Al terminar las predicciones, puntuar en Go las preguntas de selección múltiple y habilitar la validación de abiertas. Aceptar cada validación solo del titular correspondiente. Cerrar la partida al guardar la última validación pendiente y calcular el resultado en el servidor. Si las 10 preguntas son de selección, cerrar al terminar las predicciones.

### Flutter y pruebas

- [ ] En `mobile/lib/features/online/data/online.dart` y `presentation/online_game_page.dart`, mostrar **Responde 1 de 10**, **Adivina 1 de 10**, las pantallas de espera, la revisión de abiertas y el resumen final. Usar los avisos existentes para avanzar al desbloquearse la fase y recuperar el progreso al volver a abrir la partida.
- [ ] En `mobile/lib/features/game/domain/local_game.dart`, `local_game_page.dart` y `game_results_page.dart`, ejecutar el mismo recorrido en un celular, con una entrega neutra entre bloques. Mantener las respuestas privadas hasta la revisión y el historial local sin respuestas de los jugadores. Conservar el diseño aprobado.
- [ ] Probar que A puede responder las 10 mientras B sigue en la primera. Confirmar que A solo espera al final del bloque, que cualquiera puede llegar primero y que la misma independencia aplica al adivinar. Probar recarga en mitad de ambas fases, envíos simultáneos, reintentos, acceso de terceros y falta de exposición de respuestas antes de la revisión. Probar un marcador 7–5, un empate y el cierre directo con selección múltiple. Actualizar `docs/02-producto.md` y hacer commits separados para API y Flutter.

## Retomar la partida y volver a jugar

- [ ] Priorizar en **Pareja** una partida que requiera una acción propia. Mostrar el siguiente paso y abrir el progreso guardado con **Retomar partida**. Si no hay partidas activas, ofrecer el último resultado durante 24 horas.
- [ ] Mostrar primero el marcador final. Dejar el detalle de las respuestas como una sección opcional y ofrecer revancha normal o con ruleta en línea. En el servidor, el detalle se conserva durante 24 horas y se entrega solo a los participantes. Los resúmenes del historial no contienen respuestas.
- [ ] Cada confirmación cierra esa respuesta o predicción. La edición de respuestas confirmadas queda fuera de esta actualización.

## Revisión y publicación

- [ ] Ejecutar `flutter analyze` y `flutter test` desde `mobile/`. Ejecutar la suite de Go con PostgreSQL según `backend/README.md`. Comparar las capturas de cuenta, invitación, ruleta, espera y resultados con las referencias aprobadas.
- [ ] Abrir PR con los cambios y la evidencia. En la beta, desplegar primero la API en Render con la configuración nueva y luego publicar Flutter en Cloudflare. Probar el acceso real con Google y una partida en línea desde dos celulares, incluida la reconexión antes de que ambos terminen de adivinar.
