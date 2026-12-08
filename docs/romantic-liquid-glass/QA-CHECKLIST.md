# Checklist de aceptación

Marcar cada punto con PASS / FAIL / PENDIENTE, evidencia y entorno. No afirmar resultados no ejecutados.

## Visual
- [ ] Capturas baseline y finales 360×800, 390×844 y escritorio; tablet si disponible.
- [ ] Inicio y categorías aprobados explícitamente antes de F2.
- [ ] Paleta, fuentes, radios, glass, CTA y nav consistentes con VISUAL-CONTRACT.md.
- [ ] Estados reposo, seleccionado, deshabilitado, carga, error y vacío legibles.
- [ ] No hay overflow con texto largo ni escalado al 200%; safe areas correctas.
- [ ] Contraste medido sobre fondo compuesto: 4.5:1 normal, 3:1 grande y controles relevantes.
- [ ] Teclado web, foco visible, semántica y objetivos táctiles 48 dp.

## Motion
- [ ] Micro 150–220 ms; selección 200–260; navegación 300–400; pregunta 320–420; reveal 500–700; celebración <=1000.
- [ ] Movimiento reducido elimina escalas, desplazamientos, partículas y bucles; estado final inmediato.
- [ ] Sin doble envío, modales duplicados, animaciones repetidas por rebuild ni controladores vivos tras dispose.
- [ ] Aurora pausada fuera de pantalla; blur acotado; sin efectos permanentes innecesarios.
- [ ] Selector probado con 0, 1, N opciones y valor inexistente.

## Regresión funcional
- [ ] Partida local completa, entrega privada, abiertas, omisión, revancha, historial.
- [ ] Online con dos sesiones, desconexión/reconexión, ruleta, resultados e historial.
- [ ] Nombre dinámico correcto; no se muestran respuestas privadas anticipadamente ni se registran en logs.
- [ ] Puntuación, empate, modo casual y competitivo conservados; lector de pantalla recibe valor final.
- [ ] Sin cambios no autorizados en API, DB, catálogo, reglas ni rutas.

## Verificación técnica
- [ ] dart format (archivos modificados), flutter analyze, flutter test, flutter build web; registrar comandos exactos y salidas.
- [ ] CI Go y Flutter sin regresiones; verificar ejecución nativa, no asumir éxito por PR #10.
- [ ] Perfilado en hardware real si disponible: objetivo 60 FPS (16.7 ms/frame); registrar tiempos UI/raster y dispositivo, no inventar métricas.
- [ ] Android/iOS físicos: marcar pendiente si no hay hardware/SDK. Probar fallback sin blur y haptics no disponibles.
- [ ] Entrega con lista de archivos, dependencias/licencias, capturas, limitaciones, rollback y estado de CI.
