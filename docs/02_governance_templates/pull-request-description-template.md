# Plantilla: Descripción de Pull Request

**Cuándo usarla:** en todo PR de código. Guárdala como plantilla precargada del repositorio (por ejemplo en el directorio de configuración del proveedor de Git) para que cada PR nuevo la traiga rellena.
**Quién la llena:** quien abre el PR; el script de envío puede completarla. El revisor la usa como lista de verificación.

Flujo completo en [revisión y fusión de PR](../04_workflows/pr-review-and-merge.md) y en [flujo de cambio trazable](../04_workflows/traceable-change-flow.md). La skill [pr-flow](../../skills/pr-flow/SKILL.md) automatiza el cierre.

---

## Restricción de tamaño

**La descripción no pasa de 4,000 caracteres** en proveedores que lo imponen: el servidor rechaza más y un script que no lo sabe falla a medias. El detalle va en los mensajes de commit y en el documento de decisión; la descripción enlaza, no repite. Cuenta caracteres antes de enviar si la generas por script.

## Título y rama

| Elemento | Formato |
|---|---|
| Rama | `<id>-<slug-corto-en-minúsculas>` |
| Título | `PBI <id>: <resumen>` o `Bug <id>: <resumen>` con el **tipo real** del work item |
| Varios work items | `Bug <id1>, Bug <id2>: <resumen>` en una rama `<id1>-<id2>-<slug>`, un commit por work item |
| Sin work item | `Sin work item: <motivo>` (excepción auditable) |
| Promoción | `Release: <origen> -> <destino> (PBI <id>, Bug <id>)` |

El tipo se consulta en la API del gestor; un título no prueba el tipo. Un ID de Task suelta se reclasifica antes de usarlo.

---

## Esqueleto

```markdown
## Qué cambia
[1-2 frases: el cambio, en términos de lo que hace el sistema ahora.]

## Por qué
[Problema o requisito. Enlace al work item: #<id>. Criterio de aceptación que cumple.]

## Reglas de negocio aplicadas o modificadas
- [RN-xxx: nombre corto] / [«ninguna»]
- Si la regla es **nueva**: quién la confirmó y cuándo; si difiere del código, indícalo.

## Cómo se probó
- [ ] Pruebas automáticas del área: [comando] -> [N pruebas, M fallos]
- [ ] Prueba que falla sin el cambio y pasa con él (si es corrección)
- [ ] Prueba manual: [pasos] en [ambiente], con [tipo de sesión o rol]
- [ ] Linter y validación estática sin violaciones nuevas
- [ ] Documentos vivos actualizados en el mismo PR (si cambió una regla, un archivo protegido o permisos)

## Riesgos y despliegue
- Migraciones: [ninguna / nombre y si es idempotente]
- Variables de entorno o configuración nuevas: [ninguna / lista]
- Orden de despliegue entre repositorios: [servicio antes que cliente / n.a.]
- Formatos de intercambio (anchos de campo, nombres de archivo): [no cambian / confirmación del negocio]
- Reversa: [cómo se deshace]

## Otros repos afectados
[Ninguno / repositorio y PR con el mismo título, enlazados entre sí.]
```

---

## Notas sobre el PR de promoción

- La promoción entre ramas de ambiente **arrastra todo lo pendiente** de la rama de origen. Antes de abrirla, calcula el diff entre ambas (commits por repositorio y migraciones nuevas) y confírmalo con el dueño.
- La descripción puede ser mínima si el título y los work items enlazados bastan; agrega lo que arrastra el bloque y las migraciones.
- Un hotfix se abre como **un PR por rama de ambiente con el mismo y único commit**; la descripción indica que el resto de lo pendiente no viaja.
- Nunca se completa la promoción borrando la rama de ambiente. Detalle en [promoción de releases](../04_workflows/release-promotion.md).

---

## Reglas de llenado

1. «Qué cambia» describe comportamiento; «Por qué» enlaza el work item. Si no puedes redactar el porqué, falta el work item.
2. En «Cómo se probó» marca solo lo que **ejecutaste**; deja sin marcar lo pendiente y di por qué. Una casilla marcada sin evidencia es un error.
3. «Riesgos y despliegue» nunca se deja vacío: escribe «ninguno» explícitamente cuando aplique.
4. Quien abre el PR no lo completa ni aprueba por su cuenta si la política exige un revisor; los comentarios se resuelven antes de la fusión.
5. Errores típicos: título con el tipo equivocado de work item; descripción de más de 4,000 caracteres; omitir las reglas de negocio nuevas; olvidar el PR hermano en otro repositorio; decir «probado» sin comando ni resultado.
6. Cada commit nuevo invalida aprobaciones previas si la política lo exige: reconfirma al revisor.
