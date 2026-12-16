# Patrón: diseño del archivo de entrada para LLM

Aplica a cualquier repositorio donde una herramienta de IA carga un archivo de instrucciones al inicio de cada sesión (`AGENT_GUIDE.md` y sus copias por herramienta). Explica cómo dimensionarlo, qué poner, qué dejar fuera y cómo mantener varias herramientas sin que sus reglas diverjan. Complementa [universal-multi-ai-setup.md](universal-multi-ai-setup.md) (cómo se propaga) y [skills-and-triggers.md](skills-and-triggers.md) (qué se promueve a protocolo auto-disparado).

## El problema

El archivo de entrada se carga en cada sesión y de nuevo tras cada compactación del contexto. Se paga siempre, y su costo crece con cada regla que se le agrega. Dos fallas opuestas:

- **Archivo enorme:** cuarenta secciones, la sesión lo lee y 40 turnos después ya no tiene «activa» la regla relevante. Además consume miles de tokens antes de empezar a trabajar.
- **Reglas copiadas a cada herramienta:** las reglas duplicadas entre archivos de distintos proveedores divergieron. Una herramienta operaba con la versión vieja sin que nadie lo notara.

## Corto a propósito, con el detalle aparte

En un caso real el archivo de entrada se recortó de unos 35 KB a unos 14 KB (cerca de 9,000 tokens menos por sesión). El texto completo, sin recortes, se movió a una referencia detallada separada con la instrucción «búscalo ahí antes de preguntar». En el archivo de entrada quedó solo lo que no se negocia, el flujo de trabajo, el checklist y los enlaces. Fija un presupuesto de tamaño (por ejemplo 15 KB) y haz que el safety-check avise si se supera.

Estructura recomendada del archivo corto:

1. Qué es el proyecto (tres líneas).
2. **Lectura obligatoria según lo que vayas a tocar** (ver abajo).
3. Modelo de permisos resumido.
4. Tabla de comandos del flujo (los scripts).
5. Convenciones (idioma, nombres) y reglas de base de datos y migraciones.
6. Secretos: dónde viven y qué decisión se tomó, sin valores.
7. Checklist «antes de tocar algo»: un punto por riesgo real, cada uno con enlace a la guía que explica el porqué.
8. «Si algo está roto»: diagnóstico en orden.

## Lectura obligatoria según lo que vayas a tocar

En vez de una lista plana de documentos, una viñeta por tipo de tarea, cada una con una frase de «para qué»:

| Si vas a tocar | Lee primero |
|---|---|
| Un módulo o pantalla nueva | el playbook de módulos |
| Infraestructura, despliegue, modelos, RBAC | la guía de seguridad de cambios y la de arquitectura |
| Código de backend o frontend | las guías respectivas |
| La lógica de un servicio | el manual técnico, con citas archivo:línea |
| Servidores, bases, tablas o procesos del dominio | la base de conocimiento, antes de investigar |
| El tablero de trabajo | el flujo de work items y PR |
| Una sesión nueva o una persona nueva | el handoff o el onboarding |

## Tabla «si te preguntan X, lee Y»

Una segunda tabla enruta por síntoma, no por tipo de tarea: la pregunta, el **mensaje de error literal**, un nombre de pantalla o un proceso, hacia el documento y el script exactos. Incluir el texto literal del error permite a la sesión hacer coincidir lo que ve con la fila, sin explorar el repositorio.

| Si ves o te preguntan | Lee o corre |
|---|---|
| `exec ./entrypoint.sh: no such file or directory` (el archivo existe) | fin de línea de los scripts de arranque, catálogo de incidentes |
| 502 tras un despliegue con contenedores sanos | [proxy-dns-cache-invalidation.md](proxy-dns-cache-invalidation.md) |
| «Multiple head revisions are present» | cadena de migraciones, archivos huérfanos en el servidor |
| Pantalla sin datos y sin error visible | prefijo del API en el cliente HTTP ([ui-design-rules-as-code.md](ui-design-rules-as-code.md)) |
| Error de guardado con estado «sin respuesta» | [save-status-zero-verification.md](save-status-zero-verification.md) |

## Problemas conocidos para no redescubrir

Dos listas curadas al final del archivo de entrada:

- **Conocidos:** defectos y límites ya investigados. Cada uno con fecha y método de verificación («consulta en vivo», «lectura del código», «interpretación sin confirmar»). Una sesión nueva no gasta tokens redescubriéndolos.
- **Resueltos, no los reportes como pendientes:** lo que ya se corrigió (por ejemplo, el problema de fin de línea de los scripts de arranque) para que nadie lo vuelva a abrir.

Los ítems se **mueven** de una lista a la otra al corregirse, con fecha. Plantilla: [known-issues-list-template.md](../02_governance_templates/known-issues-list-template.md).

## Punteros finos para otros proveedores

Un archivo maestro contiene todas las reglas. Los archivos de los demás proveedores (el estándar abierto de agentes, el de Gemini, el de Copilot) **solo apuntan** al maestro, con un resumen mínimo de lo imprescindible y la tabla de scripts. No copian reglas, las referencian. Las reglas duplicadas divergieron; las referenciadas no pueden. Si la generación automática de copias (ver [universal-multi-ai-setup.md](universal-multi-ai-setup.md)) no es viable, este es el mínimo seguro.

- **Espejo de skills:** las skills se espejan en la carpeta que cada herramienta espera (por ejemplo una carpeta de agentes), apuntando a la misma fuente. Un manifiesto que apunta a una biblioteca externa por ruta absoluta debe omitirse en silencio si falta, nunca fallar.
- **Mandato de postmortem:** por cada bug crítico corregido, el agente anexa una entrada al log de postmortems (fecha, problema, causa raíz, solución con archivos, deuda o SOP generado). Si se corrigió un flujo, se documenta la plantilla de comandos exacta. Ver [incident-log-pattern.md](incident-log-pattern.md).

## Bitácora vigente

Una bitácora por periodo con fecha de corte. El archivo de entrada señala cuál es la vigente. Las anteriores quedan con un banner «histórico» y solo se tocan cuando un pendiente suyo cambia. Cada afirmación de estado lleva fecha («al corte de la fecha indicada»). Plantilla: [bitacora-template.md](../02_governance_templates/bitacora-template.md).

## Qué NO poner en el archivo de entrada

- Procedimientos de más de diez líneas (van a un documento o a una skill).
- Valores de secretos, hosts, IPs o nombres de personas.
- Listas que cambian cada semana (migraciones, cantidad de tests): apunta al comando que da el dato real.
- Afirmaciones sobre estado de pipelines o ambientes sin fecha.
- Reglas copiadas de otro archivo.
- Documentación aspiracional: decir que un archivo de secretos existe cuando nunca se creó.

## Ejemplo real (caso B)

Un ecosistema con varios repositorios tenía el archivo maestro con las reglas numeradas y cuatro archivos más de otros proveedores con reglas copiadas. Con el tiempo divergieron: una herramienta seguía el flujo anterior de ramas. Se convirtieron en punteros finos al maestro y la divergencia desapareció. En el mismo cambio se movió el problema de fin de línea a «resueltos» y se agregó el mandato de postmortem por bug crítico.

## Checklist corto

- [ ] ¿El archivo de entrada cabe en el presupuesto de tamaño y el detalle vive en una referencia aparte?
- [ ] ¿Hay una sección «lectura obligatoria según lo que vayas a tocar»?
- [ ] ¿La tabla «si te preguntan X, lee Y» incluye mensajes de error literales?
- [ ] ¿Las listas de conocidos y resueltos tienen fecha y método?
- [ ] ¿Los archivos de otros proveedores solo apuntan al maestro?
- [ ] ¿Cada checklist del archivo remite a la guía del porqué?
- [ ] ¿Ningún enlace del archivo está roto? (ver [ai-knowledge-base-verification.md](ai-knowledge-base-verification.md))
