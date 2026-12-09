# Contrato visual — Romantic Liquid Glass

## Referencias y precedencia
- `references/approved-concept.png`: referencia principal aprobada para iluminación, profundidad, materiales, composición y carácter emocional.
- `references/original-moodboard.png`: identidad de marca y continuidad histórica; el concepto nuevo prevalece en materiales y motion.
- SPEC.md: valores técnicos y restricciones. Código actual: fuente de verdad de categorías, navegación y reglas. No copiar los nombres de categorías ni accesos inventados del concepto. Laura es un nombre ilustrativo, nunca un valor fijo.
- La imagen es una composición conceptual, no una captura pixel-perfect. No usarla como fondo ni recortarla para fabricar widgets. Recrear con componentes Flutter reales. No copiar marcos de teléfono, anotaciones ni texto del tablero.

## Materiales
Fondo #121015, superficie #3A2A3B, rosa #E9A9C7, violeta #9575CD, melocotón #F5B18E, texto #F5E8F1. Mantener fuentes existentes (serif editorial y Manrope). Márgenes 24 dp; tarjetas 20–24 dp; píldoras 28 dp; nav 32 dp. Usar gradiente translúcido con reflejo superior fino, borde 12–20% blanco, sombra difusa; elevar a 20–30% en panel focal. Tinte 65–85% y blur 12–18; elevado 18–24. Ajustar opacidad al contraste real. CTA opaco rosa-melocotón, texto oscuro. El brillo del concepto es un máximo, no un mínimo: reducir intensidad en reposo. No aplicar halos a todos los controles.

## Contrato por pantalla
| Pantalla | Debe verse | No debe ocurrir |
|---|---|---|
| Inicio | Imagen cinematográfica existente, wordmark editorial, degradado oscuro, CTA dominante, nav flotante | Duplicar accesos local/online o añadir texto del mockup sin autorización |
| Categorías | Cuadrícula de dos columnas aprobada, con cambio a una columna cuando el ancho o el tamaño del texto lo requieren. Tarjetas con profundidad, iconos coherentes, filtro deslizante y selección rosa localizada | Recortar nombres o descripciones, renombrar categorías |
| Configuración | Selectores consistentes, controles agrupados y superficies discretas | Ocultar opciones o cambiar valores iniciales |
| Preguntas | Pregunta editorial dominante, progreso fino, cuatro opciones cuando corresponda, selección con borde y check | Texto sobre fondo ruidoso, iconos arbitrarios para cada respuesta, salto de layout |
| Revelación | Dos tarjetas comparables, nombre real, luz rosa en acierto, violeta neutro en fallo, +1 únicamente si aplica | Revelar información privada antes de tiempo, rojo agresivo, inventar puntos |
| Resultados | Trofeo/corazón, puntuación real, panel elevado y celebración breve | Confeti continuo, animación repetida por rebuild |
| Online/espera | Pulso discreto, texto de estado real, indicador de conexión | Simular actividad o bloquear reconexión |
| Historial/ajustes | Glass selectivo, lectura clara, consistencia de controles | Cambiar persistencia o métricas |

## Revisión visual
Capturar antes/después a 360×800 y 390×844 (viewport lógico), y escritorio web. Usar mismos datos, fuentes, escala y estado; capturar reposo y selección. Para motion adjuntar grabación breve si el entorno lo permite. Revisar composición, jerarquía, contraste, bordes, profundidad, intensidad de luz y consistencia. No declarar coincidencia pixel-perfect con una imagen conceptual. Registrar desviaciones y motivos. Solicitar aprobación de Inicio y Categorías antes de extender el sistema; no sustituir esta aprobación por tests verdes.
