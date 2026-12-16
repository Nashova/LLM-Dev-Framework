---
name: knowledge-capture
description: Registrar un hallazgo del dominio en la base de conocimiento en el mismo commit, con fecha y método, y llevar el registro de reglas de negocio. Úsala cuando descubras algo sobre servidores, bases, tablas, procedimientos o procesos, cuando el usuario diga "documenta esto", "anótalo para no investigarlo otra vez", "esa regla de negocio es así", o antes de investigar algo que quizá ya se investigó. NO la uses para incidentes de infraestructura ya diagnosticados (incident-capture) ni para cambios entregados (CHANGELOG).
---

# Capturar conocimiento donde se vuelve a leer

Un hallazgo que solo queda en el chat se reinvestiga. En un caso real, la misma tabla y el mismo estado de
cifrado de unos procedimientos se investigaron dos veces por no registrarlos.

## Antes de investigar

Busca primero en la base de conocimiento (topología, diccionario de tablas, procedimientos, registro de
hallazgos, glosario). Si ya está, úsalo y cita su fecha. Si la fecha es vieja o el entorno de origen
difiere, verifícalo de nuevo y anota la diferencia.

## Qué se registra, y dónde

Todo hallazgo sobre servidores, bases, tablas, procedimientos o procesos del dominio, en el **mismo commit**
que el cambio que lo motivó o, si fue una investigación, en un commit propio al cerrarla. Sin eso la tarea
no está cerrada.

| Hallazgo | Destino |
|---|---|
| Topología, instancias, conexiones | documento de infraestructura de la base |
| Tabla o procedimiento | diccionario o documento por tema |
| Algo sorprendente o que contradice lo asumido | registro de hallazgos con id ascendente |
| Término del negocio | glosario |
| Regla de negocio confirmada | registro de reglas (abajo) |
| Hecho estable de un módulo (columnas que usa, ubicación de archivos) | sección del módulo en la referencia técnica |

En la referencia técnica deja «lo que la app usa hoy», nunca un volcado del esquema (se desactualiza).

## Cada dato lleva fecha y método

- **Fecha** de verificación y **método** (consulta, lectura de código, prueba, respuesta del dueño).
- **De qué instancia** se leyó (desarrollo y producción pueden diferir).
- Lo no confirmado con el negocio se marca como interpretación o `[I]`, nunca como hecho.
- Un documento publicado no se reescribe: añade «Actualización <fecha>». Si corriges un hallazgo propio,
  dilo («corrige el hallazgo N») y explica cómo se descubrió el error.
- Banner `HISTÓRICO` con fecha para los documentos que dejaron de ser vigentes.
- No mantengas a mano listas volátiles (migraciones, conteos de pruebas): apunta al comando que da el dato.

## Registro de reglas de negocio

Una regla deducida del código o de una hoja legada **no** es verdad hasta que el negocio la confirma.

1. Redáctala en una línea con su alcance (tipo, operación, cliente) y **pregunta si la entendiste bien**.
2. Si no conoces una regla, pregunta; no completes con suposiciones ni la des por completa porque viene de
   una macro.
3. Confirmada: regístrala con `ID | regla | alcance | quién confirmó (fecha) | dónde en el código | estado`.
4. Estados: `confirmada`, `por confirmar`, `difiere del código`, `sin implementar`.
5. Si difiere del código, no cambies el código sin un work item. La regla manda, pero el cambio de
   comportamiento necesita trazabilidad.
6. Una regla que **clasifica datos reales** (qué claves cuentan, qué es «activo») se confirma mostrando la
   lista de valores existentes y cuántas filas tiene cada uno, y vive en **una sola función**.
7. Las preguntas abiertas llevan su propio id y, al cerrarse, apuntan a la regla que originaron.
8. Si la persona debe poder corregir el dato, se guarda en columna propia; la contradicción con el origen se
   marca «por corregir» en vez de pisar la corrección.

## Peso de las fuentes

Declara de antemano qué fuente manda por tipo de dato (por ejemplo, el sistema maestro sobre el local en
unidades y clasificación). Al tocar una tabla externa, nombres y nulabilidad salen del catálogo real del
motor, no de la memoria.

## Cuándo un hallazgo merece documento propio

Causa y evidencia propias, una decisión que otra sesión podría rehacer, o un procedimiento repetible. Los
casos individuales quedan en su diagnóstico y se resumen en el documento del tema. Añádelo al índice en el
mismo commit y, si dos ramas toman el mismo número, renumera y deja nota.

## Checklist

- [ ] Busqué en la base antes de investigar.
- [ ] El hallazgo quedó en el mismo commit, con fecha, método e instancia de origen.
- [ ] Lo no confirmado está marcado como interpretación.
- [ ] Reglas de negocio: confirmadas con la persona y registradas con quién y cuándo.
- [ ] El índice y las referencias cruzadas se actualizaron (`validate-knowledge-base`).

## Relacionado

- `docs/04_workflows/knowledge-base-operations.md`
- `docs/02_governance_templates/business-rules-registry-template.md` y `docs/02_governance_templates/ai-knowledge-base-template.md`
- `docs/03_architecture_patterns/ai-knowledge-base-verification.md`
- `scripts/validate-knowledge-base.sh`
- `skills/incident-capture/SKILL.md` y `skills/doc-drift-check/SKILL.md`
