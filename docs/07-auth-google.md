# Registro e inicio de sesión con Google

En **Pareja**, entra por **Crear cuenta** o **Iniciar sesión**.
**Continuar con Google** aparece arriba del formulario por correo al
configurar el cliente de la plataforma. En la primera visita crea
la cuenta y en las siguientes recupera el mismo perfil. Go verifica
la firma, el emisor, la audiencia, la expiración y el correo verificado.
La cuenta se identifica por el `sub` de Google y recibe los tokens
habituales de Si te pillara. Un correo que ya pertenece a otra cuenta
requiere iniciar sesión con su método original.

## Web y API

1. En [Google Auth Platform](https://console.cloud.google.com/auth/clients)
   configura la pantalla de consentimiento, agrega los usuarios de
   prueba cuando corresponda y crea un cliente **Aplicación web**.
2. Agrega el origen del frontend en **Orígenes autorizados de JavaScript**.
   Para desarrollo, registra `http://localhost` y
   `http://localhost:8085`. Para la beta registra
   `https://si-te-pillara-beta.si-te-pillara.workers.dev`.
   El botón recibe el resultado mediante el SDK en el
   navegador. [Configuración web de Google](https://developers.google.com/identity/gsi/web/guides/get-google-api-clientid)
3. Configura `GOOGLE_CLIENT_ID` en Go con ese ID y `WEB_ORIGIN`
   con el mismo origen del frontend. Compose lee estas variables
   desde `.env`. Al arrancar, la API aplica la migración 4.
4. Compila desde `mobile/`, con el mismo ID web y la URL de la API.

   ```sh
   flutter build web --no-web-resources-cdn \
     --dart-define=GOOGLE_CLIENT_ID="$GOOGLE_CLIENT_ID" \
     --dart-define=API_BASE_URL="$API_BASE_URL"
   ```

El ID OAuth es un valor público. Este flujo usa el token de identidad
del SDK y las claves públicas de Google para validarlo.

## Aplicaciones instaladas

- **Android.** Crea un cliente Android en el mismo proyecto de Google
  con el paquete `com.jjeguis.si_te_pillara` y la huella SHA-1 de la
  firma con la que se instala la app. Pasa el ID del cliente web como
  `GOOGLE_CLIENT_ID` al compilar. [Integración Android](https://pub.dev/packages/google_sign_in_android)
- **iOS.** Crea un cliente iOS en el mismo proyecto con el bundle
  `com.jjeguis.siTePillara`. Pasa el ID iOS como
  `GOOGLE_IOS_CLIENT_ID` y el ID web como `GOOGLE_CLIENT_ID` al
  compilar. En `mobile/ios/Flutter/GoogleSignIn.xcconfig` configura
  `GOOGLE_IOS_URL_SCHEME` con el esquema invertido que muestra Google
  para el cliente iOS. [Integración iOS](https://developers.google.com/identity/sign-in/ios/start-integrating)

Para la prueba manual usa una cuenta de Google autorizada en
**Pareja → Crear cuenta**, cierra la sesión y vuelve a entrar por
**Iniciar sesión**. Comprueba que se conserva el mismo perfil.

## Revisión visual

Capturas tomadas en Brave a 390 × 844 con un identificador de
demostración para renderizar el botón de Google. La autenticación real
requiere el cliente OAuth configurado arriba.

- [Crear cuenta](review/google/crear-cuenta-390x844.png)
- [Iniciar sesión](review/google/iniciar-sesion-390x844.png)
