# Revisión de F2

La vista previa de Docker ejecuta el juego local en [Nueva partida](http://localhost:8085/#/game/setup).

| Pantalla | Captura |
| --- | --- |
| Nueva partida | [360 × 800](nueva-partida-360x800.png) · [390 × 844](nueva-partida.png) |
| Pregunta de selección | [390 × 844](pregunta-seleccion.png) |
| Pregunta abierta | [390 × 844](pregunta-abierta.png) |
| Entrega del teléfono | [390 × 844](entrega.png) |
| Revelación | [Selección](revelacion.png) · [Abierta](revelacion-abierta.png) |
| Resultados | [390 × 844](resultados.png) |
| Estadísticas locales | [390 × 844](estadisticas.png) |

La partida registrada en estas capturas se jugó en Brave contra la
compilación web de Flutter servida por Docker. Impeccable capturó y ayudó
a revisar Nueva partida a 360 × 800 y 390 × 844. El SDK y el dispositivo
Android siguen pendientes para la validación nativa.

Desde `mobile/`, `flutter analyze` termina sin incidencias, `flutter test`
ejecuta 11 pruebas y `flutter build web --no-web-resources-cdn` produce la
compilación probada en el navegador.
