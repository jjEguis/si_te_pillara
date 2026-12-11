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

El engranaje de Inicio abre Ajustes: preferencias de tema e idioma,
información de privacidad y acceso a cuenta y pareja. Las opciones que
todavía no existen (notificaciones, sonidos, vibración, tema claro u
otros idiomas) se muestran como «Próximamente».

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

## Catálogo de preguntas

Las preguntas oficiales están en [docs/questions](../docs/questions). El juego
local lee `assets/catalog/<categoría>.json` y la API sirve el catálogo de las
partidas en línea desde PostgreSQL. Conexión profunda conserva sus 15 preguntas
del catálogo anterior, ahora con cuatro opciones. Cada opción empieza con
un emoji acorde con el tono de la respuesta.

Al incorporar preguntas, conserva los identificadores y el orden de las opciones
existentes. Añade las nuevas preguntas al JSON y a una migración de la API. Al editar
una pregunta publicada, crea una nueva versión en la API para conservar los
enunciados y opciones asociados a las partidas anteriores.
`predictionPrompt` guarda el enunciado para adivinar cuando la fuente lo incluye.
En los enunciados y las opciones, `{partnerName}` identifica a la pareja de
quien lee (al responder, la otra persona; al adivinar, la persona sobre la que
se adivina), `{respondentName}` a quien responde y `{otherPlayerName}` a la otra
persona respecto de quien responde. Aplica las migraciones del
backend al publicar una versión con un catálogo actualizado.

Playfair Display y Manrope se sirven como fuentes locales con sus licencias
OFL. La foto de Inicio es un recurso generado para este prototipo.

Las opciones usan una fuente de emoji incluida en la app, derivada de
[Noto Emoji COLRv1](https://github.com/googlefonts/noto-emoji/tree/e20cbc2bbec1926686be9f9bee7d1d2cfa1fea0e/2D/fonts)
bajo licencia SIL OFL. El primer turno de selección múltiple espera a
que Flutter registre la fuente. Se reutiliza en las rondas siguientes.

Si añades un emoji al catálogo, descarga `Noto-COLRv1.ttf` de la revisión
enlazada y vuelve a generar el subconjunto con Python y FontTools 4.69.1.

```sh
python3 mobile/tool/subset_question_emojis.py /ruta/a/Noto-COLRv1.ttf
```

Los iconos de categoría son PNG RGBA 512×512 del pack Romantic Chrome,
en `assets/categories/`. Se muestran con `BoxFit.contain`, sin glow
añadido, y el título de la categoría siempre los acompaña como
identificación accesible. La dirección artística está en
`docs/si_te_pillara_romantic_chrome_assets/docs/DIRECCION_ARTISTICA.md`.
