# Especificación funcional
## MVP
Inicio, exploración, modo competitivo local y remoto, perfil, vinculación, historial y resultados. Sin chat, pagos, ranking global ni preguntas generadas por IA. Modo casual sin puntos incluido en MVP; pregunta diaria queda para fase posterior. Aplicación gratuita inicialmente. Registro solo para online y guardar progreso en cuenta.

Categorías: Nuestra historia, ¿Cuánto me conoces?, Preguntas trampa, Nuestro futuro, Sin filtros, Conexión profunda. Ambos modos admiten preguntas abiertas y de selección múltiple. En competitivo abierto, el titular valida el acierto después de revelar ambas respuestas (propuesta pendiente de confirmación); sin IA. Sin filtros es opcional, con posibilidad de omitir sin penalización. No presentar el resultado como medida psicológica del amor.

## Reglas propuestas
Partida de 5, 10 o 15 preguntas (15 provisional), cada pregunta tiene dos turnos (uno por jugador como titular). En cada turno titular responde sobre sí mismo y pareja predice su opción. Ambos pueden enviar en cualquier orden en remoto. Cada acierto suma 1 al predictor, fallo: 0. En preguntas abiertas se propone validación del titular. En casual no hay puntos ni ganador. Empate válido. Sin bonus de velocidad. Si se omite un turno, se omite también el turno espejo de esa pregunta para mantener oportunidades iguales; si ya hubo puntos en el espejo, se revierten en la misma transacción. Mostrar omisiones claramente. No revelar respuesta antes de ambas confirmaciones. Resultado con aciertos, oportunidades válidas y puntos. Si no hay oportunidades válidas, mostrar sin resultado competitivo.

## Flujos
- Local: nombres temporales, categoría, cantidad, respuesta secreta, pantalla neutra de entrega, predicción, revelación, cambio de roles, resultados. No enviar respuestas al servidor. Historial local opcional sin contenido íntimo.
- Remoto: registro/login, vincular por código de un solo uso, crear partida, aceptar invitación, responder, esperar, revelar, confirmar continuación, resultados. Si alguien sale, conservar partida y permitir reanudar o abandonar. Abandono no cuenta como derrota.
- Pareja: un vínculo activo por usuario; desvincular requiere confirmación y revoca acceso a partidas activas. Historial compartido deja de ser accesible tras desvinculación (política inicial propuesta). Eliminación de cuenta y retención requieren definición antes de publicar.

## Estados
WAITING -> ACTIVE -> COMPLETED; WAITING/ACTIVE -> CANCELLED. Turno OPEN -> REVEALED -> ADVANCED (en competitivo abierto, validación antes de avanzar); SKIPPED alternativa a REVEALED. Ambos confirman avance en remoto; reintentos no duplican avance. Solo participantes pueden actuar. El servidor determina roles, pregunta, turno y puntos. Cliente no decide ganador remoto.

## Criterios de aceptación
- Dos personas obtienen igual número de oportunidades válidas.
- Respuesta ajena nunca aparece en payload previo a revelación.
- Reintentar envío no duplica puntos; reconectar recupera estado.
- No se puede aceptar invitación propia, vencida o usada.
- Categoría sin preguntas suficientes informa y no inicia partida.
- No se muestran pantallas vacías, errores técnicos crudos ni botones sin acción.
- El usuario puede abandonar o saltar contenido incómodo.
