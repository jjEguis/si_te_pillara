# Si te pillara · Flutter

Usa Flutter 3.50.1 y Dart 3.14.0. Desde `mobile/`:

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run
```

Para abrir la app en un navegador, ejecuta `flutter run -d chrome`.
Las rutas del prototipo son `/home` y `/explore`. El botón principal de
Inicio abre Categorías. Cada tarjeta muestra ejemplos de preguntas del
catálogo y los accesos a Estadísticas y Pareja indican su disponibilidad.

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
