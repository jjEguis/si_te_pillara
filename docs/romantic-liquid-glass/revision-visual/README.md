# Romantic Liquid Glass · Revisión de fidelidad visual

Este paquete encarga la siguiente iteración del frontend. Usa la composición de las nuevas referencias con el brillo moderado de la versión final. La pantalla de racha queda fuera del alcance. El resultado de la iteración anterior sirve como línea base verificable.

## Orden de lectura

1. [Especificación de interfaz y producto](SPEC.md).
2. [Contrato visual y mapa de referencias](VISUAL-CONTRACT.md). Abre las cuatro imágenes antes de diseñar.
3. [Plan de implementación por commits](IMPLEMENTATION-PLAN.md).
4. [Criterios de aceptación y capturas](QA-CHECKLIST.md).
5. [Relevo de la iteración anterior](../HANDOFF.md), [revisión de Inicio y Categorías](../review/README.md) y [revisión de juego](../review/juego/README.md).

## Encargo para el agente

> Implementa la revisión de fidelidad de Romantic Liquid Glass en el Flutter de Si te pillara. Parte de la rama visual con este paquete y los cambios anteriores. En la preparación consulta el último `origin/main` y verifica la relación entre ramas. Usa la última imagen de cuatro pantallas para dirigir la composición y el brillo. Abre los tableros de cobertura para el resto de pantallas. Respeta `AGENTS.md`, el contrato visual, la privacidad y los estados reales. Puedes recomponer la UI cuando haga falta para alcanzar la referencia. Ejecuta las etapas en orden, registra sus pruebas, guarda capturas y haz un commit local por etapa terminada. Usa la revisión visual que se describe en el plan. Pide autorización antes de publicar, fusionar o desplegar.

## Skills para consultar

Lee los `SKILL.md` reales y registra su ruta de instalación en el informe. En este entorno se detectaron las siguientes familias.

| Skill | Aplicación en esta revisión |
| --- | --- |
| `frontend-design` | Extraer composición, escala editorial, profundidad y jerarquía de las referencias. Aplicar sus recomendaciones a Flutter. |
| `ui-ux-pro-max` | Contraste del fondo compuesto, estados de controles, foco, alcance táctil y adaptación al 200 % de texto. |
| `impeccable` | Contrastar el render del producto con la referencia, revisar antes y después y corregir desvíos de composición. |
| `ponytail` | Reutilizar tokens y widgets. Elegir el cambio más pequeño que alcance la composición, aunque implique rehacer una pantalla localmente. |
| `writing-plans` y `executing-plans` | Usar el plan por commits y registrar las decisiones de ejecución. Usar `using-git-worktrees` si hace falta aislar otra rama. |
| `test-driven-development`, `verification-before-completion` y `systematic-debugging` | Reproducir las regresiones, comprobar resultados reales y diagnosticar fallos de render, interacción o pruebas. |
| `modern-web-guidance` | Aplicar si el trabajo toca HTML, CSS o JavaScript de la envoltura web. Para widgets Dart, usar las APIs de Flutter y verificar el render en web. |
| `imagegen` | Aplicar únicamente si se aprueba reemplazar o crear un recurso raster. La foto actual es el punto de partida de Inicio. |

Las skills de usuario se encuentran normalmente bajo `~/.agents/skills/`. En esta máquina, Impeccable y una instalación de Ponytail están bajo `~/.codex/skills/`. Las skills pueden aparecer con nombres de plugin. Si una falta, registra la ausencia y usa el flujo compatible disponible. Instalar herramientas adicionales requiere autorización.
