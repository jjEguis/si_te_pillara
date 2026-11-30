# Instrucciones para Codex
Lee README y todos los docs antes de editar. Si hay contradicción, consulta al propietario; no cambies stack ni diseño unilateralmente. Trabaja por fases, empieza exclusivamente F0/F1. No construyas todo de una vez.

- Flutter/Dart para Android/iOS, Go/Chi y PostgreSQL, monolito modular. Sin Redis ni microservicios iniciales.
- Inspecciona references/screens-approved.png y references/moodboard-approved.png: son las referencias maestras aprobadas y prevalecen sobre las anteriores. Logos son exploraciones, no decisión final. Usa wordmark provisional.
- No uses un tema Material genérico, emojis como arte principal, ni screenshots como UI. Implementa widgets reales, tokens y navegación. No inventes pantallas adicionales.
- Usa datos mock y contratos de repositorio; no simules backend como si fuera real. No añadas paquetes sin justificación.
- Mantén código feature-first y límites de módulos. No exponer respuestas ajenas ni confiar en puntuación remota del cliente.
- Ejecuta análisis y tests disponibles; si falta SDK o emulador, reporta bloqueo y no afirmes haber verificado visualmente. No avances a F2 sin aprobación de capturas de Inicio/Explorar.
- Entrega resumen de archivos, comandos, resultados, capturas y decisiones pendientes. Actualiza docs cuando se aprueben cambios.
