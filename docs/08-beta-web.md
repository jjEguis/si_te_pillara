# Beta web de Si te pillara

## Supabase y API Go

1. En el proyecto Supabase de la beta, comprueba que **Enable Data API**
   esté desactivado. En **Database → Settings → SSL Configuration**,
   activa **Enforce SSL on incoming connections**.
   [Data API](https://supabase.com/docs/guides/api/securing-your-api)
   · [TLS de PostgreSQL](https://supabase.com/docs/guides/platform/ssl-enforcement)
2. En **Connect**, selecciona **Session pooler**, puerto `5432`.
   Conserva el host y usuario que muestra Supabase. La API usa las
   sesiones de PostgreSQL para el bloqueo de migraciones de Goose.
   Sustituye `[YOUR-PASSWORD]` por la contraseña de la base codificada
   para una URL. Si el URI tiene `sslmode`, usa `verify-full`.
   [Conexiones de Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres)
3. Abre el [Blueprint de Render](https://render.com/deploy?repo=https://github.com/jjEguis/si_te_pillara),
   autoriza el repositorio en Render y pega el URI únicamente en
   `DATABASE_URL`. Genera el valor de `INVITE_CODE_KEY` con
   `openssl rand -hex 32`, guárdalo en Render y reutilízalo en los
   despliegues posteriores. El Blueprint crea un servicio Free en Virginia y
   deja los despliegues siguientes en modo manual.
   [Blueprints de Render](https://render.com/docs/blueprints)
4. Cuando Render termine el despliegue, comprueba `/readyz` y
   `/v1/categories` en la URL pública del servicio. Al arrancar, Go
   aplica las migraciones y carga el catálogo provisional.

La imagen de la API incluye la [CA pública de Supabase](https://supabase-downloads.s3-ap-southeast-1.amazonaws.com/prod/ssl/prod-ca-2021.crt).
El Blueprint apunta a esa CA mediante `PGSSLROOTCERT` y usa
`PGSSLMODE=verify-full` para comprobar certificado y nombre del pooler.

## Frontend y prueba con dos celulares

Con la URL de Render, compila Flutter con `API_BASE_URL` y publica el
build en Cloudflare. Cambia `WEB_ORIGIN` en Render al origen HTTPS exacto
del frontend. Mientras se prepara el frontend, el Blueprint usa un
dominio reservado como origen. Aplica un despliegue manual al guardar
el cambio en Render. Si vuelves a sincronizar el Blueprint, conserva
el origen definitivo en su configuración.

Verifica el origen permitido, el establecimiento de WSS, la reconexión
y la atribución de IP del proxy para el límite de intentos. Mantén
`METRICS_ADDR` sin configurar en el servicio público.
El [acceso con Google](07-auth-google.md) se activa cuando el dominio
del frontend esté autorizado en Google.

## Actualización a partidas por bloques

Actualiza Render y Cloudflare en la misma ventana de despliegue. La
API actualizada crea partidas por bloques y la compilación nueva las
puede leer. Después de publicar, recarga las pestañas que estaban abiertas.
Si `INVITE_CODE_KEY` aún no existe en el servicio actual de Render,
genera un valor estable con `openssl rand -hex 32` y guárdalo en Render.
Para activar Google, usa el mismo cliente OAuth web en ambos despliegues.
