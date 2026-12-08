# Relevo · Si te pillara

El encargo posterior quedó documentado en la [revisión de fidelidad visual](revision-visual/README.md). Este archivo conserva el estado de la entrega previa.

## Punto de partida

- Worktree de trabajo `/run/media/juane/Datos/si te pillara/si-te-pillara-romantic-liquid-glass`.
- Rama `feat/romantic-liquid-glass`, basada en `92709d3`, merge del PR #10 en `origin/main` al comenzar.
- El checkout hermano `si_te_pillara` está en `beta-render` y contiene documentos locales sin seguimiento. Usa el worktree indicado y conserva ese trabajo.
- El propietario pidió un commit local por especificación completada y verificada. La integración mediante PR, push, merge y despliegue requiere una instrucción del propietario.

## Entregado

| Fase | Commit | Resultado |
| --- | --- | --- |
| F0–F1 | `7eeac1d`, `dc87218`, `f890bc5` | Auditoría, sistema visual, Categorías e Inicio |
| F2 | `bfcbe68` | Configuración, preguntas, selección, progreso y entrega privada |
| F3 | `5269794` | Revelación, espera remota, ruleta, marcador, Pareja, acceso e historial |
| F4 | `298e436` | QA, capturas, respuestas abiertas al 200 % y protección del historial de autocompletado en Flutter Web |
| F5, comprobaciones locales | Commit de este relevo | Carga de 50 parejas, simulacro de restauración y validación de OpenAPI |

- **Decisiones de diseño.** El propietario aprobó la cuadrícula adaptable de Categorías. Pidió conservar Inicio como quedó en `f890bc5` aunque el resultado aún no lo convence. Para las demás pantallas dio prioridad al [concepto aprobado](references/approved-concept.png) y autorizó rehacer la composición para acercarse a él. Mantén los flujos, nombres, reglas y autorizaciones de la aplicación. No reabras Inicio sin una nueva instrucción.
- **Evidencia.** Consulta [comparativas de Inicio y Categorías](review/README.md) y [capturas y verificación de juego](review/juego/README.md). Pasaron 29 pruebas de Flutter, el formato, el análisis y la compilación web. Pasaron Go con `-race` contra PostgreSQL 17 y `go vet`. Se completó una partida local en Brave y se verificaron dos sesiones remotas con API real, incluida la reconexión.
- **Privacidad relevante.** Mantén `autofillHints: null` en las respuestas de juego de Flutter. El árbol de accesibilidad del navegador exponía entradas de autocompletado después del cambio de jugador. La prueba de Brave verificó que la entrega quede libre de la respuesta anterior.
- **Herramientas.** Flutter 3.50.1 y Dart 3.14.0. Si existe, el binario local está en `/tmp/pillara-romantic-sdk/flutter/bin/flutter`. La vista previa local sirvió `mobile/build/web` en [el puerto 8765](http://127.0.0.1:8765/#/game/setup). La API de QA y sus datos sintéticos son temporales. Las instrucciones de ejecución están en [el informe de juego](review/juego/README.md).

## Dónde continuar

El [plan de Romantic Liquid Glass](IMPLEMENTATION-PLAN.md) termina en F4. El siguiente bloque documentado es F5 del [plan general](../05-plan.md), con la [verificación de publicación](../06-release.md) como guía. La carga local, la restauración y la validación OpenAPI de esta rama ya se repitieron. Sigue con el resumen del PR para revisión cuando el propietario indique cómo quiere integrarla o con el próximo spec aprobado.

1. Comprueba la rama y el estado con `git status --short --branch` y `git log -6 --oneline`. Lee [AGENTS.md](../../AGENTS.md), el plan y el contrato visual antes de editar.
2. Valida la rama con Flutter y Go según el informe de juego. Conserva separados los datos de prueba y los servicios de publicación. Guarda resultados reales y haz un commit por spec terminado.
3. Quedan por resolver revisión nativa en Android/iOS físicos, OAuth real, perfilado, carga en hosting definitivo y CI de GitHub. Las decisiones de privacidad, eliminación de cuenta, retención, catálogo final, marca y distribución dependen del propietario. Consúltalas al llegar a esa etapa.
4. Si «siguiente spec» se refiere a una funcionalidad nueva, localiza el documento aprobado por el propietario. Los borradores de preguntas del checkout hermano requieren una confirmación de alcance antes de importarlos al catálogo de Flutter y Go.
