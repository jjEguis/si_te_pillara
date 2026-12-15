# Monetización: anuncios, Plan Premium y caché

## Decisiones

- **Android primero.** AdMob y Google Play Billing se integran en Android;
  en iOS y web quedan como servicios no-op (web solo informa).
- **El acceso al catálogo premium se controla en el servidor.** La app no
  incluye el catálogo completo de *Preguntas trampa* ni *Sin filtro*; lo
  pide a la API con el entitlement activo y lo cachea en el dispositivo.
- **La muestra gratuita se reinicia por día:** 4 preguntas de *Preguntas
  trampa* y 3 de *Sin filtro*.
- **El Worker cachea el catálogo público y la media versionada.** Las
  rutas privadas, autenticadas o que no son GET nunca usan la caché
  compartida.
- **El anuncio recompensado no da comodines dentro de la partida.** Solo
  desbloquea una ronda extra temporal en las categorías premium cuando la
  muestra diaria ya se agotó.

## Reglas de negocio

### Intersticiales

- Se disparan al pulsar «Jugar otra ronda» o «Siguiente ronda» después de
  completar una ronda de 10 preguntas (20 turnos).
- Como máximo uno cada **2 rondas completadas** y con un cooldown mínimo
  entre anuncios (valor propuesto: 3 minutos).
- Nunca a mitad de una pregunta ni antes de la comparación de respuestas.
- Se omiten por completo si la cuenta tiene el Plan Premium activo.
- Si el anuncio no está cargado, la ronda continúa sin bloquear.

### Plan Premium de por vida

- Producto único no consumible de Google Play: `premium_lifetime`.
- Quita los intersticiales y desbloquea el catálogo completo de
  *Preguntas trampa* y *Sin filtro*.
- Requiere una cuenta iniciada: el entitlement se guarda por `user_id` y se
  puede restaurar en otro dispositivo con la misma cuenta.
- La compra se verifica en el servidor contra la Android Publisher API
  antes de guardar el entitlement. El cliente nunca decide si es premium.
- Si la compra aún no está confirmada (*acknowledged*), el servidor la
  confirma después de validarla.

### Muestra y recompensado

- Categorías base (`history`, `knowledge`, `future`, `connection`):
  gratuitas y completas.
- Premium: la muestra diaria sale del endpoint público y se cuenta en el
  dispositivo (se reinicia a medianoche local). El catálogo completo solo
  sale del endpoint autenticado.
- Tras agotar la muestra, el paywall ofrece:
  1. Comprar el Plan de por vida.
  2. Ver un anuncio recompensado para una ronda extra (máximo una por
     sesión o con enfriamiento por horas; no abre el catálogo completo).
  3. «Volver a categorías gratis».

## API

| Método y ruta | Auth | Caché | Uso |
|---|---|---|---|
| `GET /v1/categories` | No | Worker | Categorías con `premium` y `previewCount` |
| `GET /v1/catalog/{slug}` | No | Worker | Catálogo gratuito completo o muestra premium |
| `GET /v1/me/catalog/{slug}` | Bearer | No | Catálogo completo; premium exige entitlement |
| `GET /v1/entitlements/me` | Bearer | No | Estado del Plan Premium |
| `POST /v1/billing/google/verify` | Bearer | No | Valida el `purchaseToken` de Google Play |
| `GET /media/.../v1/...` | No | Worker | Imágenes versionadas e inmutables |

`GET /v1/catalog/{slug}` responde con `Cache-Control: public, max-age=300,
stale-while-revalidate=86400`. `GET /v1/me/catalog/{slug}` responde
`no-store`. La media responde `public, max-age=2592000, immutable`.

## Caché del Worker

El Worker (`worker/index.mjs`) hace de borde delante de la SPA y de la API:

- Solo intercepta `GET /v1/categories`, `GET /v1/catalog/{slug}` y
  `GET /media/*`.
- Usa `caches.default` con una clave que incluye el origen CORS para no
  servir cabeceras `Access-Control-Allow-Origin` equivocadas.
- Las peticiones con `Authorization` van al origen sin caché.
- Respuestas no exitosas no se guardan.
- El catálogo se sirve fresco 5 minutos y se revalida en segundo plano
  hasta 24 horas (`stale-while-revalidate` implementado en el Worker).
- La media es inmutable: cualquier cambio debe publicarse con una ruta
  `v2`, `v3`, etc.

## Variables de entorno

Backend (Render):

- `GOOGLE_PLAY_PACKAGE_NAME`: `com.jjeguis.si_te_pillara`.
- `GOOGLE_PLAY_PREMIUM_PRODUCT_ID`: `premium_lifetime`.
- `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`: JSON de la cuenta de servicio con
  acceso a la Play Developer API (no se registra en logs).

Worker (Cloudflare):

- `API_ORIGIN`: URL pública de la API en Render. Sin valor, solo se sirve
  la SPA.

## Configuración externa pendiente

1. Crear el producto de compra única `premium_lifetime` en Play Console.
2. Crear la cuenta de servicio en Google Cloud, habilitarla en Play
   Console y descargar su JSON.
3. Configurar AdMob (app ID y unidades de intersticial y recompensado) y
   usar IDs de prueba durante el desarrollo.
4. Consentimiento de anuncios (UMP), política de privacidad y formulario
   de seguridad de datos de Play.
5. Firma de release (hoy el build usa claves de depuración).

## Verificación

```sh
# Backend (con PostgreSQL de compose)
TEST_DATABASE_URL='postgres://pillara:pillara_dev@127.0.0.1:55440/pillara?sslmode=disable' \
  go test ./...

# Worker
node --test worker/

# App
flutter analyze && flutter test
```
