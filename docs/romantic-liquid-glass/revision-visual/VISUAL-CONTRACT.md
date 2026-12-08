# Contrato visual · Romantic Liquid Glass de brillo moderado

## Precedencia de las referencias

| Prioridad | Archivo | Uso |
| --- | --- | --- |
| 1 | [Si te pillara_ Conexión en pareja.png](../references/Si%20te%20pillara_%20Conexi%C3%B3n%20en%20pareja.png) | Último tablero de cuatro pantallas. Fuente principal de composición, jerarquía, contraste aparente, reflejos y brillo en Inicio, Categorías, Estadísticas y Nueva partida. Su nivel de luz se aplica al resto. |
| 2 | [Romance en cuatro pantallas.png](../references/Romance%20en%20cuatro%20pantallas.png) | Versión de mayor intensidad de las mismas vistas. Aclara curvas, agrupaciones y la forma de los reflejos cuando son difíciles de distinguir en el tablero final. |
| 3 | [Tablero de diseño romántico glassmorphism-2.png](../references/Tablero%20de%20dise%C3%B1o%20rom%C3%A1ntico%20glassmorphism-2.png) | Composición de pregunta, opciones, revelación, conexión, espera, ruleta, resultados, carga, error y vacío. Sus brillos se moderan con el tablero final. |
| 4 | [Showcase de UI romántica en vidrio líquido-1.png](../references/Showcase%20de%20UI%20rom%C3%A1ntica%20en%20vidrio%20l%C3%ADquido-1.png) | Complemento para predicción, espera, estados y lenguaje de iconos. Las pantallas de celebración de racha se excluyen de la revisión. |

El [concepto anterior](../references/approved-concept.png), el [moodboard](../references/original-moodboard.png) y las [pantallas maestras del repo](../../../references/screens-approved.png) aportan continuidad histórica. La referencia nueva gana al decidir composición o intensidad. Los flujos y datos reales prevalecen sobre los contenidos ilustrativos de todas las imágenes. Retira mentalmente marcos de teléfono, barras de estado dibujadas y anotaciones al comparar. Construye los elementos con widgets reales.

## Paleta y materiales

| Uso | Dirección |
| --- | --- |
| Fondo | `#121015` y sombra de ciruela. Curvas amplias visibles en periferia, detrás del retrato o cerca del borde inferior. Dejar zonas de lectura oscuras y tranquilas. |
| Superficies | `#3A2A3B` y variaciones rosa, malva y violeta. Vidrio de tinte oscuro con reflejo superior suave y un reborde fino. Mantener el centro de tarjetas y controles más oscuro que sus reflejos. |
| Acentos | Rosa `#E9A9C7`, violeta `#9575CD`, melocotón `#F5B18E`. Reservar rosa y melocotón más luminosos para la acción dominante o un acierto confirmado. En reposo, usar versiones más oscuras de los acentos dentro de las superficies. |
| Texto | Claro de la familia `#F5E8F1`, con secundario legible sobre glass. Playfair Display en marca y encabezados editoriales. Manrope para navegación, formularios, opciones e información. |
| Controles | Radios de 20–24 dp en tarjetas, 28 dp en píldoras y 32 dp en la barra flotante. Margen de partida de 24 dp. Objetivos táctiles de 48 dp o más. El foco de teclado debe ser distinguible del estado seleccionado. |
| Profundidad | Tinte normal de 65–85 % como punto de partida y borde normal de 12–20 %. Reflejo o sombra localizado en un elemento dominante. Blur de 12–18 cuando se vea contenido detrás de una superficie acotada. Hasta 24 en un panel elevado si está justificado. Las listas largas usan tinte y gradiente sin blur por tarjeta. |

En reposo, comprobar que el conjunto se parezca al tablero **Conexión en pareja**. Los halos brillantes de los tableros de cobertura son un máximo ilustrativo. Un borde definido en selección, foco o error conserva contraste aunque el resto del brillo baje. Mantén la fotografía y los degradados fuera de las zonas donde distraigan de información o acciones. Las pruebas miden contraste sobre el resultado compuesto. Objetivo AA de 4,5:1 para texto normal y 3:1 para texto grande y límites o indicadores necesarios para percibir controles.

El CTA puede usar texto oscuro sobre rosa claro o texto claro sobre un centro rosa oscuro, como el botón de Inicio del tablero final. La elección depende del fondo más desfavorable de cada gradiente. Un control deshabilitado usa una superficie discreta y conserva su semántica y una etiqueta legible.

## Composición que debe reconocerse en las capturas

- **Inicio.** Corazón lineal junto al wordmark en la parte superior. Pregunta y frase centradas sobre una zona tranquila. Retrato cálido ocupa el tercio central y se integra con las curvas. CTA grande al pie del retrato, acción secundaria claramente menor y barra flotante separada. En escritorio centra la escena y conserva las proporciones del retrato y del CTA.
- **Categorías.** Título editorial y una frase de orientación breve, tres filtros en una sola pista y cuadrícula de dos columnas con simetría de alturas por fila. El icono, chevron y bloque de texto alinean sus posiciones por pareja. Los textos tienen espacio para envolver. Acentos por categoría legibles con vidrio de la intensidad de la última imagen.
- **Estadísticas.** Encabezado y selector encabezando tres niveles claros en Resumen. Primero, panel de última partida y sus jugadores. Después, la métrica con aro y porcentaje real. Al final, partidas recientes compactas con fecha/categoría y marcador si se dispone de ellos. Las filas mantienen la acción y el detalle actuales.
- **Nueva partida.** Encabezado con Volver y composición vertical. Pista de local/online, campos glass de tipo y categoría, nota de rondas y panel de nombres antes del CTA. Curvas altas o bajas en la periferia. Los controles condicionales aparecen donde reemplazan o amplían las opciones ya existentes.
- **Juego.** Cabecera liviana, progreso fino y pregunta serif que domina la lectura. Opciones alineadas y acción principal al alcance. La predicción puede tener identidad del jugador como parte superior del contenido si existe en el estado. Los marcadores A–D son la alternativa coherente cuando el catálogo carece de iconos propios.
- **Revelación y resultados.** Tarjetas comparables bajo la pregunta. Brillo puntual sobre la respuesta validada, emblema y puntuación suficientes para entender el resultado. Resultados con un solo foco y marcador equilibrado. El feedback se mantiene legible ante nombres largos y empate.
- **Conexión, espera, ruleta, carga, error y vacío.** Emblema central, mensaje breve y la acción pertinente. La ruleta es el único foco mientras aparece. El resto utiliza un mensaje y un apoyo visual discreto. La espera conserva su texto y los valores de progreso aunque se reduzca el movimiento.

## Movimiento y contraste dinámico

Microinteracción 150–220 ms, selección 200–260 ms, navegación 300–400 ms, cambio de pregunta 320–420 ms, revelación 500–700 ms y celebración de resultado de hasta 1000 ms. Preferir las curvas y los tokens Flutter existentes del proyecto. Mantener el estado final inmediato con movimiento reducido, sin escalas, traslados, partículas ni bucles. El indicador de una operación real puede quedar estático con texto accesible. Pausar la aurora cuando sale de pantalla o se pierde el foco. La transición de pregunta no puede dejar campos ni respuestas anteriores visibles durante la entrega.
