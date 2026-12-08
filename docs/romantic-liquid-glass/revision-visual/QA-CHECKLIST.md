# QA · Revisión de fidelidad visual

Registra `PASS`, `FAIL` o `PENDIENTE` con evidencia, comando y entorno. La lista se completa durante la implementación.

## Capturas y fidelidad

- [ ] Abrir las cuatro referencias y confirmar que se usó [el tablero de brillo moderado](../references/Si%20te%20pillara_%20Conexi%C3%B3n%20en%20pareja.png) como fuente principal. Registrar por vista cualquier diferencia relevante de composición, proporciones, brillo o contenido.
- [ ] Capturar antes y después con los mismos datos sintéticos, fuentes, escala y estados. Matriz mínima por pantalla principal de 360 × 800, 390 × 844 y escritorio de 1440 × 900. Incluir tablet de 768 × 1024 si el entorno lo permite. Revisar el caso estrecho de 320 px y el texto al 200 % por separado.
- [ ] Comparar Inicio, Categorías, Estadísticas y Nueva partida con sus paneles equivalentes del tablero final. La revisión visual comprueba posiciones, jerarquía, ancho de contenido, densidad, ajuste de nombres y descripciones, curvas, luz y safe areas.
- [ ] Capturar a 390 × 844 las variantes funcionales: filtros y vista previa, local/online, pregunta normal/seleccionada/abierta, predicción, entrega privada, acierto/fallo/revisión pendiente, resultados con datos, Pareja, acceso, espera, ruleta, carga, error y vacío. Añadir prueba visual de empate y ausencia de historial.
- [ ] Revisar sombras y reflejos a brillo moderado. La imagen anterior más brillante es una ayuda para entender materiales. El resultado nunca depende de usar una captura, un marco de teléfono o texto rasterizado como UI.
- [ ] Medir contraste sobre el fondo compuesto donde realmente vive cada elemento. Al menos 4,5:1 en texto normal, 3:1 en texto grande y 3:1 para señales indispensables de los controles. Registrar muestras del CTA, texto sobre retrato, descripción de una tarjeta, opción seleccionada, estado de revisión y foco.
- [ ] Confirmar lectura sin recortes al 200 %, objetivos táctiles de 48 dp o más, foco visible, navegación con Tab y Enter y semántica de selección/carga/progreso. Capturar la cuadrícula en tamaño estándar y el cambio a una columna. Verificar teclado en preguntas abiertas y formularios en mobile/web.

## Movimiento y datos

- [ ] Validar los tiempos del [contrato visual](VISUAL-CONTRACT.md) con una grabación breve de selección, transición, ruleta y resultado si el entorno lo permite. En movimiento reducido, selección y resultado llegan al estado final sin traslados, escala, partículas o bucles.
- [ ] Comprobar que la aurora pausa cuando sale de pantalla o la app pierde foco. Las superficies de listas mantienen blur acotado o usan tinte. Medir UI y raster en profile si hay hardware y registrar el dispositivo y entorno. Marcar pendientes donde no haya SDK o hardware.
- [ ] Verificar que espera y carga reflejan estados reales. Un progreso indeterminado conserva mensaje legible. La ruleta y los puntos coinciden con el resultado real. Abrir el historial o recargar una partida terminada muestra la puntuación final y no repite el conteo.
- [ ] Confirmar que no existe destino, contador ni pantalla de racha en el recorrido. Los elementos ilustrativos de Ajustes y los datos ficticios del tablero quedan fuera de la UI.

## Regresión de flujos

- [ ] Local completa por bloques: configurar, responder y adivinar, doble toque de enviar/omitir, entrega neutral, pregunta abierta con respuesta extensa, revisión, marcador, empate, revancha e historial. Inspeccionar árbol visual y accesible durante la entrega. Verificar `autofillHints: null` en respuestas abiertas.
- [ ] Dos sesiones remotas contra la API local: vínculo, invitación, ruleta, espera, desconexión/reconexión, validación abierta, omisión, resultado, revancha e historial. La pareja no recibe respuestas antes de la fase autorizada. Verificar acceso por correo aunque OAuth de Google no esté configurado.
- [ ] Volver, filtros, cambio de ruta, nombres largos, datos guardados antes del rediseño y catálogo sin opciones suficientes se comportan según el flujo actual. Mantener nombres reales y etiquetas existentes. Verificar que los marcadores de error/carga no exponen respuestas ni credenciales.
- [ ] Validar que el diff de implementación abarque presentación, recursos aprobados y pruebas. Catálogo, API, DB, rutas funcionales y reglas se conservan.

## Verificación técnica y entrega

- [ ] Registrar salida de `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze`, `flutter test`, `flutter build web`, `go test -race ./...` con PostgreSQL de prueba y `go vet ./...`.
- [ ] Registrar estado de Android/iOS, lector de pantalla, dispositivos, OAuth real y CI remoto. La revisión web y las pruebas de widgets no atribuyen resultados a dispositivos físicos.
- [ ] Adjuntar capturas con nombres que identifiquen pantalla, estado y viewport, lista de archivos y commits, dependencias y licencias si cambian, limitaciones y referencia para rollback. La revisión del propietario decide la aprobación visual.
