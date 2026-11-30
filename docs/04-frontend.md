# Flutter — especificación visual y funcional
## Referencia obligatoria
Referencias maestras aprobadas: `references/screens-approved.png` y `references/moodboard-approved.png`. Las demás imágenes son antecedentes secundarios. Mantener la dirección visual de las dos primeras: fondo casi negro, luz ambiental rosa/malva, tarjetas translúcidas, composiciones editoriales, navegación flotante. No copiar marca, fotos ni textos de Dribbble. El logo final no está seleccionado; usar wordmark provisional `si te pillara.` en serif editorial y no convertir los moodboards en fondos de pantalla. No sustituir diseño por Material 3 genérico.

## Tokens propuestos (centralizar ThemeExtension)
Fondo #121015, superficie #201923, elevada #3A2A3B, primario #E9A9C7, secundario #9575CD, acento #F5B18E, texto #F7EFF6, secundario texto #C6B8CA, borde blanco 12%, error #FF9C9C, éxito #B8E4C7. Degradado rosa a melocotón para CTA con texto oscuro. Fondo con 2 luces radiales suaves; evitar neón saturado. Tipografía provisional Playfair Display semibold para marca, Manrope para interfaz; empaquetar fuentes con licencias o usar fallback explícito hasta obtenerlas. Tamaños 32/24/18/16/14/12 sp, cuerpo mínimo 14 salvo metadata. Espaciado 4/8/12/16/20/24/32; márgenes 20–24; radios 16 controles, 24 tarjetas, 28 navegación. CTA alto 52–56, objetivos táctiles mínimo 48. Animaciones 180–300 ms; respetar reducción de movimiento. Contraste WCAG AA como objetivo y comprobar con fondos reales. Blur solo en regiones pequeñas; ClipRRect + BackdropFilter acotado, no por cada elemento de lista.

## Pantallas y composición (referencia 390×844 lógica, no tamaño fijo)
| Pantalla | Diseño y comportamiento |
|---|---|
| Inicio | Wordmark editorial arriba, fotografía cinematográfica de pareja integrada al fondo con luz rosa/melocotón, título ¿Cuánto nos conocemos?, subtítulo, CTA Jugar ahora, acceso secundario Vincular pareja y barra flotante inferior. Sin cuadrícula ni estadísticas en Inicio. |
| Explorar | Título Categorías, filtros si funcionales, tarjetas horizontales de una columna con arte abstracto, icono lineal, nombre, descripción y chevron, scroll |
| Configuración | Local/remoto, competitivo/casual, tipo de pregunta (abierta, selección o mixto), categoría, 5/10/15 preguntas (15 provisional), nombres si local, resumen y CTA |
| Juego | Barra de progreso, turno y marcador discreto, pregunta grande, opciones verticales o campo de respuesta abierta, CTA inferior, sin tab bar |
| Entrega local | Pantalla neutra sin respuesta, nombre siguiente jugador, Estoy listo |
| Espera remota | Indicador de conexión, respuesta propia confirmada sin revelar ajena, reintentar conexión |
| Revelación | Acierto/fallo con icono y texto, opciones reales, puntos, continuar |
| Resultados | Marcador grande, empate/ganador, aciertos, omisiones, revancha y salir |
| Ranking | Historial y estadísticas entre los dos, no global |
| Pareja | Avatares, nombres, vincular/desvincular, ajustes |
| Auth | Formulario accesible, estados error/carga, navegación segura |
Barra inferior Inicio, Estadísticas, Categorías, Pareja; iconos lineales consistentes, etiquetas visibles. SafeArea, teclado, scroll y escalado de texto. No dibujar barra de estado ficticia en la app real.

## Componentes
AmbientBackground, GlassCard, GradientButton, BrandWordmark, CoupleAvatars, CategoryCard, FloatingTabBar, QuestionOption, GameProgress, ScoreHeader, ConnectionBanner, EmptyState, ErrorState. Crear catálogo interno de componentes. Usar CustomPainter para formas abstractas provisionales, no emojis como iconos principales. Imágenes futuras deben ser propias/licenciadas.

## Arquitectura y estado
Flutter estable, Dart, Riverpod, GoRouter, Dio, web_socket_channel, flutter_secure_storage. SharedPreferences para preferencias/historial local mínimo; Freezed opcional si aporta. Rive pospuesto. `app/theme`, `app/router`, `core/network`, `shared/widgets`, `features/...`. Repositorios mock y remoto con mismo contrato de dominio; no mezclar JSON con widgets. Controlador de partida local separado del remoto; estado inmutable, reloj/IDs inyectables para pruebas. No persistir respuestas secretas en logs ni almacenamiento local innecesario. Auth token en almacenamiento seguro, no SharedPreferences.

Rutas: /home, /explore, /ranking, /couple (shell), /game/setup, /game/local, /game/remote/:id, /game/results, /auth/login, /auth/register. Invitaciones requieren sesión; juego local no. Proteger salida durante partida y restaurar snapshot remoto al volver a foreground.

## Validación visual obligatoria
Primero construir inicio y explorar, con mocks, y capturar screenshots Android a 360×800 y 390×844. Comparar con referencias: jerarquía editorial, contraste, luz ambiental, densidad, alineación, navegación flotante. No avanzar a resto sin aprobación del propietario. Luego juego y resultados. Probar texto ampliado, teclado, pantalla pequeña, modo sin conexión y lectores de pantalla. Android desde Linux; iOS requiere macOS/Xcode o CI macOS para compilación, firma y pruebas. No declarar compatibilidad iOS verificada sin build/test real.

## Pantallas maestras aprobadas
Splash con wordmark y formas orgánicas; onboarding cinematográfico con opción Saltar; Inicio minimalista; Categorías; Nueva partida; Pregunta selección; Pregunta abierta; Revelación; Resultados; Estadísticas. Añadir selección local/online con el mismo sistema visual. Corona únicamente al ganador real; empate sin corona. No implementar rachas como requisito MVP. No usar la imagen completa como interfaz. Las fotos y arte de producción deben obtenerse o crearse por separado.
