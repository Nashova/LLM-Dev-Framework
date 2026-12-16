# Patrón: higiene de la cadena de migraciones

Aplica a proyectos con un gestor de migraciones versionadas (Alembic, Flyway, Prisma Migrate, migraciones de un framework MVC). Complementa `tolerant-migrations.md`, que trata la idempotencia y los seeds tolerantes; este patrón trata la **cadena** como artefacto: cómo se nombra, cómo se ejecuta al arrancar y cómo se protege de los errores que no se ven en local.

## 1. El identificador de revisión con límite de longitud

- **Síntoma engañoso:** tras desplegar una migración, el backend queda en `Restarting` y el healthcheck da 502 indefinido. Solo el final de `docker logs` muestra `value too long for type character varying(32)` en el `UPDATE` de la tabla de versiones.
- **Causa raíz:** la columna que guarda la revisión actual es `VARCHAR(32)` (límite del propio gestor). El `UPDATE` final corre en la misma transacción que la migración; al fallar se revierte **todo**, y cada reintento del entrypoint encuentra el mismo estado y falla igual: un bucle silencioso. Lo que cuenta es el string `revision`, no el nombre del archivo. Un nombre de FK de más de 63 caracteres produce el mismo bucle en PostgreSQL.
- **Se repitió dos días después** con 33 caracteres: la regla estaba solo en un párrafo y nadie relee esa página antes de nombrar una migración.
- **Regla:** revisión de máximo 32 caracteres y nombres de constraints dentro del límite del motor, **verificados por script**. Principio general: documentar no basta cuando el error se repite; conviértelo en un chequeo mecánico.
- **Chequeo (pseudocódigo del pre-commit):**

```
para cada archivo de migración nuevo o modificado:
    extraer el valor de "revision = '...'"
    si longitud > 32: fallar el commit con el nombre del archivo
```

El primer síntoma pasa a ser un error local instantáneo en vez de un bucle de reinicio en el servidor.

## 2. La migración es la única fuente de verdad del esquema

- El entrypoint corre las migraciones en cada arranque; el módulo principal de la aplicación **no** llama a un `create_all()` ni equivalente.
- Todo modelo nuevo se importa en el módulo base que agrega los modelos al metadata, y nunca editas un modelo sin su migración.
- El script de inicialización solo siembra datos (y solo agrega seeds; no borra los existentes). Nunca lo uses para cambios de esquema.
- Un `create_all()` genera drift silencioso (`tolerant-migrations.md`).

## 3. Múltiples heads y archivos huérfanos

Dos orígenes de «Multiple head revisions»:

- **Archivo huérfano en el servidor:** un deploy por extracción sobrescribe pero no borra (`deployment-hazards-catalog.md`, entrada 10). Soluciónalo con sync destructivo con exclusiones.
- **Ramas paralelas** que crean migraciones desde el mismo padre. Haz `git pull` (actualiza tu rama) antes de crear una migración nueva y verifica en CI que haya un único head.

«Can't locate revision» suele significar que desplegaste desde una rama que no contiene una migración que el ambiente ya aplicó: despliega siempre desde la rama que las contiene todas.

Diagnóstico de ambos: `docker logs <backend> --tail 40`.

## 4. Respaldo antes de migrar en cada arranque

El entrypoint respalda la base y luego migra; el script de respaldo detecta el motor desde la URL (dump nativo para el motor cliente-servidor, copia con fecha preservada para el embebido) y se invoca desde el entrypoint y desde el deploy. Un respaldo que no se restauró nunca no cuenta: ver el post-mortem en `db-engine-migration.md`. El entrypoint es un archivo protegido y no se modifica sin un baseline previo (`../04_workflows/backup-baseline-rollback.md`).

## 5. Un override de URL que no aísla

- **Síntoma engañoso:** para probar una migración contra una base descartable corriste el gestor con un flag de override de URL (en Alembic, `-x sqlalchemy.url=...`) y, en realidad, migraste la base de desarrollo **versionada** en git. Lo notaste porque `git status` mostró un binario modificado tras un comando «inocuo».
- **Causa raíz:** el archivo `env.py` asigna la URL desde la configuración de la aplicación y esa asignación pisa tanto el valor del archivo de configuración como el flag. El flag solo llena un diccionario que `env.py` debe leer a propósito.
- **Regla:** para correr una migración contra una base descartable, define la variable de entorno que lee la configuración (`DATABASE_URL`) antes de invocar el gestor y límpiala después. Tras **cualquier** experimento local con migraciones, `git status -- <archivo de base>` y `git checkout -- <archivo>` si cambió. Corolario de diseño: un archivo de base binario versionado en git es una trampa; evítalo.

## 6. Booleanos, valores por omisión y columnas nuevas

- Booleanos con `sa.false()`/`sa.true()`, nunca `sa.text("0")`: SQLite acepta el entero y PostgreSQL lo rechaza. Seis migraciones históricas tuvieron que corregirse por esto.
- Columnas nuevas con el modo de recreación por lotes del gestor (`batch_alter_table`) e idempotentes: comprueba con el inspector si la columna ya existe antes de crearla.
- Tablas nuevas solo si faltan; seeds por clave única; `downgrade` probado en una base en memoria.
- Las migraciones que insertan datos usan SQL explícito, no el ORM: los modelos evolucionan y la migración debe correr con el esquema histórico.
- Un modelo con una columna de texto añade una prueba de longitud declarada: SQLite no la impone y el error de producción solo aparece en el otro motor.

## 7. Inicialización tolerante de lo que el arranque necesita

Un módulo que agrega un planificador de tareas al arranque compartido de la aplicación y cae al leer su tabla (inexistente en una base sin migrar, como la de un worktree) rompe el arranque **completo** y, con él, cualquier test que instancie la aplicación: más de 240 pruebas fallaron por algo ajeno a lo que tocaban. Envuelve su inicialización en `try/except` tolerante y nunca asumas que su tabla ya existe.

## 8. Receta tolerante para registrar un módulo en el catálogo por migración

Cuando la aplicación tiene un catálogo de módulos en base de datos, una migración que lo registra sigue los pasos del patrón tolerante (`tolerant-migrations.md`):

1. Si la tabla de módulos no existe, `return` (ambiente sin catálogo).
2. Si el `code` ya existe, `return` (idempotencia).
3. Resuelve la sección y el rol **por nombre**; si faltan, aborta con aviso y no los crees.
4. Si el rol del módulo es menor que el de su sección, elévalo (nunca lo bajes) para respetar la invariante.
5. Resuelve el área por nombre con tolerancia: si falta, déjala en `NULL` en vez de abortar.
6. Inserta con SQL explícito, no con el ORM.
7. Vincula a la aplicación por nombre y, si el vínculo exige un registro que tampoco existe, créalo de forma idempotente.
8. Auto-asigna el módulo solo al superadministrador; nunca asignes en masa a otros usuarios.

Esta receta se reconstruyó investigando migraciones antiguas tres o cuatro veces antes de escribirla una vez; escribe las recetas repetidas en el manual del proyecto.

## 9. Dónde se ve cada error

| Error | Dónde aparece | Cómo lo evitas |
|---|---|---|
| Revisión de más de 32 caracteres | Solo en el servidor, como bucle de reinicio | Chequeo del pre-commit |
| Booleano con texto `"0"` | Solo en el motor cliente-servidor | Expresiones portables y pruebas en ese motor |
| Múltiples heads | Al arrancar, en el servidor | `git pull` previo y verificación de un único head en CI |
| Archivo huérfano en el servidor | Al arrancar, tras un deploy por extracción | Sync destructivo con exclusiones |
| Migración corrida contra la base equivocada | En `git status`, después | Variable de entorno y revisión de `git status` |

## Ejemplo real (caso A)

Una migración con un identificador de 34 caracteres dejó el backend en bucle de reinicio; dos días después ocurrió con 33. Solo el chequeo del pre-commit lo detuvo. En paralelo, un archivo de migración dejado por otra sesión en el servidor produjo el error de múltiples heads hasta que el deploy pasó a sincronizar con borrado y exclusiones.

## Checklist corto

- [ ] ¿La revisión tiene 32 caracteres o menos, verificado por el pre-commit?
- [ ] ¿Hiciste `git pull` antes de crear la migración y hay un único head?
- [ ] ¿Probaste la migración con una variable de entorno, no solo con un flag, y revisaste `git status` después?
- [ ] ¿Los booleanos usan expresiones portables y las columnas nuevas son idempotentes?
- [ ] ¿El entrypoint respalda antes de migrar y tienes un baseline previo antes de tocarlo?
