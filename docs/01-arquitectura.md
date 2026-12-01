# Arquitectura general
Estado: propuesta inicial v0.1. Go y Flutter elegidos por el propietario; decisiones restantes propuestas para validación.

## Contexto y alcance
Dos usuarios vinculados pueden jugar en un teléfono o en dos dispositivos. El modo competitivo remoto requiere identidad, autorización, respuestas privadas, sincronización y persistencia. El modo local funciona sin cuenta y no altera estadísticas remotas.

## Drivers
- Seguridad: ninguna respuesta ajena antes de la revelación; autorización por partida y pareja.
- Consistencia: cada respuesta y puntuación se registra una sola vez incluso con reintentos.
- Disponibilidad: reconexión recupera el estado confirmado; reiniciar el proceso no pierde partidas persistidas.
- Modificabilidad: límites por funcionalidad, contratos explícitos y pruebas.
- Experiencia: interfaz fluida, Android/iOS, accesibilidad, estados de carga y error.
- Objetivos iniciales: p95 REST <300 ms y propagación de eventos <500 ms bajo 50 parejas concurrentes en entorno de prueba documentado; excluir latencia de internet móvil. La [prueba local de F5](06-release.md#carga-y-transporte) documenta los resultados y el entorno.

## ADR-001: monolito modular
Alternativas: monolito por capas globales (simple, límites de negocio débiles), microservicios (despliegues independientes pero coordinación distribuida), serverless (operación gestionada, conexiones persistentes más complejas). Se elige monolito modular por tamaño del equipo, transacciones locales y operación sencilla. Revisar si hay necesidad demostrada de escalado independiente, equipos separados o aislamiento de fallos. No introducir broker, Kubernetes, Redis ni gateway separado sin evidencia.

## Vista de contexto y contenedores
```mermaid
flowchart TD
 A[Flutter A] -->|HTTPS REST / WSS| G[Go modular]
 B[Flutter B] -->|HTTPS REST / WSS| G
 G -->|SQL transaccional| P[(PostgreSQL)]
```
Un proceso Go detrás de proxy TLS; PostgreSQL en red privada. Una instancia inicialmente. El estado durable vive en PostgreSQL; memoria solo para conexiones y notificaciones. Si se escala horizontalmente, introducir distribución de eventos y probar consistencia/reconexión; no asumir afinidad de sesión como solución completa.

## Módulos y dependencias
| Módulo | Responsabilidad y datos propios | Dependencias permitidas |
|---|---|---|
| auth | credenciales, sesiones | users mediante puerto |
| users | perfil | ninguna de negocio |
| couples | membresía, invitaciones | users |
| catalog | categorías, preguntas versionadas | ninguna |
| games | partidas, rondas, respuestas, puntuación | couples, catalog por contratos |
| statistics | consultas de partidas terminadas | games por contrato de lectura |
| realtime | conexiones, difusión de eventos | games por interfaz de consulta/eventos |
Cada módulo expone servicios de aplicación, no repositorios ajenos. `cmd/api` compone dependencias. Dominio no importa HTTP, SQL ni WebSocket. Transacciones del juego pertenecen a games. No dependencias circulares. Un esquema SQL compartido con propiedad lógica por módulo; claves foráneas permitidas. No escribir tablas ajenas.

## Tácticas y operación
Transacciones y restricciones únicas, bloqueo de fila de partida, versión monotónica, idempotencia, snapshots autorizados, timeout de conexiones, límites de payload, rate limiting, logs estructurados sin respuestas/tokens, métricas de latencia y conexiones, health/readiness, backups y prueba de restauración. Eventos son avisos después del commit, no fuente de verdad. Si se pierde un aviso, recuperar snapshot al reconectar o al detectar versión faltante; refresco periódico durante espera.

## Estructura del repositorio
```text
si-te-pillara/
  AGENTS.md
  README.md
  docs/
  references/
  contracts/openapi.yaml
  contracts/realtime.md
  backend/
    cmd/api/main.go
    internal/
      auth/ users/ couples/ catalog/ games/ statistics/ realtime/
      platform/config/ database/ httpserver/ observability/
    migrations/
    sqlc.yaml
    go.mod
    Dockerfile
  mobile/
    lib/
      main.dart
      app/ (bootstrap, router, theme)
      core/ (network, storage, errors)
      shared/ (widgets reutilizables)
      features/
        auth/ home/ couple/ catalog/ game/ statistics/ settings/
    assets/fonts/ images/ icons/
    test/
    integration_test/
  compose.yaml
  .env.example
  .github/workflows/ci.yml
```
Dentro de cada módulo Go: `domain.go`, `service.go`, `repository.go` (puerto), `postgres/`, `http/` según necesidad; dividir archivos al crecer. Flutter: `presentation/`, `application/`, `domain/`, `data/` cuando aplique; pantallas simples no necesitan cuatro capas vacías. No generar carpetas sin propósito.
