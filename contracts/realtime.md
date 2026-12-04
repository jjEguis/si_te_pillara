# Avisos de partidas en tiempo real

`GET /v1/realtime` acepta un upgrade con `Authorization: Bearer <token>`.
Los clientes web pueden obtener un ticket mediante `POST /v1/realtime/tickets`
con el mismo encabezado. El ticket vence en 30 segundos y se consume una sola
vez. Se envían los subprotocolos `pillara.v1` y `ticket.<ticket>`. El servidor
selecciona `pillara.v1`.

```json
{"type":"game.invited","gameId":"a7eb2641-bac2-46ce-b3c4-420ea44a234c","version":1}
{"type":"game.updated","gameId":"a7eb2641-bac2-46ce-b3c4-420ea44a234c","version":2}
{"type":"couple.changed"}
```

Los avisos se publican después de confirmar la transacción. El canal
verifica la sesión y la membresía antes de difundir avisos de partida.
El cierre de sesión y la renovación de tokens cierran el canal anterior.
El servidor comprueba la sesión durante el ping periódico.

El cliente consulta REST al conectar y ante una versión nueva y usa
la consulta periódica para recuperar avisos perdidos. Los avisos no
contienen respuestas. El snapshot es la fuente de verdad y filtra la
revelación según el estado de la ronda.

En partidas por bloques, un aviso puede indicar que se desbloqueó la fase
siguiente. Volver a consultar el snapshot aunque el jugador ya haya
entregado todas sus respuestas o predicciones. El progreso de la pareja
se puede mostrar sin exponer lo que contestó.
Go verifica la sesión y la pareja activa para cada grupo de avisos
pendientes antes de enviarlos por la conexión.

En local se permiten los orígenes de la vista web en el puerto 8085.
Compose acepta `WEB_ORIGIN` como lista de orígenes exactos separados
por comas. En despliegue, usa HTTPS y WSS con tu origen configurado.
