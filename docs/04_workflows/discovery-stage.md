# Flujo: etapa de Discovery (análisis, diseño y planeación sin código)

Cómo separar el trabajo de pensar del trabajo de construir. Un Discovery produce tres documentos cortos y una lista de decisiones para el dueño del producto; no produce código ni estimaciones comprometidas. Se entrega como borrador en un PR que no se fusiona hasta que el dueño responde, de modo que la revisión del PR es la revisión del Discovery.

## Propósito

Evitar dos fallas repetidas: programar sobre una petición ambigua (el resultado no coincide con lo que el negocio esperaba) y estimar o comprometer en un sprint trabajo cuyo diseño nadie ha validado. El Discovery fija qué se sabe (con evidencia), qué se propone, qué se descartó y qué decide el dueño, antes de que exista un work item de implementación.

## Cuándo aplica

- Una petición con varias pantallas, varias entregas o preguntas abiertas al negocio.
- Un cambio con riesgo técnico no medido (migración de motor o de versión mayor, rendimiento, integración nueva).
- Un trabajo que, por su tamaño, probablemente supere los 13 puntos.
- No aplica a un bug acotado o a un cambio cuya solución ya está decidida: ahí se va directo al [flujo de cambio trazable](./traceable-change-flow.md).

## Precondiciones

- Un responsable de negocio que pueda contestar preguntas y decidir (el «dueño»).
- Acceso de solo lectura a las fuentes que se van a verificar (código, ramas, bases, servidores).
- Una rama de trabajo y un PR de documentación, que se abre sin intención de fusionar de inmediato.

## Las etapas de trabajo y su mapeo a estados

El Discovery es la primera de cinco etapas. Los nombres coinciden con el catálogo de estatus que el tracker del producto ya usa, para no inventar vocabulario nuevo. Mientras no exista un campo propio, la etapa se marca con una etiqueta en el work item.

| Etapa | Qué ocurre | Estado del work item | Marca |
|---|---|---|---|
| Discovery | Análisis, diseño y planeación; sin código | New | etiqueta `Discovery` |
| Desarrollo | Rama, código, pruebas, PR; Tasks con horas | Committed (en un sprint) | módulo «en desarrollo» |
| Verificación | Despliegue a un ambiente previo, verificación de solo lectura, criterios comprobados, constancia en el work item | Committed | etiqueta `Verificacion` |
| Producción | Documentación al día (manual técnico, changelog, manual de usuario, tracker, versión del módulo) | Done | módulo «en producción» |
| Pausado | Se detiene a propósito, con el motivo escrito | New | etiqueta `Pausado` |

Quedó sin confirmar en el origen: si Verificación merece ser etapa propia, si las etiquetas deben pasar a un campo dedicado (requiere permisos de administración del tablero) y si la sincronización con el tracker debe leer la etiqueta. Hasta decidirlo, la etiqueta es la fuente.

## Pasos

1. **Abrir el work item del Discovery.** Estado New, etiqueta `Discovery`, colgado del módulo (Feature) al que pertenece. No se estima ni se asigna a un sprint hasta que la planeación esté aprobada.
2. **Crear la carpeta del tema.** Un directorio por tema, dentro de la carpeta de roadmap de la documentación: `<roadmap>/discovery/<tema>/`. Contiene tres archivos.
3. **Escribir el análisis** (`01_analisis.md`):
   - situación actual y usuarios, con lo que necesita cada uno;
   - fuentes de datos **verificadas**, cada una con fecha y método («consulta en vivo», «lectura del código», «interpretación sin confirmar»);
   - restricciones, preguntas abiertas, alcance y lo que queda fuera.
4. **Escribir el diseño** (`02_diseno.md`):
   - solución propuesta y **alternativas descartadas con su motivo**;
   - datos y reglas, interfaces o comandos, casos límite, riesgos;
   - siempre incluye la alternativa más simple posible y pregunta si cubre la regla real. La complejidad (tablas de mapeo, precedencias, autoaprendizaje) solo entra si el dueño la pide.
5. **Escribir la planeación** (`03_planeacion.md`): PBIs y puntos propuestos, criterios de aceptación, Tasks con horas (máximo 8 por Task), dependencias, sprint propuesto, Definition of Done y qué se decide en la revisión.
6. **Abrir el PR de documentación sin fusionar.** Los comentarios del dueño se hacen en el PR y se resuelven antes de fusionar. Fusionar equivale a aprobar el Discovery.
7. **Cerrar el resumen desglosando cada pendiente** (ver la sección siguiente).
8. **Al aprobarse**, el PBI pasa a Approved con criterios y puntos; las Tasks se crean al comprometerlo en un sprint; se quita la etiqueta `Discovery`.

## Las seis reglas de un Discovery

1. Los borradores nacen en rama y PR **sin fusionar**; la revisión del dueño es la revisión del PR.
2. Lo no confirmado con el dueño se marca como pregunta abierta o interpretación, nunca como hecho.
3. El work item se crea al abrir el Discovery (New + etiqueta, colgado de su módulo, con enlace a los borradores) y no se estima hasta aprobar la planeación.
4. Al aprobarse: Approved con criterios y puntos; Tasks al comprometerlo en un sprint; se quita la etiqueta.
5. Si el trabajo suma más de 13 puntos, se parte en PBIs usables por separado, cada uno Approved con sus criterios.
6. Si el Discovery concluye que no vale la pena: el work item pasa a Removed con el motivo escrito; los borradores se conservan como registro.

Verificación mecánica: filtrar el tablero por la etiqueta; un PR abierto equivale a un Discovery en revisión.

## Esqueleto de un Discovery largo

Cuando el tema lo justifica (migraciones, plataformas, rendimiento), un solo documento con estas secciones sustituye a los tres archivos. La plantilla completa está en [discovery-template.md](../02_governance_templates/discovery-template.md); el resumen:

0. Cabecera: fecha, estado («borrador para revisión; sin work item de implementación ni código»), alcance.
1. Resumen de 5 a 10 puntos con la conclusión y la recomendación.
2. Estado actual verificado: tabla `dato | valor | cómo se verificó`. Nunca «creo que».
3. Destino y ciclo de vida (hacia dónde se va, soporte, fechas).
4. Compatibilidad por salto, una tabla por cada paso.
5. Hallazgos en el código con archivo y línea.
6. Estrategia (por qué este orden).
7. Plan por fase, cada una con puntos de atención, **criterios de salida** y reversión.
8. Liberación y reversa.
9. Decisiones para el dueño: `decisión | opciones | recomendación | consecuencia`.
10. Riesgos: probabilidad, impacto, mitigación.
11. Cómo repetir las consultas (comandos exactos).
12. Sin explicar todavía: lo medido y no entendido.

Regla: todo «estado actual» se verifica en el momento de escribir (versiones contra los manifiestos, ramas contra el remoto) y se anota cómo.

## Variante de rendimiento con spike acotado

Cuando el problema es de rendimiento, el Discovery agrega estas secciones antes de proponer fases:

- **Problema y evidencia**: qué se midió y qué no se logra explicar; hipótesis descartadas con la sonda que las descartó.
- **Decisión de producto**: qué experiencia se busca (por ejemplo, «responder en segundos» o «responder en segundo plano»).
- **Propuesta por fases**: de cada fase, qué cambia, qué mide y cuándo se abandona.
- **Opciones de motor** A, B y C con pros y contras.
- **Spike**: objetivo, datos que no se versionan, tabla de métricas a capturar, **tope de tiempo** y el inventario de funciones que deben conservarse.
- **Criterios de éxito numéricos**, riesgos, pendientes.

Las fases ya ejecutadas se enlazan con su medición posterior (antes y después, por tamaño de caso). El método de medición está en [performance-investigation.md](./performance-investigation.md).

## Desglosar cada pendiente, no resumir

Un cierre que dice «faltan tus decisiones 1, 2, 3 y 6» obliga al dueño a releer todo. El resumen final es una lista numerada donde cada ítem trae:

- la pregunta concreta;
- la recomendación del redactor;
- quién decide;
- qué desbloquea la respuesta.

Los pendientes que son trabajo y no se resuelven en el momento se registran además en el tracker del producto, no solo en el chat. Nunca se listan solo identificadores: cada ítem lleva un título legible y su estado.

## Decisiones del dueño, con fecha

Los Discovery cierran con una tabla de decisiones:

| # | Decisión | Opciones | Recomendación | Consecuencia | Respuesta (fecha, quién) |
|---|---|---|---|---|---|

Reglas:

- La respuesta se registra con fecha y quién la dio, en el propio documento y, si es regla de negocio, en el [registro de reglas](../02_governance_templates/business-rules-registry-template.md).
- Lo decidido se lista aparte como «ya decidido, no reabrir» y se copia al [registro de decisiones](../02_governance_templates/decision-log-template.md) y a la memoria de sesión, para que una sesión futura no lo proponga de nuevo.
- Una decisión se aplica con su alcance exacto: no se amplía a casos que el dueño no mencionó.
- Si el dueño responde con un matiz posterior, la nota antigua se marca como reemplazada y se enlaza la nueva.

## Verificación

- Los tres documentos existen y el PR sigue abierto hasta la respuesta del dueño.
- Cada dato de «estado actual» tiene fecha y método.
- Cada alternativa descartada tiene motivo.
- No hay PBI estimado ni asignado a sprint antes de la aprobación.

## Errores frecuentes

| Error | Consecuencia | Remedio |
|---|---|---|
| Fusionar el PR del Discovery sin respuesta | Se pierde la señal de aprobación | El PR queda abierto a propósito |
| Presentar una interpretación como hecho | El diseño se apoya en algo falso | Marcar «interpretación sin confirmar» |
| Estimar antes de aprobar la planeación | Compromiso sobre un diseño que cambia | Sin puntos hasta Approved |
| Resumir pendientes con números | El dueño no puede decidir | Pregunta y recomendación por ítem |
| Diseñar un motor de reglas complejo | La regla real era la simple | Incluir siempre la alternativa mínima |
| Usar vocabulario de dominio sin confirmar | Pantalla rehecha | Escribir el glosario y confirmarlo antes de construir |

## Checklist

- [ ] Work item de Discovery en New con etiqueta y colgado de su módulo.
- [ ] Tres documentos (o uno largo) con datos verificados, fecha y método.
- [ ] Alternativa más simple incluida y alternativas descartadas con motivo.
- [ ] PR de documentación abierto, sin fusionar.
- [ ] Resumen con cada pendiente: pregunta, recomendación, quién decide, qué desbloquea.
- [ ] Tabla de decisiones con fecha de respuesta.
- [ ] Trabajo pendiente registrado en el tracker.

## Relacionado

- [discovery-template.md](../02_governance_templates/discovery-template.md) y [decision-log-template.md](../02_governance_templates/decision-log-template.md).
- [work-items-and-estimation.md](./work-items-and-estimation.md): Definition of Ready y estimación.
- [traceable-change-flow.md](./traceable-change-flow.md): lo que sigue tras aprobar.
- [performance-investigation.md](./performance-investigation.md).
- [requirements-to-task-pipeline.md](../03_architecture_patterns/requirements-to-task-pipeline.md).
- [discovery-questionnaire.md](../02_governance_templates/discovery-questionnaire.md): cuestionario de arranque con el cliente.
