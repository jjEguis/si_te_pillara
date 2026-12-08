# Si te pillara — SPEC de evolución visual y motion

Estado: dirección artística aprobada por el propietario; implementación pendiente de validación visual. Base: PR #10 fusionado en main (8 dic 2026). Plataforma: Flutter web, Android e iOS; backend Go sin cambios previstos.

## 1. Objetivo y alcance
Elevar la percepción de calidad mediante glassmorphism selectivo, continuidad espacial y microinteracciones. Mantener la identidad, navegación, seis categorías reales, modos local/online, reglas, bloques de respuesta/predicción, privacidad, historial y puntuación existentes. No añadir logros, rachas, categorías ni cambios de API en esta fase. La referencia approved-concept.png es obligatoria para dirección artística y materiales; no es contrato literal de contenido, rutas ni categorías.

## 2. Skills y proceso para Codex
Antes de editar, inspeccionar AGENTS.md, git status, main, tema, rutas, widgets y pruebas. Enumerar skills disponibles y leer sus SKILL.md reales. Los nombres siguientes son candidatos, no se presupone instalación ni equivalencia exacta:
- frontend-design: dirección visual, composición, tipografía, evitar estética genérica; adaptar recomendaciones a Flutter.
- ui/ux (o ui-ux-pro-max si existe): jerarquía, contraste, accesibilidad, estados, flujos y revisión de usabilidad.
- ponytail (el nombre exacto debe verificarse; el usuario lo llamó ponytali): simplificar implementación, evitar abstracciones y dependencias innecesarias si esa es la finalidad de la skill instalada.
- superpowers: planificación, diseño antes de código, TDD, revisión y verificación según sus instrucciones reales.
- modern-web-design / modern-web-guidance: composición adaptable y motion para web; traducir a Flutter, no introducir HTML/CSS ni reescribir el stack.
Si una skill no existe, informar y aplicar sus objetivos como criterios manuales; no inventar instrucciones ni instalar automáticamente. Prioridad: AGENTS.md y requisitos del proyecto, accesibilidad, frontend-design/UI-UX, proceso de superpowers, simplicidad. Usar una rama feat/romantic-liquid-glass y PR revisable; no fusionar automáticamente.

## 3. Sistema visual
Conservar tokens existentes como fuente de verdad; valores de referencia: fondo #121015, superficie #3A2A3B, rosa #E9A9C7, violeta #9575CD, melocotón #F5B18E, texto claro #F5E8F1. Serif editorial existente para títulos y Manrope para UI; no descargar nuevas fuentes sin necesidad. Márgenes 24 dp, tarjetas 20–24 dp, botones 28 dp, navegación 32 dp. Altura táctil mínima 48 dp. Glass normal: tinte de superficie 65–85% de opacidad, borde claro 12–20%, blur sigma 12–18 solo donde haya fondo visible. Glass elevado: sigma 18–24, borde 20–30%, sombra suave. Selección: borde rosa y tinte 15–25%, icono/check y texto, nunca color solo. CTA principal: gradiente rosa/melocotón opaco, texto oscuro. Evitar brillo permanente en todos los elementos; limitar a un foco por pantalla. Contraste WCAG AA: 4.5:1 texto normal, 3:1 grande y controles relevantes; medir sobre fondo real. Si no cumple, aumentar opacidad. Mantener tema claro si existe, con tokens propios.

## 4. Motion tokens
Micro 150–220 ms; selección 200–260 ms; navegación 300–400 ms; cambio de pregunta 320–420 ms; revelación 500–700 ms; celebración <=1000 ms. Curvas easeOutCubic para entrada, easeInCubic para salida, easeInOutCubic para desplazamiento; overshoot leve solo en celebración. Movimiento reducido: eliminar desplazamiento, escala, parallax, partículas y bucles; estado final inmediato. No bloquear interacción ni añadir esperas artificiales. Cancelar controladores al desmontar; pausar efectos fuera de pantalla o al perder foco.

## 5. Pantallas y comportamiento
| Pantalla | Implementación | Criterio |
|---|---|---|
| Inicio | Aurora de dos o tres luces lentas (ciclo 12–20 s), imagen existente con gradiente oscuro, CTA con escala .97 al pulsar y halo sutil | Un único CTA principal; no cambiar navegación ni agregar accesos del mockup sin aprobación |
| Categorías | Cuadrícula aprobada de dos columnas con alternativa de una columna para anchos estrechos y texto ampliado. Conservar filtros, glass selectivo y animación de 260 ms. Transición compartida hacia configuración cuando la ruta lo permita | Preservar nombres, descripciones y scroll. Abrir una sola vista previa por interacción |
| Configuración | Mantener SlidingSegments de 240 ms, animar aparición de controles condicionales 200 ms | No reiniciar selecciones ni cambiar reglas; evitar salto de layout |
| Preguntas | AnimatedSwitcher con key de pregunta/fase, fade + desplazamiento 12–20 dp; opciones escalonadas 35–50 ms (máximo 150 ms total), selección con borde/check y escala breve; progreso interpolado 300 ms | Respuesta y foco estables; sin animación por rebuild; no enviar doble respuesta |
| Entrega privada local | Transición corta y pantalla opaca con nombre del siguiente jugador; candado opcional al confirmar | Nunca mostrar respuesta previa ni capturas transitorias de datos privados |
| Online | Estado de espera con pulso suave y texto real; confirmación al recibir estado del servidor; ruleta con desaceleración visual sobre resultado autorizado | Sin simular presencia, sin cambiar resultado ni temporización del servidor; reconexión sin repetir celebración |
| Revelación | En el punto de revisión permitido por el flujo actual, tarjetas de predicción/respuesta, flip o fade 500–600 ms; acierto con onda rosa y +1 solo si corresponde; fallo neutro violeta; coincidencia mutua solo si ambos aciertos están confirmados | No revelar antes de autorización, no inventar puntuación ni modificar revisión de abiertas |
| Resultados | Conservar GameScoreboard de PR #10 (700 ms), mejorar superficies y jerarquía; partículas breves opcionales | Mostrar puntuación real, empate correcto, no repetir conteo por rebuild |
| Historial/estadísticas | Glass en paneles destacados, entrada de gráficos solo al abrir, mantener SlidingSegments y detalles del PR #9 | No modificar persistencia ni métricas |

## 6. Arquitectura Flutter
Inspeccionar rutas reales antes de crear archivos. Reutilizar mobile/lib/app/theme/pillara_theme.dart, shared/widgets/design_widgets.dart, floating_tab_bar.dart, sliding_segments.dart, features/catalog/presentation/category_card.dart y categories_page.dart, features/game/presentation/game_scoreboard.dart, game_setup_page.dart y local_statistics_page.dart. Propuesta: tokens de motion en app/theme; extender GlassCard existente con variantes en vez de duplicarlo; widget de transición de pregunta dentro de feature game; componente de revelación compartido local/online solo si contratos coinciden. Mantener lógica de dominio y repositorios separados de presentación. Corregir SlidingSegments para 0/1 opciones y selección inexistente con contrato explícito y pruebas. Priorizar AnimatedSwitcher, TweenAnimationBuilder, AnimatedAlign, Hero, AnimationController, CustomPainter y HapticFeedback. flutter_animate opcional si reduce código; Rive/Lottie solo con asset aprobado y beneficio probado; no añadir ambos por defecto. Haptics opcionales, no asumir soporte web. No introducir dependencias sin justificar tamaño, licencia y compatibilidad.

## 7. Rendimiento y accesibilidad
Usar ClipRRect para acotar BackdropFilter; no aplicar blur a pantalla completa ni a cada tarjeta de listas largas; preferir superficies tintadas y degradados estáticos. RepaintBoundary donde perfilado lo justifique, CustomPainter con repaint localizado. Fallback sin blur en equipos lentos o modo reducido según política de calidad visual. Mantener texto escalable hasta 200%, navegación teclado web, foco visible, semántica de selección, lectura de puntuación final (no cada incremento), safe areas y tamaños táctiles. Probar 360x800, 390x844, tablet y escritorio web. Objetivo 60 FPS (16.7 ms/frame), 120 Hz si viable (8.3 ms); medir en profile sobre hardware real, no prometer resultados sin medición. No registrar respuestas privadas en logs o analytics.

## 8. Entrega incremental
1. Auditoría y capturas baseline; confirmar tokens y discrepancias antes de cambios amplios; el concepto ya está aprobado.
2. GlassCard/tokens, inicio, navegación y categorías; validar contraste y rendimiento.
3. Preguntas, progreso, entrega privada, feedback y transiciones de fase.
4. Revelación y resultados, espera online y ruleta sin tocar reglas.
5. QA, comparación visual, documentación y PR. Logros/rachas/sonidos quedan fuera; requerir aprobación aparte.

## 9. Pruebas y aceptación
- Ejecutar dart format, flutter analyze, flutter test y flutter build web; CI backend existente sin regresiones. Registrar comandos y resultados reales.
- Widget tests: selector 0/1/N, cambio de pregunta, selección, doble toque, movimiento reducido, navegación, empate, puntuación final, reconexión y no repetición de animación.
- Pruebas de integración: partida local completa y online con dos sesiones; privacidad, bloques, revisión abierta, omisión, revancha e historial sin regresiones.
- Golden/capturas comparables con fuentes cargadas y tamaños definidos; probar texto largo y escalado. Revisar Android/iOS reales; si no hay SDK o hardware, marcar pendiente, no declarar aprobado. PR #10 tuvo CI Flutter y Go exitoso, nativo cancelado: no asumir validación nativa.
- Entregar lista de archivos, dependencias, capturas antes/después, métricas de perfilado disponibles, limitaciones y pasos de rollback. No cambiar API, DB, catálogo, marca ni reglas sin autorización.

## 10. Instrucción de ejecución para Codex
Lee este SPEC y AGENTS.md, verifica skills instaladas y estado del repo. Presenta plan por fases y discrepancias antes de implementar. Conserva el diseño original y toma el mockup como referencia de materiales, no de estructura o categorías. Implementa en incrementos pequeños con pruebas. No improvises funcionalidades. Si una decisión afecta el flujo, privacidad, rendimiento o identidad, solicita aprobación. No publiques ni fusiones sin autorización.

## 11. Documentos vinculantes
Leer VISUAL-CONTRACT.md, IMPLEMENTATION-PLAN.md y QA-CHECKLIST.md antes de editar. La aprobación del concepto no equivale a aprobación de capturas de implementación. Detenerse tras la fase visual inicial para revisión del propietario.
