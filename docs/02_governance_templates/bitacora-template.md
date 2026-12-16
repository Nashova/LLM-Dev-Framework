# Plantilla: Bitácora de estado (con fecha de corte)

**Cuándo usarla:** cuando el estado del proyecto (qué se hizo, qué se decidió, qué está abierto, qué hay en cada ambiente) cambia más rápido de lo que alguien puede recordarlo y el chat no es un archivo fiable. La bitácora sustituye a la memoria de la conversación.
**Quién la llena:** quien lidera el periodo o la sesión de IA que cierra el periodo; la revisa el dueño del producto.

No es un changelog: el [changelog](changelog-template.md) registra *qué cambió en el producto*; la bitácora registra *estado, decisiones y pendientes*. Se usa junto con el [handoff de sesión](session-handoff-template.md) y el [registro de decisiones](decision-log-template.md). Ver [continuidad de sesiones](../00_philosophy/session-continuity.md).

**Convención:** hay **una** bitácora vigente por periodo; el archivo de entrada del proyecto dice cuál es. Las anteriores quedan con un banner `HISTÓRICO` y la fecha de su triaje, y solo se tocan cuando uno de sus pendientes cambia de estado.

---

## Esqueleto

```markdown
> HISTÓRICO desde [AAAA-MM-DD]: ver [bitácora vigente]   <!-- solo en bitácoras anteriores -->

# Bitácora [periodo]

**Periodo:** [desde - hasta]   **Fecha de corte:** [AAAA-MM-DD]   **Mantiene:** [rol]
**Regla de precedencia:** si algo contradice al código o al sistema, manda el código.
```

### 1. Resumen en 10 líneas
<!-- Lo esencial del periodo. Quien solo lea esto debe poder continuar. -->

### 2. Qué cambió desde la bitácora anterior
| Elemento | Antes | Ahora |
|---|---|---|
| [pendiente heredado N] | abierto | cerrado ([fecha], [hecho]) / abierto / reemplazado por [N] |
| [estado de ambiente] | [valor] | [valor] |

### 3. Cronología
| Fecha | Hecho | Enlace |
|---|---|---|
| [AAAA-MM-DD] | [hecho] | [PR / commit / documento] |

Si hay entregas por oleadas, agrega la lista de **cambios visibles al usuario**.

### 4. Decisiones tomadas que no se vuelven a discutir
Con quién las tomó y cuándo; el alcance exacto está en el [registro de decisiones](decision-log-template.md).

### 5. Estado de producción contra pruebas, por repositorio
Medido por **diferencia de árbol** (contenido), no por conteo de commits ni por mensajes.

| Repositorio | Rama origen -> destino | Commits exclusivos | Migraciones pendientes | Cómo se midió |
|---|---|---|---|---|
| [repo] | [staging -> main] | [N] | [lista / ninguna] | [comando] |

### 6. Auditoría de proceso
Desviaciones del flujo: PR con el tipo de work item equivocado, ramas locales viejas, ramas que difieren sin razón.

### 7. Arreglo diferido
Qué se sabe roto y por qué se difirió, con su work item o «sin work item todavía».

### 8. Estado de los repositorios
Incluye los **archivos excluidos a propósito** del control de versiones (qué son y por qué).

### 9. Tropiezos conocidos
Errores ya cometidos por el equipo o el asistente en el periodo, con la regla que nació.

### 10. Inconsistencias entre sistemas
| Dónde | Qué no coincide | Quién lo corrige |
|---|---|---|
| [gestor vs repositorio] | [detalle] | [persona] |

### 11. Pendientes por persona
| Pendiente | Quién | De qué depende | Fecha | Estado |
|---|---|---|---|---|
| [pendiente] | [dueño / infraestructura / negocio / otra sesión] | [bloqueo] | [fecha] | [abierto / ~~cerrado: hecho el fecha~~] |

Una tabla de resolución acordada con el responsable (`pendiente | resolución | quién`) sustituye a la lista cuando hay varios. Las preguntas a un tercero se escriben como lista numerada autosuficiente (qué, cuándo, qué registro, qué prueba, qué ajuste se propone).

### 12. Abierto al corte
Lista de lo que queda vivo, incluidos los «pendientes sin work item todavía».

### 13. Lecciones del periodo
Numeradas y agrupadas por tema.

### 14. Qué sigue
Las 3-5 acciones siguientes, con responsable.

---

## Reglas de llenado

1. **Toda cifra de estado se reproduce con un comando listado en la propia bitácora**; si no se puede reproducir, no entra.
2. Cada afirmación de estado lleva fecha («al [AAAA-MM-DD]»). Una afirmación sin fecha caduca sin avisar.
3. No reescribas: agrega una sección «Actualización [fecha]» y, si corriges un dato previo, di qué estaba mal y cómo lo viste.
4. Al abrir una bitácora nueva, revisa el estado de **cada** pendiente heredado y márcalo cerrado, abierto o reemplazado.
5. Ten un hecho por fila; evita párrafos narrativos que obliguen a releer el chat.
6. Errores típicos: medir producción contra pruebas por número de commits; copiar el estado de la bitácora anterior sin verificarlo; dejar pendientes sin dueño; mezclar decisiones con propuestas (marca «por confirmar» lo no decidido).
