# Patrón: linter de reglas de diseño con línea base (ratchet)

Aplica a cualquier proyecto que ya tiene código y quiere imponer reglas decididas (de diseño, de seguridad, de estilo) sin bloquear a nadie el primer día. El linter congela la deuda existente en una línea base y solo bloquea las violaciones nuevas. El framework incluye la implementación en `scripts/ratchet.py`; este documento explica el mecanismo, sus límites y cuándo tocar la línea base.

## El problema

Documentar una regla («los modales van en un portal», «las rutas del cliente HTTP llevan el prefijo del API») no la hace cumplir. Las sesiones nuevas de un LLM, y las personas que llegan después, no recuerdan lo que leyeron 40 turnos atrás. En un caso real un módulo se reescribió cuatro veces en dos días por reglas que ya estaban escritas en una guía que nadie leyó a tiempo. El remedio fue que una herramienta las verificara, no escribir más documentación.

El segundo problema aparece al introducir el linter: el código existente ya viola las reglas. Si el linter falla por todo, nadie puede tocar un archivo viejo sin arreglar antes cien líneas ajenas, y la herramienta se desactiva a las dos semanas.

## El patrón: ratchet

Un ratchet es un trinquete: solo gira en un sentido.

1. Se congela la deuda actual en un archivo de línea base: por regla y por archivo, cuántas violaciones existen hoy.
2. El linter falla únicamente si aparece una violación nueva: un archivo o una regla no registrados, o una cuenta mayor a la congelada.
3. Bajar la cuenta nunca falla. La línea base solo puede bajar, y lo hace deliberadamente.
4. Cuando la deuda llega a cero, el archivo de línea base queda vacío y el linter es un linter normal.

## Motor de reglas

Las reglas viven en un JSON, no en el código del script, para que agregar una sea editar un archivo:

```json
{"rules": [
  {"id": "D01", "description": "Sin colores hexadecimales fijos", "severity": "error",
   "include": ["src/**/*.css", "src/**/*.jsx"], "exclude": ["src/theme/**"],
   "pattern": "#[0-9a-fA-F]{6}\\b", "flags": "i"}
]}
```

- `include` y `exclude` son globs con `**` sobre rutas relativas a la raíz del repo.
- `pattern` es una expresión regular evaluada línea por línea; `flags` admite `i`, `m` y `s`.
- `severity: "error"` bloquea (exit 1); `severity: "warn"` solo informa. Las heurísticas con falsos positivos posibles empiezan como `warn`.
- Cada regla apunta a su post-mortem en la descripción. El mensaje de fallo debe decir «corrige el código, no el linter».

## Formato de la línea base

```json
{"version": 1, "counts": {"D01": {"src/pages/Report.jsx": 3}, "D07": {"src/pages/Admin.jsx": 1}}}
```

La clave es regla más archivo; el valor es la cantidad de violaciones congeladas. Solo se cuentan las reglas con severidad `error`.

## Uso

```
python scripts/ratchet.py --rules ratchet-rules.json --baseline ratchet-baseline.json [rutas...]
```

| Opción | Efecto |
|---|---|
| `--freeze` | Escribe la línea base con el conteo actual. Exige un escaneo completo (sin rutas ni `--changed-only`). Es la adopción inicial. |
| `--update-baseline` | Baja la línea base a lo ya corregido. Nunca sube. |
| `--changed-only <rama>` | Revisa solo los archivos cambiados respecto a esa rama (diff más archivos sin seguimiento). Es la variante rápida del pre-commit y de CI. |
| `--no-baseline` | Ignora la línea base y muestra toda la deuda real (auditoría). |
| `--show-baseline` | Resume la deuda congelada por regla. |
| `--quiet` | Imprime solo las violaciones nuevas y el resumen final. |

Salida: 0 si no hay violaciones nuevas de severidad error; 1 si las hay; 2 si el uso es incorrecto.

## Cómo congelar la deuda y cómo pagarla

1. Escribe las reglas y corre `--no-baseline` para ver la deuda real. Revisa cada regla con falsos positivos antes de dejarla como `error`.
2. Corre `--freeze` y versiona la línea base en el mismo commit que introduce el linter.
3. Al limpiar un archivo viejo, corre sin opciones: el linter avisa «mejoras detectadas». Corre `--update-baseline` en el mismo commit para que el trinquete avance.
4. Si el código preexistente se limpia de una vez (en un caso real, 70 violaciones en 20 archivos se corrigieron al día siguiente), la línea base queda en cero y el mecanismo queda disponible para importar código ajeno o reactivar archivos viejos.

## Límites conocidos (declararlos a quien use el linter)

- **Cuenta por archivo y regla, no por línea.** Si en un archivo corriges una violación preexistente y agregas otra igual, la cuenta no cambia y pasa sin aviso. Mitigación posible: guardar con cada conteo un hash de la línea ofensora.
- **Renombrar o mover un archivo cambia la clave.** Sus violaciones congeladas pasan a ser nuevas y bloquean. Al mover un archivo, actualiza la línea base en el mismo commit (con una decisión explícita, ver abajo).
- **El trinquete no aprieta solo.** Si bajas la cuenta y nadie corre `--update-baseline`, el hueco queda disponible para reintroducir violaciones sin que el linter lo note.
- **Un regex no es un parser.** Las ventanas de una a tres líneas dan falsos negativos con marcado multilínea y falsos positivos ocasionales. Por eso las heurísticas dudosas son `warn`, y los `warn` nunca entran a la línea base.
- **Los comentarios disparan reglas.** Un comentario que explica la regla citando el valor prohibido es una violación para un regex. Quita los comentarios antes de evaluar, o excluye la línea con un patrón.
- **Un chequeo que se salta en silencio es un chequeo ausente.** Si una regla depende de una herramienta que puede faltar, el linter debe imprimir «saltado: falta X».

## Cuándo se actualiza la línea base y quién lo autoriza

- **A la baja (`--update-baseline`):** cualquier persona o sesión, en el commit que corrige las violaciones.
- **Al alza o `--freeze` después de la adopción inicial:** nunca para silenciar un hallazgo nuevo. Solo con una decisión explícita del responsable del producto (por ejemplo, importar código externo con deuda propia), anotada en el commit con el motivo. Si un LLM propone subir la línea base para que pase su cambio, es una señal para corregir el cambio.

## Integración

- **Pre-commit / safety-check:** el linter corre dentro del chequeo previo al commit, con `--changed-only <rama base>` para que cueste segundos. Los avisos de `warn` se imprimen sin bloquear.
- **Cada incidente repetido se vuelve un chequeo.** Una regla documentada que se repitió dos días después (un identificador de migración de 33 caracteres contra un límite de 32) solo dejó de ocurrir cuando el pre-commit la verificó. Principio: documentar no basta cuando el error se repite; conviértelo en chequeo mecánico.
- **Auditoría estática por stack:** el mismo motor sirve a otros lenguajes. Para una SPA con una librería de componentes en migración, las reglas buscan etiquetas y clases heredadas de la versión anterior, selectores de estilo muertos, antipatrones de pruebas (reinicio del módulo de pruebas, mocks de store sin restaurar selectores) y errores de configuración de build o de pipeline. Corre en segundos y evita ciclos de PR que solo fallaban en el servidor de integración.

## Las 12 clases de reglas de diseño del caso real

Cada una nació de un bug ya cometido. Detalle y ejemplos en [ui-design-rules-as-code.md](ui-design-rules-as-code.md).

1. Color hexadecimal dentro de una utilidad de estilo (error).
2. Token de tema inexistente que no falla el build (error).
3. Blanco translúcido sin contraparte de tema oscuro (error).
4. Negro translúcido sin contraparte (aviso; se excluye el velo de modales).
5. Título con gradiente de texto, estilo revertido por decisión (error).
6. Altura fija calculada contra el viewport en el contenedor raíz (error).
7. Elemento de posición fija sin portal en un módulo ruteado (error).
8. Encabezado de tabla sin alineación explícita (error).
9. Encabezado de tabla fijo con fondo translúcido (error).
10. Llamada del cliente HTTP sin el prefijo del API (error).
11. Padding en el contenedor raíz de una pantalla (aviso).
12. Pantalla con estado de carga y spinner pero sin skeleton (aviso).

## Ejemplo real (caso A)

Al escribir el linter, el código existente traía 70 violaciones en 20 archivos. Bloquearlas todas habría impedido tocar cualquier archivo; ignorarlas habría dejado entrar más. Se congelaron, y como cada hallazgo apuntaba a un post-mortem concreto, la limpieza completa tomó un día. Desde entonces la línea base está vacía y cada regla nueva decidida con el dueño del producto se agrega como una entrada del JSON en el mismo commit que la decisión.

## Checklist corto

- [ ] ¿Cada regla corresponde a un bug ya ocurrido y enlaza a su post-mortem?
- [ ] ¿Las heurísticas con falsos positivos están como `warn`?
- [ ] ¿La línea base se generó con `--freeze` y se versionó con el linter?
- [ ] ¿Quien baja la deuda corre `--update-baseline` en el mismo commit?
- [ ] ¿Nadie sube la línea base para que pase un cambio nuevo?
- [ ] ¿Los renombres de archivos actualizan la línea base de forma explícita?
- [ ] ¿El linter corre en el pre-commit con `--changed-only <rama base>`?
