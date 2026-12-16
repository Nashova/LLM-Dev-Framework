# Flujo: work items, Tasks y estimación

Define qué tipos de work item existen, qué es (y qué no es) una Task, cómo se estima y se registran las horas, y cómo se escribe en el gestor de tareas sin dañar un tablero compartido. Complementa [traceable-change-flow.md](traceable-change-flow.md) (el ID como hilo) y [sprint-control.md](sprint-control.md) (cadencia y cierre).

## Propósito

- Que el esfuerzo sea visible: un PBI sin Task no deja ver cuánto costó.
- Que las Tasks sean trabajo con entregable y no un registro duplicado de los pasos del flujo.
- Que toda escritura al gestor sea confirmada, validada por el propio gestor y reversible en lo posible.

## Cuándo aplica

Equipos que usan un gestor con PBI/Bug/Task (Azure DevOps, Jira, GitHub Projects, GitLab Issues con épicas) y quieren medir esfuerzo real.

## Precondiciones

1. Un CLI o script de work items con modo simulación (puede ser un adaptador sobre el proveedor; ver el patrón al final).
2. Token personal por persona con alcances mínimos.
3. Definición de Done escrita ([traceable-change-flow.md](traceable-change-flow.md)).

## Tipos de work item y qué NO es una Task

| Tipo | Qué es | Unidad |
|---|---|---|
| Feature / módulo | Agrupa PBIs de una capacidad | estado derivado |
| PBI | Una capacidad que un usuario nota | puntos (1, 2, 3, 5, 8, 13) |
| Bug | Algo que no hace lo esperado | puntos |
| Task | Trabajo con entregable, hijo de un PBI/Bug | horas (1 a 8) |

Una Task tiene responsable, estimación en horas, padre PBI/Bug y un título `[área] verbo + objeto`. Tipos útiles de Task: `[Backend]`, `[Frontend]`, `[Docs]`, `[Spike]` (máximo un día), `[QA] validar <id>` (solo si hay casos de prueba).

**No son Tasks** los pasos del flujo: crear o fusionar el PR, desplegar, revisar. El gestor ya los registra solo (PR enlazado, merge, estado, pipeline). En un caso real, las Tasks degeneraron hasta que dos de cada tres eran pasos del flujo y la mayoría no tenía estimación.

Excepción deliberada: la Task de QA (`[QA] Validar <id> en <ambiente>`), una por work item, que puede cerrarse después de que el work item ya esté Done. Es una excepción a la regla de coherencia padre-hijo y se declara como tal.

Un PBI de 1-2 puntos puede no tener Tasks de desglose; uno de 3 o más se desglosa. Eso no contradice la regla siguiente: aun el PBI chico lleva una Task.

## Todo PBI/Bug lleva al menos una Task, con información completa y horas

Regla nacida de una corrección del dueño tras cerrar un PR sin Task, repetida varias veces después:

1. Cada PBI/Bug tiene al menos una Task con descripción autocontenida: qué se hizo, criterios de aceptación y pendientes. La descripción no remite a archivos del repositorio.
2. La Task lleva horas estimadas, trabajadas (completed) y restantes (remaining).
3. Al crear el PBI (o al enviar el cambio, si ya se hizo) se crea la Task hija con la estimación; las horas se registran antes de cerrar.
4. La Task pasa a Done al fusionar, con Remaining Work en 0. El gestor puede rechazar cerrar una Task sin trabajo restante definido: registra las horas primero.
5. El PBI/Bug pasa a Done solo según la definición de Done del ambiente (normalmente, en producción).
6. Los tiempos estimados bajan por el uso de IA, pero sin recortar al mínimo posible.

## Dos escalas de estimación

- **Puntos** para PBI/Bug (1, 2, 3, 5, 8, 13; más de 13 se divide).
- **Horas** para Task (1 a 8; más de 8 se divide en dos).
- Los puntos no son horas y no se convierten.

| Puntos | Referencia |
|---|---|
| 1 | Cambio puntual de un archivo, sin riesgo |
| 2 | Un día, un módulo |
| 3 | Dos o tres días, backend y frontend |
| 5 | Una semana, o toca permisos, schema o varias pantallas |
| 8 | Más de una semana, o integración sin precedente |
| 13 | Señal de que hay que partirlo |

La referencia rige para work items nuevos desde la fecha de la decisión; no se estiman retroactivamente los regularizados.

## Flujo de estimación y registro de horas

1. **Planeación**: cada work item comprometido tiene descripción, criterios y puntos; los de 3 o más puntos se desglosan en Tasks con horas. La suma de horas del sprint es la carga comprometida.
2. **Ejecución**: al terminar una sesión en una Task, registra horas (`log <task> --hours H [--remaining R]`): suma lo hecho y baja lo pendiente. La estimación original **no** se cambia; se conserva para comparar al cierre.
3. **Terminar**: pasar la Task a Done deja el trabajo restante en 0.
4. **Cierre de sprint**: el reporte compara estimado, completado y restante, y avisa cuántas Tasks quedaron sin estimar; lo no terminado se arrastra con sus horas restantes ([sprint-control.md](sprint-control.md)).
5. **Revisión**: compara estimado contra completado y ajusta la referencia de puntos. Sin historial no hay velocidad; tras los primeros sprints, los puntos terminados por sprint son la base para decidir cuánto comprometer.

## Línea base medida que motivó estas reglas

Antes de imponer el proceso, mide el estado y déjalo escrito. En un caso real la medición (consultas de solo lectura) mostró:

- más de la mitad de los PRs aprobados solo por su autor y ningún comentario de revisión;
- ningún PBI con criterios de aceptación;
- dos tercios de las Tasks eran pasos del flujo;
- cientos de Tasks sin estimación.

Esa foto justificó cada regla de este documento y permite medir la mejora después.

## Consultas de solo lectura repetibles

Guarda las consultas de la línea base en un documento para repetirlas cada sprint (en Azure DevOps, consultas WIQL; en otros gestores, filtros guardados):

1. PRs por autor y por aprobador, y cantidad de hilos de revisión.
2. PBIs/Bugs sin descripción o sin criterios de aceptación desde el estado Approved.
3. Tasks sin estimación, o sin padre.
4. Tasks cuyo título es un paso del flujo.
5. Work items citados en commits que no llevan la etiqueta del proyecto.

La herramienta que ejecuta estas consultas es de solo lectura (GET, y POST únicamente al endpoint de consultas) y nunca imprime el token.

## Regularización retroactiva honesta (backfill)

Cuando un proyecto empezó sin exigir work item por cambio (en un caso, todos los commits sin ID, dos PRs en toda la historia y varios PBIs sin etiqueta):

1. Mide la línea base desde el gestor y desde git (políticas activas, PRs históricos, porcentaje de commits con work item, ramas viejas, sprints) y déjala escrita.
2. Prepara un plan en JSON: etiquetar los existentes, crear PBIs para el trabajo ya hecho (descripción y criterios redactados a partir de lo desplegado) y enlazar cada commit a su PBI (un commit puede pertenecer a dos).
3. Simula (`backfill --plan x.json`: el gestor valida sin guardar) y aplica solo tras confirmar.
4. Los PBIs creados llevan «Registrado de forma retroactiva» y la etiqueta `retroactivo`: es un registro honesto de trabajo existente, no planeación fingida posterior. El reparto automático por fecha los omite.
5. Para la historia previa, un generador puede armar un PBI Done por cada entrada del CHANGELOG anterior al primer sprint, sin duplicar existentes (comparación difusa de títulos normalizados y plan intermedio auditable).
6. Limitación: el gestor fija la fecha de cierre al día de la carga y esos PBIs no enlazan commits.

## Peculiaridades de la API del gestor que ya costaron tiempo

Checklist reutilizable (ejemplos de Azure DevOps; busca el equivalente en tu proveedor):

- [ ] El responsable se escribe con el nombre visible, no con el correo.
- [ ] Las consultas WIQL no admiten `CONTAINS` sobre la ruta de área (usa `=` o `UNDER`), pero sí sobre etiquetas.
- [ ] Enlazar un commit es una relación de artefacto (`Fixed in Commit`); el gestor también enlaza solo si el mensaje cita `#<id>`.
- [ ] Las respuestas grandes se paginan (`$top`); no asumas que viste todo.
- [ ] Un alcance faltante del token da 401, 403 o un código de autorización específico; revisa alcances antes de sospechar del ID.
- [ ] El estado intermedio se llama «In Progress», no «Doing»; los nombres de estado vienen del proceso del tablero.
- [ ] El endpoint de miembros del equipo puede dar 401: busca al responsable por consulta.
- [ ] Un recurso de evaluación de políticas puede existir solo en versión preview; sin el sufijo, responde 400.
- [ ] Dos IDs pasados a un script como archivo pueden concatenarse en un solo número de ocho dígitos: usa un arreglo en proceso y vincula el segundo con una relación aparte.
- [ ] Etiquetas duplicadas al enviar «A; B» cuando A ya se añade sola.
- [ ] Mover por error a un sprint equivocado se corrige con un PATCH de la ruta de iteración.
- [ ] Los campos de texto son HTML: convierte texto plano a entidades y listas; los títulos con caracteres no ASCII pueden producir mojibake o 400 (usa títulos ASCII).
- [ ] Un campo de texto de la app puede tener largo máximo: más de eso y la base responde 500.
- [ ] Una red corporativa con inspección TLS rompe los CLIs del proveedor y la verificación de certificados de librerías que traen su propio almacén; el almacén del sistema operativo funciona con la librería estándar (`urllib`, `Invoke-RestMethod`).
- [ ] Los sprints pueden estar bloqueados por falta del permiso de crear nodos hijos (error de autorización al crearlos): el calendario se calcula localmente y no se confía en las fechas del nodo remoto.
- [ ] Verifica cada lote leyendo el work item después de escribir.

## Escrituras en el gestor: simular primero, confirmar cada lote

1. Toda herramienta que escribe muestra primero qué haría **y** le pide al gestor que valide el parche sin guardar (`validateOnly=true`): así se validan responsable, ruta de sprint, relaciones y reglas de estado con las reglas reales. Se imprime «simulación» y la respuesta de validación.
2. Solo la bandera explícita (`--apply`, `-Execute`) escribe. Al final el modo simulado dice «no se escribió nada, repite con --apply».
3. El primer uso de cada lote se corre en simulación y se confirma con la persona: tipo, título e ID antes de crear, mover o editar. El tablero es compartido y visible para la dirección.
4. Las herramientas nunca borran.
5. No se tocan políticas de rama, rama por defecto ni permisos sin orden explícita del dueño ([protected-branch-policies.md](protected-branch-policies.md)).
6. Una sesión nueva no escribe en el gestor sin simulación y confirmación previas.

Las herramientas con este diseño suelen tener: `check` (conexión, permisos y, con validación, que el token pueda escribir sin escribir), `estado`, `audit`, `new`, `move`, `log`, `tag`, `carry-over`, `backfill` y cierre de PR. La lógica (referencias `#123`, clasificación de archivos, reglas de estimación, reporte) vive en funciones puras con pruebas; lo específico del proveedor, en un adaptador.

## Dos canales, dos credenciales, token personal por persona

1. Git por SSH (llave registrada) para ramas; API REST con token personal para work items, PRs y consultas.
2. Cada persona crea **su** token y **su** llave. El token nunca se pega en chats, scripts, commits ni documentos; si se filtra, se revoca y se crea otro.
3. Alcances mínimos (por ejemplo: Code lectura/escritura, Work Items lectura/escritura, Project y Team lectura, Build lectura), vigencia máxima de 90 días, restringido a la organización, guardado en un archivo local ignorado por git o en una variable de entorno de usuario. Si coexisten ambos, decide cuál manda (el archivo, en un caso real: una variable vieja pisaba al token nuevo y daba permisos distintos según la herramienta). El lector tolera el BOM del archivo.
4. Si el token falta, **dilo y detente**: no lo busques en archivos, historiales ni otras variables de entorno. Nunca copies tokens ni llaves privadas entre máquinas.
5. No guardes salidas con el encabezado de autorización ni volcados con nombres o correos en el repo.
6. Verificación sin imprimir secretos: el comando `check`; `ssh -T` responde «Shell access is not supported» (o similar) cuando la autenticación funcionó.

### La trampa del token vencido

Cuando el token vence, el gestor no devuelve un error: devuelve la página HTML de inicio de sesión como usuario anónimo (a veces con 203). Los scripts deben detectar `<html` en la respuesta y decir «el gestor rechazó el token; renuévalo». Una pantalla de login en una respuesta que debía ser JSON siempre significa credencial caducada o ausente.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Crear Tasks «Crear PR», «Deploy» | Ruido; horas falsas |
| Cerrar una Task sin registrar horas | Rechazo del gestor o esfuerzo invisible |
| Cambiar la estimación original | No se puede comparar al cierre |
| Escribir en el gestor sin simular | Tablero compartido dañado |
| Estimar retroactivamente lo regularizado | Velocidad inventada |
| Guardar el token en el chat | Revocación y rotación |

## Checklist

- [ ] El PBI/Bug tiene al menos una Task con descripción completa y horas.
- [ ] Las Tasks son trabajo con entregable (salvo la Task de QA).
- [ ] Puntos para PBI/Bug, horas (máx. 8) para Task.
- [ ] Horas registradas con `log` antes de cerrar; Remaining en 0.
- [ ] Escritura precedida de simulación y confirmación.
- [ ] Token personal, con alcances mínimos y vigencia; nunca en chats.

## Relacionado

- [traceable-change-flow.md](traceable-change-flow.md), [sprint-control.md](sprint-control.md), [tracker-sync.md](tracker-sync.md), [protected-branch-policies.md](protected-branch-policies.md).
- [../02_governance_templates/work-item-template.md](../02_governance_templates/work-item-template.md), [../03_architecture_patterns/secrets-management.md](../03_architecture_patterns/secrets-management.md), [../03_architecture_patterns/sandbox-mode-safety.md](../03_architecture_patterns/sandbox-mode-safety.md).
