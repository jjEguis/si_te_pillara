# Traspaso de Si te pillara

El proyecto es un juego para parejas. F0 a F3 ya están en `main`.
F4 agrega juego remoto y está en `feat/f4-juego-remoto`, con los commits
`8265050` del servidor y `dfb664e` de Flutter. La continuación prevista
es revisar F4 y, cuando el propietario confirme su merge, comenzar F5.
Comprueba la situación en GitHub al retomar el trabajo.

## Antes de editar

1. Ubica el clon `si_te_pillara/`, comprueba `git status --short --branch`
   y ejecuta `git fetch origin main`. Si F4 ya se integró, parte de
   `origin/main`. Si sigue abierto, aplica sus correcciones en la rama de F4.
2. Lee [AGENTS.md](../AGENTS.md), el [plan](05-plan.md), el
   [producto](02-producto.md), el [contrato REST](../contracts/openapi.yaml)
   y el [contrato WebSocket](../contracts/realtime.md).
3. El propietario usa una rama por fase y un PR a `main`. Haz un commit
   por especificación terminada y verificada, con la identidad GitHub
   `jjEguis` ya configurada en los commits previos. Usa
   `git log -1 --format='%an <%ae>' dfb664e` para comprobarla. Deja el PR
   listo para revisión del propietario, que se encarga del merge.
4. Para interfaz, conserva las dos referencias
   [pantallas aprobadas](../references/screens-approved.png) y
   [moodboard aprobado](../references/moodboard-approved.png).
   El propietario pidió usar Ponytail e Impeccable.

## Dónde está cada parte

- `mobile/lib/features/game/` contiene el juego local. Usa el catálogo
  provisional en `mobile/assets/catalog/` y guarda un resumen sin
  respuestas privadas. El modo local funciona sin iniciar sesión.
- `mobile/lib/features/online/` contiene cuentas, pareja, partida remota,
  almacenamiento seguro de sesión e historial remoto. `online_feed.dart`
  recibe avisos y solicita snapshots por REST al reconectar, al recibir
  una nueva versión y cada 15 segundos.
- `backend/internal/games/` aplica turnos, puntuación, omisiones espejo,
  idempotencia y autorización de cada partida en PostgreSQL.
  `backend/internal/realtime/` envía avisos después del commit y comprueba
  la sesión y la membresía. Las migraciones de Goose están en
  `backend/migrations/` y se ejecutan al iniciar la API.
- PostgreSQL es la fuente de verdad. El cliente recibe la respuesta ajena
  únicamente en la revelación. El historial remoto guarda resúmenes y las
  respuestas se eliminan al cerrar la partida. Desvincular cancela las
  partidas abiertas y revoca el acceso al historial compartido.

## Ejecutar y verificar

Desde la raíz del clon:

```sh
docker compose -p si-te-pillara-f3 up -d --build --wait
curl -fsS http://localhost:8086/readyz
npx --yes @redocly/cli@2.86.0 lint --extends spec contracts/openapi.yaml
```

El nombre de proyecto Compose conserva el volumen local existente.
La API usa `8086` y PostgreSQL usa `55433`, ambos en loopback. Usa los
valores de desarrollo predeterminados o ajusta los puertos y la conexión
del test según [.env.example](../.env.example).

```sh
cd backend
TEST_DATABASE_URL='postgres://pillara:pillara_dev@127.0.0.1:55433/pillara?sslmode=disable' go test -race ./...
go vet ./...
cd ../mobile
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

Flutter usa 3.50.1 y Dart 3.14.0. En este equipo, el SDK se instaló en
`/tmp/si-te-pillara-flutter/bin`. El build web se sirve en
[localhost:8085](http://localhost:8085/#/couple) desde `mobile/build/web`
montado en el contenedor de vista previa. Si el contenedor ya no
existe, puedes volver a servirlo desde la raíz del clon:

```sh
docker run --detach --name pillara-web-preview \
  --publish 127.0.0.1:8085:80 \
  --mount "type=bind,src=$PWD/mobile/build/web,dst=/usr/share/nginx/html,readonly" \
  nginx:alpine
```

Para probar el juego remoto, abre **Pareja** en dos perfiles de navegador
separados. Crea dos cuentas, vincúlalas con un código, inicia una partida
en línea y acepta la invitación desde el segundo perfil. La URL de API
se cambia al compilar con `--dart-define=API_BASE_URL=...`. Configura
`WEB_ORIGIN` si cambia el origen de la web. La prueba de PostgreSQL usa
un esquema aislado y requiere `TEST_DATABASE_URL`.

Se verificaron las 11 pruebas de Flutter, el análisis, la compilación web,
las pruebas de Go con `-race` contra PostgreSQL y el contrato OpenAPI.
Dos perfiles de Brave completaron una partida, consultaron el historial
y crearon una revancha. [Capturas de F4](review/f4/README.md)

## Prioridades para F5

- Verifica Android e iOS en dispositivos o emuladores. Este entorno solo
  verificó Flutter web. Incluye almacenamiento seguro, red, reconexión,
  teclado y lector de pantalla.
- Instrumenta latencia y errores. Reproduce las pruebas de carga del
  plan con 50 parejas simultáneas y publica los resultados medidos con
  su configuración de entorno.
- Define con el propietario la política de privacidad, borrado de cuenta
  y retención. Implementa los cambios tras la decisión y verifica
  respaldos, restauración, HTTPS, WSS y orígenes permitidos.
- Confirma con el propietario el catálogo definitivo, la marca y las
  licencias, el destino de hosting y el canal de distribución antes
  de preparar la publicación. Los contenidos siguen siendo provisionales.
