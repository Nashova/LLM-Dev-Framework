# Flujo: baseline, backup y rollback

Un punto de retorno solo sirve si se puede volver a él. Este flujo define qué es un baseline completo, cómo se crea, cómo se revierte código, datos o ambos, y cómo se comprueba que el respaldo realmente se restaura. La regla de fondo: un respaldo que nunca se restauró no es un respaldo.

## Propósito

Poder deshacer un cambio de infraestructura o de schema en minutos, con evidencia de qué estado se restaura. Complementa la sección de rollback de [sop-template.md](../02_governance_templates/sop-template.md), que solo trae un plan de contingencia genérico.

## Cuándo aplica

- Antes de tocar un archivo protegido (infraestructura, arranque, capa de datos, servicios compartidos). Ver [protected-files-protocol.md](../03_architecture_patterns/protected-files-protocol.md).
- Antes de una migración de schema o de un cambio de motor de base de datos.
- Cuando el último baseline tiene más de una semana y se va a modificar algo de lo anterior. No hay excepción: una deriva de schema real nació de saltarse este paso.

**No aplica** a cambios chicos de interfaz o estilos que no tocan archivos protegidos ni la base, a tests nuevos sin cambio de comportamiento, ni a cambios solo de documentación. Todo lo que toque infraestructura o schema lleva baseline primero.

## Precondiciones

- El ambiente está **funcional**: healthchecks verdes y tests pasando. Un baseline tomado desde un ambiente roto preserva el bug.
- Acceso al servidor y a la carpeta de backups.
- El commit desplegado está identificado (`git log -1`).

## Un baseline son cinco piezas

Si falta una, es un snapshot parcial y no sirve para rollback automatizado.

| # | Pieza | Cómo se registra |
|---|---|---|
| 1 | Código | Tag git anotado `baseline-<ambiente>-<fecha>` sobre el commit desplegado |
| 2 | Schema | Revisión actual del gestor de migraciones |
| 3 | Datos | Dump de la base copiado a la carpeta de backups del servidor con marca de tiempo, más una copia local fuera de git; el sha256 coincide en ambos lados |
| 4 | Imágenes | Imágenes de contenedor registradas por identificador (SHA) |
| 5 | Documento | Archivo del baseline con todo lo anterior y el estado funcional confirmado (healthchecks, tests) |

## Pasos para crear un baseline

1. Confirma el commit a bautizar con `git log -1`.
2. Crea el dump en el servidor: copia la base dentro del contenedor, sácala a la carpeta de backups con fecha, borra la copia temporal y calcula `sha256sum`.
3. Trae una copia local (carpeta ignorada por git) y compara el sha256.
4. Crea el tag: `git tag -a baseline-<ambiente>-<fecha> -m "<resumen>"`.
5. Genera el documento usando el baseline anterior como plantilla: fechas, SHA de imágenes, estado de datos.
6. Publica el tag: `git push origin <tag>`.

Un script (`baseline`) automatiza la parte mecánica: detecta el tag previo, calcula el siguiente número, lista los commits desde el baseline anterior, trae por SSH imágenes, contenedores, salud y estado de datos (motor, versión de migración, conteos, tamaño del último dump), escribe el documento con secciones fijas y crea el tag. Tiene opciones para previsualizar sin tag ni push. Queda **manual** lo que no se puede inferir: el porqué de los cambios y la verificación funcional que requiere un navegador. Armar el documento a mano costaba entre 6 y 10 llamadas de herramienta; ese es el criterio para convertirlo en script ([recurring-automation.md](./recurring-automation.md)).

## Rollback

Elige la variante según qué se rompió.

### Rollback de código (los datos siguen válidos)

1. `git checkout <tag-baseline>`.
2. Redespliega desde ese commit: reconstruye las imágenes del tag sin tocar datos.
3. Verifica con el script de estado y los healthchecks.

### Rollback de datos (la app está bien; alguien borró datos o un seed contaminó)

1. Avisa al equipo: se pierde lo producido entre el baseline y ahora.
2. Detén el backend para que nadie escriba.
3. Copia la base actual como `<base>.before_rollback`.
4. Restaura desde el backup del servidor (la fuente de verdad) con los permisos correctos.
5. Reinicia.
6. Verifica el sha256 contra el del documento y un conteo real de filas (usuarios, registros clave).

### Rollback completo (código y datos)

Anuncia al equipo, detén el backend, haz checkout del tag, redespliega (reconstruye) y restaura la base. La revisión de migración que el código del tag espera es la misma a la que apunta el backup, así que no hay deriva. Verifica estado, healthchecks y la suite.

### Rollback de schema

Solo cuando, después del baseline, corrió una migración destructiva y se quiere volver sin tocar datos nuevos. El `downgrade` se valida **siempre antes** en local con una copia de la base. Un `downgrade` de una migración que hizo `DROP COLUMN` o cambió un tipo con pérdida **no restaura datos**: el `downgrade()` de cada revisión debe estar bien escrito y ser simétrico. Ver [migration-chain-hygiene.md](../03_architecture_patterns/migration-chain-hygiene.md).

## Checklist antes de modificar un archivo protegido

Cinco preguntas, en este orden:

1. ¿Existe un baseline reciente? Si no, créalo antes de tocar nada.
2. ¿El cambio es aditivo o estructural? Aditivo es riesgo bajo; modificar o eliminar lógica existente es riesgo alto y se planifica como migración con su plan.
3. ¿Toca el schema? Entonces migración con `upgrade` y `downgrade` simétricos; nunca ad hoc ni sincronización automática de modelos.
4. ¿Hay tests del comportamiento existente? Si no, escribe el test primero.
5. ¿Se puede dividir? Cambios chicos, atómicos y desplegables por separado; no big-bang.

## Retención de backups

- En el servidor: los últimos 5 baselines y uno mensual.
- Local: sin límite (carpeta ignorada por git).
- Tags de git: permanentes (pesan kilobytes).
- Documento del baseline: permanente; es la fuente del contexto histórico.

## Respaldo rotativo automático en el arranque

El punto de entrada del backend corre un script de backup rotativo (1 copia productiva y 2 respaldos) y después las migraciones, en cada arranque; el script de despliegue también lo invoca. El script detecta el motor desde la URL de conexión (dump en formato propio para un motor cliente-servidor, copia con `cp -p` para un archivo). Dos detalles que ya fallaron:

- «Respalda solo si cambió» depende de la marca de tiempo del archivo: la rama de copia debe preservarla (`cp -p`, no `cp -f`).
- El motor de base de datos anterior **no se borra** tras migrar al nuevo hasta orden explícita del dueño; es la red de seguridad.

El punto de entrada es archivo protegido: no se modifica sin baseline previo.

## Verificar que el respaldo se restaura

Caso real: durante una migración de motor, el respaldo de cada arranque produjo archivos inservibles mientras el script imprimía «Completado» con el tamaño. El cliente de dump dentro del contenedor era de una versión mayor más nueva que el servidor; el archivo resultante no se podía leer con la herramienta de restauración del servidor, y restaurar con el cliente nuevo emitía una sentencia que el servidor viejo rechazaba, con código de salida distinto de cero. Nada lo indicaba hasta intentar restaurar.

Reglas:

1. Cualquier cambio al script de backup se verifica **restaurando** un dump en una base de prueba y comparando conteos, no viendo que imprima «Completado».
2. El cliente de dump se fija a la versión mayor del servidor y el build falla si el pin no quedó (`<cliente> --version` al final del paso de instalación). Si sube el servidor, sube el pin en el mismo cambio.
3. El caso de prueba de restauración forma parte de la suite de aceptación de cualquier migración de motor.

## Ensayar el rollback

Un rollback no ensayado es una hipótesis. Para un cambio de motor o de arranque:

1. Prepara un override de configuración que cambie la URL de conexión al motor anterior.
2. Ensaya la ida y la vuelta y mide los tiempos (en un caso real, del orden de diez segundos por sentido).
3. Registra la advertencia: toda escritura en esa ventana se pierde al volver, y el ensayo modifica el archivo del motor antiguo.
4. Ensaya también «la base no responde»: reiniciar solo el contenedor de la base con el backend arriba debe recuperarse solo; el ciclo completo de bajada y subida debe quedar sano.

## Verificación

- El tag aparece en el listado y `git show <tag>` apunta al commit correcto.
- El documento del baseline existe y declara las cinco piezas.
- El sha256 del dump coincide entre servidor y copia local.
- Se restauró al menos un dump en una base de prueba y los conteos coinciden.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Baseline desde un ambiente roto | El rollback devuelve el bug |
| Dump nunca restaurado | Respaldos inservibles descubiertos en la emergencia |
| `downgrade` no probado | Pérdida de datos al revertir |
| Cliente de dump de otra versión mayor | Archivo ilegible para el servidor |
| Retirar el motor anterior sin orden | Sin red de seguridad |
| Saltarse el baseline «por ser un cambio pequeño» en un archivo protegido | Deriva de schema |

## Checklist

- [ ] Ambiente funcional antes de empezar.
- [ ] Las cinco piezas registradas.
- [ ] sha256 de servidor y local coinciden.
- [ ] Documento del baseline con estado funcional.
- [ ] Restauración probada en una base de prueba.
- [ ] Rollback ensayado y tiempos anotados (cambios de motor o de arranque).
- [ ] Respuesta a las cinco preguntas antes de tocar un archivo protegido.

## Relacionado

- [protected-files-protocol.md](../03_architecture_patterns/protected-files-protocol.md), [migration-chain-hygiene.md](../03_architecture_patterns/migration-chain-hygiene.md), [db-engine-migration.md](../03_architecture_patterns/db-engine-migration.md), [deployment-hazards-catalog.md](../03_architecture_patterns/deployment-hazards-catalog.md).
- [release-promotion.md](./release-promotion.md), [recurring-automation.md](./recurring-automation.md).
- [sop-template.md](../02_governance_templates/sop-template.md), [change-safety-template.md](../02_governance_templates/change-safety-template.md).
- Skill: [backup-before-risk](../../skills/backup-before-risk/SKILL.md).
