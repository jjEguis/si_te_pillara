# API base de Si te pillara

Ejecuta estos comandos desde la raíz del monorepo.

```sh
docker compose -p si-te-pillara-f3 up -d --build --wait
curl -fsS http://localhost:8086/readyz
curl -fsS http://localhost:8086/v1/categories
```

La API y PostgreSQL se publican en loopback. Los puertos por defecto son
`8086` y `55433`. Usa [.env.example](../.env.example) si necesitas
cambiar la configuración local. La API aplica las migraciones de Goose
al iniciar y carga las seis categorías provisionales. Flutter usa la API
para cuentas, pareja y partidas en línea. El juego en un teléfono usa
el catálogo local.

El [contrato OpenAPI](../contracts/openapi.yaml) define los recursos REST.
El [contrato de avisos](../contracts/realtime.md) describe la conexión WebSocket.
El registro y el inicio de sesión devuelven tokens opacos de acceso y
renovación. Envía el de acceso en `Authorization: Bearer <token>`. La
renovación sustituye ambos tokens y la sesión conserva su vencimiento
original. Con `POST /v1/couples/invitations` se crea un código de seis
caracteres, de un solo uso, que vence en 15 minutos. La API necesita
`INVITE_CODE_KEY` para emitirlos. Docker Compose usa un valor de desarrollo.
En otros entornos, genera una clave independiente con `openssl rand -hex 32`
y consérvala entre despliegues. Si cambia, los códigos cortos previos dejan
de funcionar.
La otra cuenta lo canjea con `POST /v1/couples/join`. Emitir otro código
reemplaza al anterior y desvincular termina el vínculo para ambas cuentas.

En producción se requiere un proxy HTTPS y PostgreSQL en red privada. El
límite de intentos usa la IP de conexión directa y se mantiene en
memoria para una instancia. El proxy debe aplicar los límites por cliente
cuando represente varias IP de origen. La eliminación de cuenta y la
retención de datos quedan sujetas a la política de publicación.

## Verificación

Ejecuta las pruebas con PostgreSQL en Docker y los valores locales predeterminados.

```sh
cd backend
TEST_DATABASE_URL='postgres://pillara:pillara_dev@127.0.0.1:55433/pillara?sslmode=disable' go test -race ./...
go vet ./...
```

Los tests de integración crean y eliminan un esquema aislado. Quedan
omitidos si falta `TEST_DATABASE_URL`. Desde la raíz puedes regenerar
las consultas y validar el contrato.

```sh
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/backend:/src" -w /src sqlc/sqlc:1.30.0 generate
npx --yes @redocly/cli@2.86.0 lint --extends spec contracts/openapi.yaml
```

El benchmark local de Argon2id con 64 MiB, 2 iteraciones y 1 hilo
registró aproximadamente 67 ms por hash en Linux amd64 (Core i5-12450H).
