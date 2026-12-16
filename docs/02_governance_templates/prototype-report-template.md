# Plantilla: Informe de prototipo (API y UI)

> **Cuándo usarla:** al terminar un prototipo construido sin work item de entrega (para validar un contrato, un diseño o una idea con datos reales). El informe deja claro qué se hizo, qué falta y cómo convertirlo en una entrega. **Quién la llena:** quien construyó el prototipo. Se escribe uno por repositorio (p. ej. uno de API y uno de interfaz). Si el prototipo tiene pantallas, complétalo con la [revisión visual](visual-review-template.md).

Nombre de archivo sugerido: `PROTOTIPO_<tema>_<API|SPA>_<AAAA-MM-DD>.md`.

---

## Esqueleto

````markdown
# PROTOTIPO: [tema] — [API | UI]

> **Estado:** rama local, **sin push, sin PR, sin work item**.
> **Contrato:** [archivo del contrato o especificación que se implementó]
> **Repositorio / rama / worktree:** [nombres, sin rutas absolutas de máquinas reales]

## 1. Qué es y qué NO es
[Un párrafo: qué valida el prototipo. No es código de entrega.]

## 2. Endpoints (o pantallas)
| Método y ruta | Quién la llama | Qué responde | Permiso requerido |
|---|---|---|---|

## 3. Permisos y rol temporal
- Cómo se autentica el prototipo.
- **Rol o atajo temporal:** qué hace y **el único lugar** donde reemplazarlo por el real.

## 4. Qué hace el servicio, por capas
| Capa (controlador, servicio, acceso a datos) | Responsabilidad | Archivo |
|---|---|---|

## 5. Desviaciones del contrato
| Punto del contrato | Qué se hizo distinto | Motivo |
|---|---|---|

## 6. Qué se dejó fuera
[Funciones, casos, validaciones, y por qué.]

## 7. Migraciones
[Cambios de esquema creados, si los hay, y su reversa.]

## 8. Cómo correr las pruebas
```bash
# comando exacto, con el entorno necesario
```
> Si la suite no corre en un solo proceso, indica cómo dividirla.

## 9. Resultados reales
| Verificación | Fuente (doble / copia / fuente real de solo lectura) | Resultado (con conteos) |
|---|---|---|
> Al menos una verificación contra la **fuente real en solo lectura**.

## 10. Lecciones
- [p. ej. el doble de pruebas tenía menos columnas que la fuente real; solo la corrida real lo mostró]

## 11. Para seguir (convertir el prototipo en entrega)
- [ ] Crear el work item real (no se inventa el ID).
- [ ] Reemplazar el rol temporal.
- [ ] Cerrar las desviaciones del contrato.
- [ ] [lo que falte]
````

---

## Reglas de llenado

- **Un prototipo sin work item no se empuja ni abre PR.** El informe dice explícitamente qué falta para convertirlo en entrega.
- Declara las desviaciones del contrato: el siguiente lector asumirá que se cumplió.
- Los resultados llevan conteos reales («N casos, M fallos»), no «todo pasa».
- Prueba al menos una vez contra la fuente real de solo lectura. Las pruebas con dobles no ven diferencias de esquema reales, y un `stub` global puede contaminar el pool de conexiones de otras pruebas ([test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md)).
- Cualquier autenticación simulada va protegida (solo desarrollo, solo local, solo con bandera) y documentada ([dev-only-mock-auth.md](../03_architecture_patterns/dev-only-mock-auth.md)).
- No incluyas datos reales ni valores de credenciales en el informe.
- Si una prueba nueva falla, pregunta primero qué dice sobre el código antes de «arreglar el test».

## Relacionado
[visual-review-template.md](visual-review-template.md) · [spec-for-developer-template.md](spec-for-developer-template.md) · [new-module-playbook.md](../04_workflows/new-module-playbook.md) · [honest-reporting-and-verification.md](../00_philosophy/honest-reporting-and-verification.md)
