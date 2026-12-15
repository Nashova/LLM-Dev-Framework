# Patrón: medios autenticados y sincronización en puentes de mensajería

Aplica a aplicaciones web o bandejas omnicanal que muestran adjuntos privados (imágenes, audios, documentos) o se conectan con cuentas externas de mensajería en tiempo real.

## El problema

Al integrar una bandeja de atención con clientes y almacenamiento privado surgen fallas sutiles que rompen la operación diaria aunque las pruebas de texto pasen:

1. **Imágenes rotas tras autenticación por encabezado**: las etiquetas HTML nativas (`<img>`, `<video>`) no envían encabezados `Authorization: Bearer`. Si el backend o almacenamiento exige JWT en ese encabezado y el frontend renderiza URLs directas al recurso, el texto del chat aparece completo pero todas las fotos se muestran rotas.
2. **Fallos silenciosos por token expirado**: algunos endpoints devuelven listas vacías o `200 OK` degradado cuando el token expiró, dejando la pantalla en blanco en vez de forzar renovación de sesión.
3. **Sesiones fragmentadas e identificadores divididos en puentes externos**: si cada usuario del equipo intenta vincular su propia sesión hacia la misma cuenta comercial, compiten o muestran historiales distintos; además, plataformas modernas usan identificadores internos opacos (`LID` u equivalentes) junto a números telefónicos, partiendo una misma conversación en dos hilos o perdiendo mensajes propios salientes (`fromMe`) y respuestas citadas.

## El patrón: proxy de medios autenticado, `401` explícito y puente compartido unificado

1. **Servir adjuntos privados vía proxy autenticado o tokens firmados temporales**: nunca abrir un bucket privado al público para "arreglar" imágenes rotas, ni dejar `<img>` apuntando a endpoints que solo aceptan `Bearer` en header. Exponer un endpoint proxy en el backend que valide sesión (cookie `HttpOnly`, token efímero de alcance limitado o descarga vía `fetch` autenticado convertido a URL segura) o emitir URLs firmadas de corta duración.
2. **Exigir `401` estricto ante JWT expirado**: toda ruta protegida debe rechazar credenciales expiradas o inválidas con HTTP `401` para que el cliente interceptor (ver `docs/03_architecture_patterns/centralized-api-interceptors.md`) redirija o renueve sesión de inmediato.
3. **Una sola cuenta puente compartida por espacio de trabajo**: cuando todo el equipo atiende un mismo número o canal comercial, mantener la conexión del puente centralizada en el backend por organización/espacio de trabajo, no por usuario individual.
4. **Resolución canónica de identidades y sincronización bidireccional**: mapear identificadores alternos u opacos hacia la identidad canónica del contacto antes de persistir mensajes, sincronizar tanto mensajes entrantes como salientes propios (`fromMe`) e historial previo, preservar etiquetas comerciales y guardar el identificador del mensaje citado para permitir salto directo al contexto original.

## Regla práctica

- Antes de dar por lista una vista de chat o galería, verificar en navegador real que **las imágenes adjuntas cargan con estado `200`** con sesión activa y fallan de forma controlada si caduca.
- Un endpoint protegido nunca responde `200 []` con token expirado: siempre `401`.
- En puentes de mensajería, normalizar IDs alternos y mensajes `fromMe` en el adaptador de entrada para que ni el UI ni la base de datos dupliquen hilos del mismo cliente.

## Ejemplo real (caso anónimo)

En una bandeja omnicanal conectada a mensajería instantánea para captura rápida de pedidos, los operadores reportaron cuatro síntomas encadenados: al pulsar conectar no sincronizaba para todo el equipo, las conversaciones aparecían divididas bajo IDs numéricos opacos sin mostrar mensajes enviados desde el teléfono, las fotos compartidas no se veían y al caducar la sesión la bandeja quedaba vacía sin pedir reingreso. Se resolvió aplicando exactamente estas cuatro reglas: `401` estricto en el backend, actualización del puente a una sesión compartida única con resolución de IDs alternos e historial completo incluyendo `fromMe` + etiquetas, salto clicable en mensajes citados y un proxy autenticado para entregar imágenes del almacenamiento privado.

## Checklist corto

- [ ] ¿Las imágenes/adjuntos privados cargan correctamente desde `<img>`/`<video>` mediante proxy autenticado o URL firmada temporal sin abrir el bucket al público?
- [ ] ¿Un token JWT expirado devuelve HTTP `401` en vez de listas vacías o pantallas mudas?
- [ ] ¿La sesión de mensajería comercial se comparte de forma consistente para todo el equipo autorizado?
- [ ] ¿Se resuelven identificadores alternos para evitar hilos duplicados y se sincronizan mensajes salientes propios (`fromMe`), etiquetas y referencias citadas?
