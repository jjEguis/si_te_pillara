# Plan de implementación · Revisión visual de Romantic Liquid Glass

> Para agentes, usa `executing-plans` con los pasos marcados. Si el propietario autoriza delegación, puedes usar `subagent-driven-development`. Un commit por etapa terminada y verificada.

**Objetivo**

Recomponer las pantallas de Flutter según los tableros nuevos con el brillo de la versión final y el flujo funcional actual.

**Arquitectura**

Extender `PillaraTokens`, `GlassCard`, `PillButton`, `FloatingTabBar`, `SlidingSegments` y los componentes `Game*` existentes. Las decisiones de layout pertenecen a las pantallas de cada feature. La navegación y la presentación consumen los modelos ya existentes. La lógica de partida sigue en el dominio local y en Go.

**Stack**

Flutter 3.50.1, Dart 3.14.0, Go y PostgreSQL existentes. [Spec](SPEC.md) · [Contrato visual](VISUAL-CONTRACT.md) · [Checklist](QA-CHECKLIST.md).

## Preparación y límites

- [ ] Leer `AGENTS.md`, la documentación de la rama, las cuatro imágenes y las skills del [encargo](README.md). Si la referencia principal no se puede abrir, resolver ese acceso antes de decidir la composición.
- [ ] Ejecutar `git status --short --branch`, `git fetch origin main`, `git log --oneline -8` y `git merge-base HEAD origin/main`. La rama visual contiene la base funcional del trabajo. Si aparece un `main` posterior, revisar los cambios y conservar las correcciones y commits de la rama visual en un entorno aislado. Resolver conflictos que alteren comportamiento con el propietario.
- [ ] Ejecutar desde `mobile/` `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` y `flutter build web`. La entrega anterior verificó 29 pruebas. Registrar SDK, visor, tamaños, datos y cualquier fallo previo.
- [ ] Capturar la rama de partida en los tamaños del checklist y enumerar las diferencias de composición y material. Cada etapa conserva el cambio mínimo que las resuelve. Las referencias nunca se copian en la app como pantallas.

## Etapa 1 · Material, Inicio y Categorías

**Archivos:** `mobile/lib/app/theme/pillara_theme.dart`, `mobile/lib/shared/widgets/design_widgets.dart`, `floating_tab_bar.dart`, `sliding_segments.dart`, `mobile/lib/features/home/presentation/home_page.dart`, `mobile/lib/features/catalog/presentation/{categories_page,category_card}.dart`.

**Prueba:** `mobile/test/widget_test.dart` y `mobile/test/sliding_segments_test.dart`.

- [ ] Confirmar la cobertura de vista adaptable. En la prueba de 390 px, comprobar que las dos primeras categorías comparten fila y la primera queda a la izquierda. A 320 px y al 200 %, comprobar que las tarjetas relevantes forman una sola columna. Confirmar un solo modal ante doble toque y categoría preseleccionada.
- [ ] Recomponer Inicio con marca y corazón en el mismo grupo, texto, retrato integrado, acciones y nav en el orden del tablero final. Sustituir la aserción previa que centraba el corazón sobre el retrato por una comprobación geométrica de marca arriba y CTA debajo del centro de la foto. Verificar también entrada por teclado, botón a 200 % y vínculo.
- [ ] Ajustar fondo, reflejos y superficies. Mantener filtro, catálogo, scroll y contenido de vista previa. Evaluar título, copy y espacio vertical contra el tablero final desde 360 px.
- [ ] Ejecutar `flutter test test/widget_test.dart test/sliding_segments_test.dart` y `flutter analyze`. Capturar ambos tamaños de móvil y escritorio. Registrar diferencias y hacer el commit local de la etapa.

## Etapa 2 · Estadísticas, historial y configuración

**Archivos:** `mobile/lib/features/game/presentation/{local_statistics_page,game_setup_page,game_frame}.dart`, `mobile/lib/features/online/presentation/online_history_page.dart`. Consultar `mobile/lib/features/game/data/local_game_history.dart` como fuente de datos, manteniendo su formato.

**Prueba:** `mobile/test/local_game_history_test.dart` y `mobile/test/widget_test.dart`.

- [ ] Añadir o extender una prueba de widget con historial que mezcle una partida actual y una previa sin nombres o categoría. Comprobar que la más reciente alimenta «Última partida», que el historial conserva ambas y que la ausencia de campos no produce etiquetas ficticias. Cubrir también el resumen sin partidas competitivas puntuables.
- [ ] Reordenar el resumen bajo el selector existente. Derivar panel reciente, puntuación y porcentaje de los resúmenes ya cargados. Mantener fecha, tipo/categoría si existen y la vista de detalle. Centrar la columna en escritorio.
- [ ] Recomponer Nueva partida con los controles y acciones existentes. Mostrar panel de jugadores únicamente en local. Verificar que cambiar de local a remoto y volver conserva las selecciones y borradores que hoy mantiene el flujo. Verificar categoría precargada, carga fallida y falta de categorías para el tipo solicitado.
- [ ] Ejecutar `flutter test test/local_game_history_test.dart test/widget_test.dart` y `flutter analyze`. Capturar resumen con datos, historial, vacío, configuración local y configuración online. Hacer el commit de etapa.

## Etapa 3 · Preguntas, entrega, revelación y resultados

**Archivos:** `mobile/lib/features/game/presentation/{game_frame,game_question,local_game_page,game_reveal,game_scoreboard,game_results_page}.dart`, `mobile/lib/features/online/presentation/online_game_page.dart`.

**Prueba:** `mobile/test/widget_test.dart`, `mobile/test/local_game_test.dart` y `mobile/test/online_game_test.dart`.

- [ ] Ejecutar primero la prueba de doble toque y la de respuesta extensa al 200 %. Al tocar dos veces Enviar u Omitir, afirmar que solo cambia una ronda. En la entrega afirmar que se retira el campo y que Chrome/Brave no incluye el texto anterior en el árbol accesible.
- [ ] Ajustar estructura y materiales de responder y adivinar. Conservar identidad por pregunta/fase y `autofillHints: null`. Probar ausencia de animación del estado de entrada en movimiento reducido y de repetición al reconstruir la misma pregunta.
- [ ] Aplicar la composición comparativa de revelación. Verificar estado pendiente sin puntos, acierto confirmado con punto solo cuando corresponda, fallo, empate, casual, omisión y resultado histórico. Reusar la misma presentación de marcador para local y remoto.
- [ ] Ejecutar `flutter test test/widget_test.dart test/local_game_test.dart test/online_game_test.dart` y `flutter analyze`. Capturar selección en reposo/activa, abierta, predicción, entrega, revisión, acierto y resultados. Hacer el commit de etapa.

## Etapa 4 · Pareja, espera, ruleta, acceso y estados

**Archivos:** `mobile/lib/features/online/presentation/{online_pair_page,account_page,online_game_page,online_history_page}.dart`, `mobile/lib/features/game/presentation/{game_setup_page,game_reveal}.dart`.

**Prueba:** `mobile/test/account_page_test.dart`, `mobile/test/online_game_test.dart` y `backend/internal/api/phases_test.go`.

- [ ] Comprobar que sin sesión se pueden identificar las acciones reales de acceso y registro, que el flujo de vínculo conserva código y reintento y que un juego en progreso se puede retomar. Mantener comprobable el acceso por correo con Google sin configurar.
- [ ] Aplicar al panel de Pareja, a la espera y a los formularios el lenguaje visual del tablero de cobertura. Estilizar carga y errores en el lugar donde ocurren. Comprobar que un error de red permite reintentar solo la operación existente y que el progreso indeterminado sigue sin porcentaje.
- [ ] Verificar la correspondencia entre categoría de ruleta y resultado remoto, igual con movimiento reducido. Confirmar que la reconexión y la recarga recuperan el progreso autorizado y que volver a abrir el resultado muestra marcador final sin repetir celebración.
- [ ] Ejecutar `flutter test test/account_page_test.dart test/online_game_test.dart` y `flutter analyze`. Validar la ruleta y los bloques con el backend actual y dos sesiones de web. Capturar acceso, Pareja, ruleta, espera, error y vacío. Hacer el commit de etapa.

## Etapa 5 · QA y entrega

- [ ] Revisar toda la matriz de [QA](QA-CHECKLIST.md), contrastes, capturas y regresiones. Presentar una comparación de las cuatro pantallas del tablero final y una galería de los flujos.
- [ ] Ejecutar `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze`, `flutter test` y `flutter build web`. Desde `backend/`, ejecutar `go test -race ./...` con PostgreSQL aislado y `go vet ./...`.
- [ ] Documentar resultados, desvíos, hardware disponible, rollback y commits. Registrar lo que depende de CI remoto, OAuth real o hardware físico. Hacer el commit de evidencia.
- [ ] Entregar vista previa, capturas y verificación para revisión del propietario. Mantener la rama local hasta que el propietario autorice la integración o publicación.
