# Integración Romantic Chrome UI

Pack visual `si_te_pillara_romantic_chrome_ui_assets` (20 PNG + `manifest.json`)
sobre el flujo de preparación de partida. Los seis iconos de categorías ya
existentes no se copiaron ni se reemplazaron.

## Recursos

- Origen: `si_te_pillara/docs/si_te_pillara_romantic_chrome_assets/romantic_chrome_ui_assets/`.
- Destino Flutter: `mobile/assets/images/romantic_chrome/` (registrado en `pubspec.yaml`).
- Los PNG originales quedan como fuente en `docs/`. En la app se publican WebP
  con alfa (calidad 90): ≈500 KB en total. Diecisiete ilustraciones se
  reemplazaron por las versiones de alta resolución de
  `romantic_chrome_icons_png/`, redimensionadas a 512 px como máximo; el resto
  conserva el alfa recortado del pack original.
  El fondo oscuro venía horneado en la lámina original; se removió por relleno
  desde los bordes para no perforar zonas internas de la ilustración.
- Los PNG conservan el fondo oscuro de la lámina original: se usan como
  ilustraciones decorativas sobre superficies ciruela, nunca dentro de botones,
  campos o controles pequeños.
- Se respeta la proporción original con `BoxFit.contain`; no se fuerzan cuadrados
  ni se estiran.

## Widget compartido

`mobile/lib/shared/widgets/romantic_chrome_art.dart`

- `RomanticChromeArt`: enum con la ruta de cada recurso.
- `RomanticChromeArtView`: imagen decorativa por defecto (fuera del árbol
  semántico) y con `semanticLabel` opcional cuando aporta significado.
- Sin sombras, glow ni animaciones propias. El movimiento reducido del sistema
  se respeta en los estados que animan (`confetti` no se muestra con movimiento
  reducido).

## Mapeo por pantalla

| Pantalla | Recursos |
|---|---|
| Modalidad Online/Local | `online_hearts`, `online_phone` |
| Vinculación de pareja | `online_hearts`, `success_hearts`, `success_check`, `invitation_envelope`, `invitation_qr`, `partner_lock` |
| Jugadores locales | `local_two_players` |
| Ruleta de categorías | `category_roulette`, `sparkles` |
| Resultados local/remoto | `trophy`, `success_hearts`, `confetti` |
| Estadísticas | `statistics` |

Se eliminaron del bundle los recursos sin uso (`local_single_player`, `gift`,
`calendar`, `settings`, `help`, `decorative_hearts` y `chrome_ribbon`) porque
pertenecen a pantallas fuera de este encargo. Siguen disponibles como fuente en
`docs/si_te_pillara_romantic_chrome_assets/` para cuando se integren Ajustes,
ayuda o historial.

## Iconos funcionales

Se usa Phosphor regular en toda la app (`mobile/lib/shared/widgets/pillara_icons.dart`).
`phosphor_flutter` 2.1.0 no compila con el SDK actual porque `IconData` pasó a
ser `final`; por eso se vendorizó la fuente `Phosphor.ttf` en `assets/fonts/` y
se declaran los `IconData` usados. Ventaja: una sola familia visual, sin
dependencia incompatible.

## Verificación

```bash
cd mobile
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub
```

Resultado: análisis sin issues, 60 pruebas correctas (incluye el widget de arte,
el asistente de 4 pasos y las pruebas de la ruleta) y build web correcto.
No hubo navegador disponible en el entorno para capturas visuales; la revisión
de layout se cubrió con pruebas a 390×844 y 360×800 con texto al 200 %.
