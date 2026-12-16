# Flujo: comunicados de liberación y paquetes de entrega

Cómo anunciar un release a dos audiencias (clientes y equipo interno) sin afirmar nada que no esté en el código liberado, y cómo entregar trabajo a otra persona o sesión en un paquete autosuficiente. El texto lo prepara el asistente; **el envío siempre lo hace una persona**.

## Propósito

Evitar tres fallas: anunciar algo que el cliente no ve o que ya existía, comunicar funciones apagadas o reglas sin confirmar, y enviar antes de que el cambio esté en producción. La fuente de verdad es el **diff real** de la liberación, no la memoria ni los títulos de los PR.

## Cuándo aplica

- Después de que una promoción a producción se fusionó y desplegó.
- Cuando hay que entregar a otro equipo un trabajo que debe ejecutarse donde el autor no tiene acceso (servidores internos, máquina de otra persona).

## Precondiciones

- Un script de solo lectura que reúna los hechos de la liberación (ver [release-promotion.md](./release-promotion.md)).
- Dos plantillas vivas, una para el cliente y una interna, y un script que las valida.
- Una herramienta interna de envío con token de servicio, con filtros de destinatarios y vista previa.
- Decisiones de redacción ya tomadas por el responsable (firma, idioma, contacto). Plantilla en [release-announcement-template.md](../02_governance_templates/release-announcement-template.md).

## Reglas fijas del comunicado

- Idioma del cliente en el texto; la conversación con el equipo, en el idioma del equipo.
- Firma única de equipo, sin nombre ni cargo.
- Se envía **después del merge y del despliegue**, desde una cuenta que no recibe respuestas (el texto lo dice).
- **Sin fecha ni horario**: «acaba de publicarse».
- **Sin identificadores de work item, números de PR ni jerga técnica** en el texto que se envía.
- Dos audiencias: lo que el cliente no ve no va en su correo; lo interno va solo en la versión interna. Contacto distinto por audiencia.
- No se comunican funciones apagadas en producción ni reglas que el negocio no confirmó.
- Solo se afirma lo **verificado en el diff real** de la rama; el tipo de work item se consulta a la API, no se deduce del título.
- Sin histórico: las plantillas se **sobrescriben** en cada release; el historial lo guarda git.

**Criterio de contenido.** Va lo que el usuario nota: pantallas, mensajes, rendimiento perceptible, archivos generados y cambios de comportamiento que afectan cómo trabaja. No va: pruebas, CI/CD, migraciones, refactors sin efecto visible, funciones apagadas, reglas sin confirmar, IDs, nombres de rama o de archivo.

**Estructura fija:** asunto, saludo, «se ha publicado una nueva versión», secciones «Nuevo y mejorado», «Corregido» y «Lo que puedes notar» (solo las que apliquen), contacto, aviso de que no se reciben respuestas, cierre y firma.

**Qué se envía.** Solo el contenido entre un marcador de inicio y uno de fin (`<!-- SEND-START -->` y `<!-- SEND-END -->`). Debajo de la plantilla interna van las **notas para quien envía** (work items, PR de origen, qué se dejó fuera y por qué, qué confirmar); esas no se envían y por eso pueden llevar IDs.

## Pasos: el flujo de nueve pasos

1. **Reúne los hechos con un script de solo lectura:** por repositorio, los commits de la rama previa que no están en producción, el PR de promoción abierto y los work items enlazados.
2. **Lee el diff real** y decide qué ve cada audiencia.
3. **Actualiza las dos plantillas**, con un comando del asistente que sigue un skill.
4. **Valida con un script:** firma, idioma, ausencia de fechas, IDs y marcadores, aviso de no respuesta, contacto correcto, y que el correo de cliente no contenga nada interno.
5. **Revisión del equipo.**
6. **Espera el PR de promoción completado y desplegado**, y confírmalo (un 200 de la API no es un merge; ver [pr-review-and-merge.md](./pr-review-and-merge.md)).
7. **Publica a la herramienta de envío** con el token de servicio. La autorización es permanente para este paso del responsable, y solo tras pasar la validación. Es idempotente: repetir responde «sin cambios».
8. **La persona envía desde la herramienta**, solo con producción desplegada, con filtros y vista previa. El envío es real e irreversible y la herramienta no tiene modo de prueba: para probar se quitan los filtros y se agrega solo la dirección propia.
9. **Deja las plantillas actualizadas** en el repositorio.

Cuando cambian las reglas, se actualizan juntos el README del módulo, las dos plantillas, el script de validación y el skill; si no, divergen.

## Verificación

- El validador pasa sobre ambas plantillas.
- Cada afirmación del texto se puede señalar en el diff de la liberación.
- El PR de promoción figura como completado y desplegado antes del envío.
- La publicación a la herramienta respondió «publicado» o «sin cambios».

## Errores frecuentes

| Error | Remedio |
|---|---|
| Incluir algo que el cliente no ve | El validador lo detecta; separar audiencias |
| Anunciar algo que ya existía | Comparar contra la rama de producción |
| Fecha, ventana o identificadores | El validador los rechaza |
| Dejar contenido del release anterior | Reescribir completo |
| Enviar antes del despliegue | Esperar el paso 6 |
| Editar la plantilla a mano en la herramienta | La siguiente publicación la sobrescribe; editar siempre el repositorio |
| Probar con filtros activos y mandar a usuarios reales | Quitar filtros y usar solo la dirección propia |
| Firmar con nombre | Firma única de equipo |
| Afirmar por título de PR | Leer el diff |

## Paquetes ZIP de entrega

Cuando el trabajo debe ejecutarse donde el autor no llega, se entrega un ZIP autosuficiente con la fecha en el nombre: `Paquete_<tema>_<AAAA-MM-DD>.zip`. Casos típicos: una funcionalidad con sus documentos y handoff, o un paquete de medición de carga.

### Qué contiene

| Carpeta | Contenido |
|---|---|
| `00_MAESTRO` | Qué se pide, reglas innegociables, hipótesis, entregable esperado |
| `02_Scripts` | Solo lectura; no imprimen secretos |
| `03_Consultas` | SQL de solo lectura, cada una con «cómo leer el resultado» |
| `04_Plantilla` | Formato del resultado que debe volver |

### Reglas

- «Sin lectura» **nunca** se rellena con cero.
- Se separa lo medido de lo estimado.
- Las pruebas con carga solo en un ambiente de pruebas, con autorización expresa y condiciones de parada.
- Los secretos nunca viajan en el paquete.
- La evidencia con credenciales (respuestas crudas, cabeceras, estado de pantalla) vive fuera del repositorio y no se copia a documentos; el análisis referencia la carpeta, no su contenido.

### Cómo se versiona

La fecha en el nombre identifica la versión; un paquete corregido lleva fecha nueva, no sobrescribe el anterior. El resultado devuelto sigue la plantilla y cada hipótesis queda «confirmada», «descartada» o «sin lectura». Ver [load-measurement-package-template.md](../02_governance_templates/load-measurement-package-template.md).

## Checklist

- [ ] Hechos tomados del diff real, no de la memoria.
- [ ] Plantilla de cliente e interna actualizadas y sobrescritas.
- [ ] Validador en verde.
- [ ] Sin IDs, fechas ni jerga en lo que se envía.
- [ ] PR de promoción completado y producción desplegada.
- [ ] Publicado con el token de servicio.
- [ ] Envío hecho por una persona, con vista previa.
- [ ] Paquete ZIP fechado, sin secretos, con plantilla de resultado.

## Relacionado

- [release-promotion.md](./release-promotion.md), [post-release-validation.md](./post-release-validation.md), [pr-review-and-merge.md](./pr-review-and-merge.md).
- [release-announcement-template.md](../02_governance_templates/release-announcement-template.md), [load-measurement-package-template.md](../02_governance_templates/load-measurement-package-template.md).
- [authorization-and-autonomy.md](../00_philosophy/authorization-and-autonomy.md): por qué el envío lo hace una persona.
- [user-manuals-process.md](./user-manuals-process.md).
