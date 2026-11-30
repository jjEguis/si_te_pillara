# Si te pillara · Flutter

Usa Flutter 3.50.1 y Dart 3.14.0. Desde `mobile/`:

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run
```

Para abrir la app en un navegador, ejecuta `flutter run -d chrome`.
**Jugar ahora** abre la configuración de partida. En Categorías puedes
ver ejemplos y comenzar con una categoría preseleccionada. La partida
local funciona en un solo teléfono, con modo competitivo o casual y
preguntas abiertas, de selección múltiple o mixtas. Puedes elegir 5, 10
o 15 rondas. En competitivo, la persona que respondió valida los
aciertos en las preguntas abiertas.

En Estadísticas puedes consultar el historial de las últimas 30 partidas
completadas en el dispositivo. Se guardan la fecha, el modo, los puntos
y los totales de rondas jugadas y omitidas. La pantalla de resultados
permite jugar de nuevo con la misma configuración.

La [revisión de F2](../docs/review/f2/README.md) reúne las capturas y la
verificación del flujo local.

## Catálogo provisional

`assets/catalog/categories.json` contiene las categorías y los filtros.
Cada archivo con el identificador de categoría contiene sus preguntas.
Usa identificadores de pregunta estables. Una pregunta `open` tiene
`id` y `prompt`. Una pregunta `multiple` incluye además una lista
`options` con `id` y `label`. Sustituir el contenido solo requiere editar
el JSON. Para consumir la API, implementa `CatalogRepository` e inyéctalo
al iniciar la app.

Playfair Display y Manrope se sirven como fuentes locales con sus licencias
OFL. La foto de Inicio es un recurso generado para este prototipo.
