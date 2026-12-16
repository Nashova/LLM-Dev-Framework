---
name: backup-before-risk
description: Dejar un baseline de cinco piezas, un respaldo probado y un rollback ensayado antes de un cambio de datos, esquema o archivo protegido. Úsala cuando el usuario diga "voy a migrar", "cambia el esquema", "toca el compose o el proxy", "actualiza el entrypoint", "restaura el respaldo", "haz un rollback", o antes de modificar cualquier archivo PROTEGIDO o de desplegar un cambio de infraestructura. NO la uses para cambios chicos de UI o CSS, pruebas nuevas sin cambio de comportamiento ni cambios solo de documentación.
---

# Respaldo antes del riesgo

Sin baseline no hay rollback limpio. Y un respaldo que nunca se restauró es una suposición: en un caso real,
el respaldo automático producía volcados que el servidor no podía restaurar y nada lo indicaba.

## Cuándo aplica

Cambios que tocan esquema de datos, archivos de infraestructura (orquestación, proxy, imágenes, entrypoint,
dependencias ancladas), servicios compartidos o cualquier archivo protegido. No aplica a lo listado en la
descripción.

## Las cinco preguntas antes de tocar un archivo protegido

1. ¿Hay un baseline reciente? Si no, créalo **antes** de tocar nada. Si el último tiene más de una semana,
   crea uno nuevo; no hay excepción.
2. ¿El cambio es aditivo o modifica lógica existente? Aditivo es riesgo bajo; modificar o eliminar es
   riesgo alto y se planifica como migración con su plan.
3. ¿Toca el esquema? Migración formal con `upgrade` y `downgrade` simétricos; nunca un script ad hoc ni
   creación automática de tablas.
4. ¿Hay pruebas del comportamiento existente? Si no, escríbelas primero.
5. ¿Se puede dividir en cambios chicos, atómicos y desplegables por separado? Evita el big-bang.

## Un baseline son cinco piezas

Si falta una, es un snapshot parcial y no sirve para rollback automatizado.

| # | Pieza | Cómo |
|---|---|---|
| 1 | Código | tag anotado `baseline-<ambiente>-<fecha>` en el commit desplegado |
| 2 | Esquema | revisión actual del gestor de migraciones |
| 3 | Datos | volcado con timestamp en la carpeta de respaldos del servidor, copia local ignorada por git y **hash coincidente** en ambos lados |
| 4 | Imágenes | identificadores de las imágenes en uso |
| 5 | Documento | todo lo anterior más el estado funcional confirmado (healthchecks, pruebas) |

Prerrequisito: el ambiente debe estar **funcional**. Un baseline de un ambiente roto preserva el bug.
Verifica al terminar: el tag existe y apunta al commit correcto, el documento existe y el hash coincide.

## Respaldo probado

1. El volcado se crea en el servidor, no solo en tu máquina.
2. Pruébalo: restáuralo en una base descartable y cuenta filas reales (usuarios, tablas clave). Un respaldo
   sin restauración probada no cuenta.
3. El motor anterior (el archivo de base de datos que se migró) **no se borra** hasta orden explícita del
   dueño.
4. Que el entrypoint haga un respaldo rotativo antes de migrar en cada arranque es una red de seguridad, no
   un sustituto del baseline.

## Plan de rollback ensayado

Escrito antes del cambio y probado en local con una copia de los datos.
- **Solo código:** `git checkout <tag>`, redeploy desde ese commit, verificar estado y healthchecks. Los datos
  no se tocan.
- **Solo datos:** avisa al equipo (se pierde lo producido desde el baseline); detén el backend; copia la
  base actual como `.before_rollback`; restaura desde el respaldo del servidor; reinicia; verifica hash y
  conteo de filas reales.
- **Completo:** lo anterior en orden (anunciar, detener, checkout, redeploy, restaurar, verificar). El head de
  migraciones del código del tag es al que apunta el respaldo, así que no hay deriva.
- **Esquema:** `downgrade` solo si lo validaste antes con una copia. Un `downgrade` de un `DROP COLUMN` no
  restaura datos; el `downgrade()` de cada revisión debe estar bien escrito.

## Retención

En el servidor, los últimos baselines más uno mensual; en local sin límite (ignorado por git); los tags y el
documento del baseline son permanentes.

## Antipatrones

- «Lo respaldo después de probar el cambio.»
- Confiar en el respaldo automático sin haberlo restaurado nunca.
- Borrar el motor anterior tras migrar «porque ya funciona».
- Hacer rollback de datos sin avisar a quien escribe en ese ambiente.

## Checklist

- [ ] Baseline de cinco piezas reciente y con hash verificado.
- [ ] Respaldo restaurado de prueba, con conteo de filas.
- [ ] Rollback escrito y ensayado en local.
- [ ] Cambio dividido en pasos atómicos; pruebas previas existentes.
- [ ] Documentación viva actualizada en el mismo commit.

## Relacionado

- `docs/04_workflows/backup-baseline-rollback.md`
- `docs/03_architecture_patterns/protected-files-protocol.md` y `docs/03_architecture_patterns/tolerant-migrations.md`
- `docs/03_architecture_patterns/migration-chain-hygiene.md` y `docs/03_architecture_patterns/db-engine-migration.md`
- `skills/safe-change-gate/SKILL.md` y `skills/acceptance-testing/SKILL.md`
