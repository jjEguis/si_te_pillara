# Plan de implementación de Ruleta, Resultados y Pareja

**Objetivo.** Acercar la ruleta y los resultados a sus referencias, mostrar las fotos de perfil de las personas y reorganizar Pareja alrededor del vínculo y la partida actual.

**Base.** Flutter, Go y PostgreSQL. Reutilizar los tokens Romantic Liquid Glass, las rutas de juego y el cliente autenticado de la API. Al comenzar la implementación, crear una rama desde el último `origin/main` y comprobar el estado del PR #20 de precarga de emojis.

## Referencias y dirección visual

- Las dos imágenes del mensaje son idénticas. La ruleta coincide con la del [tablero de vidrio líquido](../../romantic-liquid-glass/references/Tablero%20de%20dise%C3%B1o%20rom%C3%A1ntico%20glassmorphism-2.png). Usar su vista «Resultados» como referencia de composición y el [showcase](../../romantic-liquid-glass/references/Showcase%20de%20UI%20rom%C3%A1ntica%20en%20vidrio%20l%C3%ADquido-1.png) como apoyo para los retratos. Si llega una captura de Resultados distinta, ajustar esta referencia antes de esa etapa.
- Tomar el brillo del [tablero moderado](../../romantic-liquid-glass/references/Si%20te%20pillara_%20Conexi%C3%B3n%20en%20pareja.png) y seguir el [contrato visual](../../romantic-liquid-glass/revision-visual/VISUAL-CONTRACT.md). Mantener el fondo ciruela, los encabezados Playfair Display y el texto Manrope. Concentrar la luz en un solo elemento protagonista de cada pantalla.
- Usar los datos reales de cada partida. La celebración de racha queda fuera, según el alcance acordado. El historial unificado sigue siendo el destino de «Ver estadísticas».

## 1. Ruleta de categorías

**Punto de partida.** `game_setup_page.dart` dibuja la rueda como un control de 200 dp dentro de Nueva partida. Ya pide al servidor la categoría y anima la rueda hasta ese resultado.

- [ ] Darle una vista propia dentro del flujo En línea. Componer título y texto centrados arriba, rueda como foco central y una acción «Girar ruleta» debajo. Mantener visible la vuelta a la configuración.
- [ ] Recomponer `_CategoryWheel` y `_WheelPainter` con los seis sectores de la referencia, iconos de las categorías reales, flecha melocotón fija arriba y corazón central fijo. Atenuar el halo exterior y los reflejos. Conservar la separación de sectores, la legibilidad de iconos y el contraste de la flecha.
- [ ] Apuntar al centro del sector que devuelve la API, usando el identificador de categoría. Mantener la rotación de categorías y la idempotencia de la creación. El doble toque, una respuesta lenta o un reintento tras desconexión deben producir una sola partida. En movimiento reducido, pasar directamente a la selección confirmada.
- [ ] Probar aterrizaje de las seis categorías, reintento, doble toque y movimiento reducido. Comparar capturas en reposo, giro y aterrizaje.

## 2. Fotos de perfil

**Punto de partida.** `backend/internal/auth/google.go` verifica la identidad de Google y extrae correo y nombre. `/v1/me` devuelve el perfil y `/v1/couples/me` devuelve el identificador de la pareja vinculada. Flutter aún no recibe datos de avatar.

- [ ] Leer el campo opcional `picture` del token de Google ya verificado, en el primer acceso y en próximos inicios de sesión. Una foto ausente o inaccesible debe permitir entrar con normalidad. Las cuentas existentes con Google adquieren la foto al volver a iniciar sesión. Las cuentas creadas con contraseña pueden cargar una imagen. [Google OpenID Connect](https://developers.google.com/identity/openid-connect/openid-connect)
- [ ] Definir la prioridad del avatar como foto subida, foto de Google, iniciales. Añadir «Cambiar foto» y «Quitar foto subida» en el perfil de Pareja. Mostrar una vista previa y mantener la imagen anterior si se cancela o falla la carga.
- [ ] En `backend/internal/users`, añadir una carga multipart autenticada y una eliminación para el propietario. Validar y decodificar JPEG o PNG, limitar tamaño y dimensiones, y guardar una sola versión cuadrada optimizada, sin metadatos, en una tabla de avatares ligada al usuario. La eliminación de cuenta debe eliminar esa fila.
- [ ] Entregar miniaturas por la API Go con autorización de propietario o pareja activa. Mantener el dato de Google de forma interna y resolverlo solo desde la fuente verificada. Extender `/v1/me`, `/v1/couples/me` y el resumen de participantes con datos opcionales de avatar para que las cuentas anteriores sigan funcionando. Mostrar nombre y avatar de la pareja sin devolver su correo.
- [ ] Crear un widget de avatar en Flutter que comparta el mismo tamaño base, recorte, borde y estado de iniciales en Pareja y Resultados. Reutilizar la miniatura en memoria durante la sesión y retirar el acceso al desvincular o cerrar sesión.
- [ ] Probar Google con y sin foto, carga válida e inválida, cancelación, reemplazo, retirada, y acceso desde una pareja activa, una desvinculada y una cuenta ajena.

## 3. Resultados locales y en línea

**Punto de partida.** `game_results_page.dart` y `online_game_page.dart` ya comparten `GameScoreboard`. Recomponer el marcador compartido para mantener ambas modalidades alineadas.

- [ ] Usar la jerarquía del tablero. Título y categoría, trofeo central con brillo suave al ganar, dos tarjetas de vidrio con avatar, nombre y puntuación, y las acciones «Jugar de nuevo» y «Ver estadísticas». Mantener «Ver detalle» en un nivel secundario y respetar la caducidad en línea.
- [ ] Mostrar ambos retratos cuando correspondan a cuentas identificadas. En una partida local con nombres escritos, usar iniciales. Dar el mismo peso a ambas tarjetas en empate y mostrar el estado sin resultado competitivo si todas las rondas se omitieron.
- [ ] Si se usa el bloque de porcentaje de la referencia, rotularlo «Aciertos en la partida» y calcularlo sobre las oportunidades válidas, sin contar las rondas omitidas. Animar el marcador solo al terminar una partida. Al volver desde el historial, mostrar el valor final inmediatamente.
- [ ] Comparar con la referencia usando capturas de victoria, empate y todas las rondas omitidas. Probar detalles, revancha, vuelta al historial y nombres largos.

## 4. Pareja

**Punto de partida.** `online_pair_page.dart` ya distingue sesión, vínculo, invitaciones, partidas activas y resultados recientes. La vista vinculada hoy abre con el nombre de una sola persona.

- [ ] Con vínculo activo, mostrar una tarjeta central con las dos fotos, sus nombres y un corazón lineal entre ambas. Debajo, colocar la partida o invitación que requiere atención, con una sola llamada principal a aceptar o retomar. Si no hay partida activa, dar prioridad a «Nueva partida en línea».
- [ ] Sin pareja, mostrar el propio avatar y las acciones para compartir código o unirse. Sin sesión, presentar un acceso claro a iniciar sesión o crear cuenta. Dar un estado propio al error de red y conservar el código cuando se pueda reintentar.
- [ ] Dejar el acceso a estadísticas, la edición de foto y la gestión del vínculo en un nivel secundario. Reutilizar la confirmación actual de desvinculación. El estado de la partida debe venir del servidor.
- [ ] Probar el recorrido con dos cuentas desde invitación hasta resultado, edición de avatar durante el vínculo y desvinculación. Capturar estados sin sesión, sin vínculo, invitación pendiente y pareja vinculada.

## Revisión y entrega

- [ ] Aplicar `frontend-design` e `impeccable` al contraste con las referencias, `test-driven-development` a la lógica nueva y `verification-before-completion` antes de cada commit. Ejecutar análisis, pruebas y compilación web de Flutter. Para avatares, ejecutar integración Go con PostgreSQL y verificar el contrato OpenAPI.
- [ ] Comparar a 360 × 800 y 390 × 844, en escritorio web y con texto al 200 %. Comprobar teclado, foco, movimiento reducido, contraste y recortes de avatar. Registrar por separado la verificación en dispositivos Android e iOS.
- [ ] Hacer un commit por etapa verificada. La entrega visual se revisa antes de fusionar y desplegar.
