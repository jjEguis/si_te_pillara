# Verificación de publicación de Si te pillara

## Carga y transporte

El 30 de noviembre de 2026 se ejecutó una instancia Go 1.27.4 en Linux
amd64 (Intel Core i5-12450H) con PostgreSQL 17 en Docker. El generador,
la API y el proxy TLS compartieron la máquina. Se abrieron 100 clientes
WSS para 50 parejas y todas iniciaron al mismo tiempo. Cada pareja
completó cinco rondas de selección, con dos respuestas, dos lecturas
de snapshot y dos confirmaciones por turno. El cliente verificó TLS con el certificado de confianza del entorno
de prueba.

| Medición | Muestras | p95 | Objetivo local |
| --- | ---: | ---: | ---: |
| REST, solicitud a lectura del JSON | 3000 | 95,921 ms | < 300 ms |
| WSS, inicio del comando a recepción del aviso por el cliente | 4000 | 250,953 ms | < 500 ms |

La ventana medida duró 1,817 s. Se completaron las 50 partidas sin
errores, versiones faltantes, duplicadas ni cierres por saturación.
El resultado corresponde a una ráfaga local. Quedan por medir la carga
sostenida, la latencia móvil y el entorno definitivo.

El 2 de diciembre de 2026 se repitió el escenario local con el flujo
por bloques. Las 50 parejas respondieron y adivinaron 10 preguntas de
selección múltiple cada una. En dos ejecuciones con `-race`, cada una
con 100 conexiones, se midieron 2300 solicitudes REST (213–222 ms p95)
y 4000 avisos WSS (392–404 ms p95). Se recibieron todos los avisos y
las 50 partidas de cada ejecución terminaron empatadas.

Ejecuta desde `backend/` con PostgreSQL local:

```sh
LOAD_PAIRS=50 \
TEST_DATABASE_URL='postgres://pillara:pillara_dev@127.0.0.1:55433/pillara?sslmode=disable' \
go test -count=1 -run '^TestReleaseLoad$' -v ./internal/api
```

La prueba usa un esquema aislado, credenciales sintéticas y clientes en
loopback. El tiempo de WSS incluye el procesamiento del comando y la
entrega del aviso a cada uno de los dos jugadores.

## Revalidación de Romantic Liquid Glass

El 8 de diciembre de 2026 se repitió `TestReleaseLoad` con `-race`
sobre la rama visual después de `298e436`. PostgreSQL 17 se ejecutó
en un contenedor desechable. Las 50 parejas completaron la prueba
y se cumplieron los objetivos locales.

| Medición | Muestras | p95 | Objetivo local |
| --- | ---: | ---: | ---: |
| REST | 2300 | 216,467 ms | < 300 ms |
| WSS | 4000 | 387,712 ms | < 500 ms |

La ventana medida duró 3,284 s. El simulacro de respaldo en el mismo
entorno restauró 60 037 bytes. La huella de origen y destino coincidió
en la migración 5, seis categorías, 180 preguntas, dos usuarios de
prueba, una pareja activa, una partida en versión 3 y una respuesta.
El contrato OpenAPI pasó Redocly 2.86.0 con la configuración `spec`.
Las mediciones corresponden al entorno local.

## Métricas y proxy

`METRICS_ADDR` activa un listener privado separado de la API. Compose
lo publica en loopback en el puerto `9090` por defecto. `GET /metrics`
agrega solicitudes, errores 4xx y 5xx, histogramas acumulativos de
latencia REST y los contadores WSS de conexiones abiertas, avisos enviados
y cierres por cola llena. Las métricas usan patrones de ruta y omiten
identificadores, tokens, respuestas y parámetros.

El proxy de despliegue debe terminar TLS, soportar upgrade WebSocket y
reenviar tráfico por una red privada. Configura `TRUSTED_PROXY_CIDRS`
con los rangos exactos de sus conexiones hacia la API y haz que el proxy
sobrescriba `X-Real-IP` con la dirección del cliente. La API ignora ese
encabezado fuera de esos rangos. Mantén el listener de métricas en una
red interna y conserva `WEB_ORIGIN` como lista explícita de orígenes.

## Restauración

El simulacro restauró un archivo de 56 907 bytes en una base vacía dentro
del proyecto Compose de QA. Se verificó la migración 3, seis categorías,
180 preguntas, dos usuarios sintéticos, una pareja vinculada, una partida
activa con versión 3 y una respuesta confirmada. El script compara los
indicadores del origen y del destino, hace la restauración en una sola
transacción y elimina al salir la base temporal y el archivo
temporal.

```sh
API_PORT=8087 METRICS_PORT=9091 POSTGRES_PORT=55435 \
  docker compose -p si-te-pillara-f5-qa up -d --build --wait
bash ops/verify-backup.sh si-te-pillara-f5-qa
```

Usa una base de QA con datos sintéticos. Para definir el respaldo real
se requieren un destino cifrado, acceso restringido, frecuencia y
retención aprobada por el propietario. El simulacro usa el formato
personalizado de PostgreSQL. [pg_dump](https://www.postgresql.org/docs/17/app-pgdump.html) · [pg_restore](https://www.postgresql.org/docs/17/app-pgrestore.html)

## Validación móvil y publicación

El flujo de CI nativo comprueba almacenamiento seguro y el acceso con
etiquetas accesibles al juego local en Android e iOS. En Brave se abrió
Nueva partida desde Inicio con Tab y Enter. La revisión manual en
hardware debe cubrir TalkBack, VoiceOver, texto ampliado, teclado,
pérdida de red y reconexión.

La publicación queda condicionada a estas decisiones del propietario.

- Política de privacidad, retención de partidas y respaldos, y
  tratamiento de historiales compartidos cuando alguien elimina su
  cuenta. Implementa el flujo cuando se aprueben esas reglas.
- URL externa y flujo dentro de la app para solicitar eliminación,
  según la tienda elegida. [Apple App Review](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion) · [Google Play](https://support.google.com/googleplay/android-developer/answer/13327111)
- Catálogo definitivo, marca final y licencias de contenido.
- Hosting, dominio, cuentas de tienda, firma y canal de distribución.
