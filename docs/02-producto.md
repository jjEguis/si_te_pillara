# Especificación funcional

## MVP

Inicio, exploración, juego competitivo local y remoto, perfil, vinculación, historial y resultados. Sin chat, pagos, ranking global ni preguntas generadas por IA. La app es gratuita inicialmente. La pregunta diaria queda para una fase posterior. El registro se usa para jugar en línea y retomar el progreso.

Las categorías son Nuestra historia, ¿Cuánto me conoces?, Preguntas trampa, Nuestro futuro, Sin filtros y Conexión profunda. Si te pillara está dirigida a personas mayores de 18 años. Las partidas nuevas usan preguntas de selección múltiple con cuatro opciones y un emoji acorde con cada respuesta. Sin filtros reúne preguntas y respuestas de tono sexual. El resultado no es una medida psicológica de la relación. En línea se puede elegir una categoría o dejar que la ruleta elija una para toda la partida. La ruleta prioriza las categorías disponibles que aún no salieron para la pareja y después las que llevan más tiempo sin salir.

## Partidas nuevas

Todas las partidas tienen 10 rondas con las mismas preguntas para ambas personas. Cada persona confirma sus respuestas sobre sí misma a su ritmo. Cuando ambas terminan, cada una adivina las respuestas de su pareja, también a su ritmo. La app conserva cada confirmación. En línea se puede volver desde la tarjeta de **Pareja**, que indica qué hacer o quién sigue jugando.

Al terminar las predicciones se revelan las respuestas. La selección múltiple se corrige al comparar opciones. En partidas anteriores con preguntas abiertas, quien dio la respuesta original decide si la predicción fue equivalente. Cada acierto suma un punto a quien adivinó. Gana quien tiene más puntos y los totales iguales producen un empate. Se muestra primero el marcador y se puede abrir el detalle o iniciar una revancha.

En la fase de respuestas se puede omitir una pregunta para ambos jugadores. En local también se puede omitir durante las predicciones. El marcador refleja las oportunidades válidas y las omisiones. Si se omiten todas, el resumen indica que no hay un resultado competitivo. Abandonar cierra la partida y no cuenta como una derrota. Las partidas creadas antes del cambio conservan sus reglas y duración originales.

## Flujos

- **Local.** Pantalla neutra al entregar el celular entre bloques. Las respuestas se guardan en memoria durante la partida y el detalle queda disponible hasta salir del resultado. Al tocar una partida en el historial se muestran los nombres de ambos jugadores, la categoría y el tipo de preguntas. Las partidas guardadas antes de este cambio conservan el resumen original.
- **Remoto.** Registro o acceso, vinculación por código de seis caracteres y de un solo uso, invitación a partida y progreso independiente. La persona que recibe la invitación debe aceptarla. El detalle de resultados está disponible para los dos participantes durante 24 horas. El historial guarda resúmenes.
- **Estadísticas.** Desde una misma pantalla se consultan el resumen y el historial de partidas terminadas. Cada partida indica si fue local o en línea. Los aciertos competitivos combinan las oportunidades de ambos modos y el historial en línea corresponde a la pareja activa.
- **Pareja.** Un vínculo activo por usuario. Desvincular requiere confirmación, cancela las partidas activas y revoca el acceso al historial compartido. La eliminación de cuenta y la retención general quedan pendientes de definición antes de la publicación final.

## Estados y criterios de aceptación

- El ciclo remoto sigue `WAITING → ACTIVE → COMPLETED`. Al abandonar, pasa de `WAITING` o `ACTIVE` a `CANCELLED`.
- En el flujo nuevo las fases son `ANSWER → PREDICT → REVIEW → RESULTS`. En una partida de selección múltiple, la corrección automática lleva directamente al resultado.
- Cualquiera puede terminar su bloque antes que su pareja. Confirmar una respuesta, reconectar o reintentar no adelanta a la otra persona ni duplica puntos.
- El servidor determina los participantes, la fase y el marcador. Las respuestas ajenas quedan ocultas hasta que ambas personas terminan de adivinar.
- Los códigos propios, vencidos o usados se rechazan. Las categorías sin suficientes preguntas se excluyen de la ruleta.
