---
name: release-promotion
description: Promover cambios entre ramas de ambiente (desarrollo, staging, producción) sin arrastrar de más ni destruir la rama de ambiente. Úsala cuando el usuario diga "promueve a staging", "libera a producción", "sube solo el PBI X", "prepara el release", "haz el hotfix", "abre el PR de promoción", o cuando vayas a abrir o completar un PR entre ramas de ambiente. NO la uses para el PR normal de un work item hacia la rama de desarrollo (eso es pr-flow).
---

# Promover entre ramas de ambiente

Con una rama por ambiente (`development` -> `staging` -> `main`), cada merge despliega un solo ambiente y la
promoción es **en bloque**: promover un cambio trae todo lo que esté pendiente en la rama de origen. La
mayoría de los incidentes de liberación salen de olvidar esa frase.

## Antes de abrir el PR de promoción

1. **Lista qué arrastra.** `git fetch` y luego `git log --oneline origin/<destino>..origin/<origen>` por
   cada repo afectado. El script `scripts/release-diff.sh` (o `.ps1`) lo resume con los work items
   enlazados y las migraciones nuevas.
2. **Empaqueta contra la lista completa de commits de la rama**, no contra la memoria reciente. Dos fallos
   reales: se olvidó un cambio que sí estaba en staging, y un commit «no relacionado» dependía de un
   `include` de otro commit cuyo archivo se había excluido (el código llegó sin su archivo).
3. **Compara por árbol, no por mensaje ni por conteo de commits.** El mismo mensaje puede tener distinto
   diff en dos ramas, y un hotfix puede existir solo arriba. `git diff --stat origin/<destino> origin/<origen>`.
4. **Compara el head de migraciones** del ambiente destino con las de la rama. Desplegar una rama que no
   contiene una migración ya aplicada deja el backend en bucle de reinicio.
5. Antes de prometer «libero solo X», verifica que el resto de lo arrastrado también está listo. Si no, X
   sale como hotfix.

## Hotfix: tres PR con el mismo commit

El cherry-pick selectivo sobre la rama superior conflúa cuando otro cambio reescribió la misma función.
Procedimiento:

1. Crea la rama del hotfix desde la rama de producción.
2. Escribe primero la prueba que **falla sin la corrección y pasa con ella**; el PR toca solo el archivo de
   la corrección y su prueba.
3. PR a `development`, luego a `staging` y a `main`, con **el mismo y único commit** en los tres.
4. Anota qué más tiene `development` que producción todavía no tiene.

## Reglas del PR de promoción

- Título `Release: <origen> -> <destino> (<work items>)`; todos los work items enlazados. Sin descripción
  larga si título y enlaces bastan.
- **No borres la rama de ambiente al completar.** La casilla «eliminar rama de origen» suele venir marcada
  por omisión y destruiría la rama que sostiene el ambiente. Recuérdalo en el PR y en la receta.
- Orden en repos separados: **API primero, interfaz después**; las migraciones corren con la API. Las dos
  combinaciones de versión (API nueva con SPA vieja, y al revés) deben ser compatibles.
- Un PR por repo afectado, con el mismo título y referencia cruzada.
- Nunca empujes directo a una rama de ambiente. El asistente abre el PR; **no lo completa** sin orden
  literal (ver `pr-flow`).
- Si no hay pipeline de pruebas en el PR, la suite completa local es el requisito y se dice en la
  descripción.

## Después de promover

1. Verifica en solo lectura: build y despliegue terminados, imagen con el número esperado, código nuevo
   presente dentro del contenedor, salud y logs sin 5xx (`docs/04_workflows/post-release-validation.md`).
2. Comprueba el estado real con git, no con notas previas: las notas de «producción aún no tiene X» se
   desactualizan el mismo día.
3. Actualiza la base de conocimiento y el estado de los work items según el ambiente (ver
   `work-item-hygiene`).

## Antipatrones

- Completar un PR de promoción con la rama de origen marcada para borrar.
- Prometer una liberación parcial sin ver qué más arrastra.
- Declarar «mismo contenido» porque coinciden los mensajes de commit.
- Un pipeline de interfaz que borra el directorio publicado antes de compilar: la app queda en blanco
  durante el despliegue. Compila aparte y reemplaza al final.

## Checklist

- [ ] Lista de commits y migraciones arrastradas revisada con el dueño.
- [ ] Head de migraciones del destino comparado con la rama.
- [ ] Hotfix: prueba que falla primero y tres PR con un solo commit.
- [ ] «Eliminar rama de origen» desmarcado; orden API -> SPA respetado.
- [ ] Verificación posterior de solo lectura hecha y registrada.

## Relacionado

- `docs/04_workflows/release-promotion.md`
- `docs/04_workflows/post-release-validation.md`
- `docs/04_workflows/protected-branch-policies.md`
- `docs/03_architecture_patterns/branch-per-environment-config.md`
- `scripts/release-diff.sh` y `scripts/repo-sync-check.sh`
- `skills/pr-flow/SKILL.md` y `skills/acceptance-testing/SKILL.md`
