# Plan de implementación y puertas de aprobación

Base conocida: PR #10 fusionado; comprobar HEAD actual y cambios posteriores. No revertir trabajo ajeno. Leer AGENTS.md y convenciones del repo. Crear rama feat/romantic-liquid-glass desde base acordada, sin publicar ni fusionar automáticamente.

## F0 — Auditoría
Inventariar rutas, widgets, tema, assets, estados de juego, pruebas y dependencias. Leer SKILL.md reales de frontend-design, ui/ux (o equivalente), ponytail/ponytali, superpowers y modern-web-design/modern-web-guidance si están disponibles. Reportar nombres/rutas reales, ausencia y cómo se adaptan a Flutter; no instalar sin permiso. Usar frontend-design para materiales, UI/UX para accesibilidad y flujos, modern-web para motion adaptable, superpowers para planificación y verificación, ponytail para simplicidad si sus instrucciones lo confirman. Resolver conflictos a favor de seguridad, accesibilidad, contrato y AGENTS.md; pedir aclaración si persisten. Ejecutar baseline y capturas. Entregar mapa de archivos y plan antes de cambios amplios.

## F1 — Sistema visual e inicio/categorías
Extender tokens y GlassCard existentes; no crear sistema paralelo. Reutilizar FloatingTabBar, SlidingSegments y CategoryCard del PR #10. Corregir casos 0/1/selección inválida del selector con pruebas. Implementar aurora localizada, CTA reactivo, glass y estados. Incorporar la cuadrícula adaptable aprobada en Categorías y mantener scroll, filtros y modal. Capturas comparables y revisión de contraste. **STOP: esperar aprobación explícita del propietario de Inicio y Categorías.**

## F2 — Juego
AnimatedSwitcher keyed por pregunta/fase; entradas escalonadas y progreso; selección y haptics opcionales. Conservar flujo por bloques y privacidad en entrega del teléfono. Pruebas de doble toque, navegación, reducción de movimiento y respuestas largas. Validar partida local completa.

## F3 — Revelación, online y resultados
Animar solo estados autorizados por el motor existente. Reutilizar GameScoreboard, mantener puntuación y revisión abierta. Espera y ruleta visual sin cambiar resultado del servidor. Reconexión sin repetir celebraciones. Validar dos sesiones online y partida local. Capturas y revisión del propietario.

## F4 — QA y entrega
Aplicar QA-CHECKLIST.md. Medir rendimiento en profile si hay hardware; registrar pendientes. Documentar dependencias, archivos, desviaciones, resultados y rollback. Preparar PR revisable sin merge ni deploy automático. No añadir logros, rachas, sonidos, cambios de catálogo, API o DB sin autorización.

## Motion y dependencias
Preferir herramientas nativas Flutter. flutter_animate solo si reduce complejidad demostrablemente; Rive/Lottie solo con asset aprobado y justificación. Evitar animaciones infinitas fuera de pantalla. No introducir HTML/CSS. Mantener controladores con dispose, claves estables y estados finales inmediatos con movimiento reducido.
