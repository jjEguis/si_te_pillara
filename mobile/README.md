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

## Juego en línea

Inicia la [API en Docker](../backend/README.md) y abre la vista de Flutter.
La compilación web local usa `http://localhost:8086` como URL de la API.
Usa `--dart-define=API_BASE_URL=https://api.example.test` para indicar
otro servidor. En ese caso configura también su origen web permitido
mediante `WEB_ORIGIN`.

Para probar en el mismo equipo, abre el sitio en dos perfiles de
navegador. En **Pareja**, crea una cuenta en cada perfil, genera un
código en uno y canjéalo en el otro. Crea una partida en línea y abre
la invitación desde el segundo perfil. **Historial y estadísticas**
muestra los resultados de la pareja vinculada.

La [revisión de F4](../docs/review/f4/README.md) reúne las capturas
del juego en línea y la comprobación con dos clientes.

El [acceso con Google](../docs/07-auth-google.md) requiere configurar
el cliente OAuth y las opciones de compilación de cada plataforma.

## Catálogo provisional

`assets/catalog/categories.json` contiene las categorías y los filtros.
Cada archivo con el identificador de categoría contiene sus preguntas.
Usa identificadores de pregunta estables. Una pregunta `open` tiene
`id` y `prompt`. Una pregunta `multiple` incluye además una lista
`options` con `id` y `label`. Sustituir el contenido solo requiere editar
el JSON. Para una partida en línea, la API elige el contenido de su catálogo
versionado y entrega la pregunta del turno vigente.

Playfair Display y Manrope se sirven como fuentes locales con sus licencias
OFL. La foto de Inicio es un recurso generado para este prototipo.
