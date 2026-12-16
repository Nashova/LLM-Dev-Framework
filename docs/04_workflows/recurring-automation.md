# Flujo: automatizar lo recurrente (y lo que no se automatiza)

Criterio para decidir qué actividad se convierte en script o tarea programada, cuál se queda manual a propósito, y las salvaguardas mínimas de las automatizaciones que ya existen: tareas programadas con efectos, aislamiento de la suite de pruebas y scripts de Windows.

## Propósito

Ahorrar llamadas de herramienta, tokens y errores en lo mecánico y repetido, sin quitar los puntos de control que existen por una razón. Este documento aplica el principio de [why-scripts-not-instructions.md](../00_philosophy/why-scripts-not-instructions.md) con criterios numéricos y con la lista de lo que no se automatiza.

## Cuándo aplica

- Una actividad se repitió por tercera vez en una sesión o entre sesiones.
- Se va a programar una tarea que corre sola (cron, scheduler interno).
- Se escribe o modifica un script de Windows, o un fixture de pruebas.

## Precondiciones

- La actividad es **determinista**: mismo input, mismo resultado, sin juicio humano en medio.
- Se sabe qué paso hoy es manual y cuánto cuesta (llamadas de herramienta, tokens, minutos).

## Pasos

### 1. Decidir si automatizar

Regla de la tercera vez: si vas a hacer lo mismo una tercera vez y es determinista, hazlo script. Si un LLM tiene que regenerar más de unas diez líneas de shell para una tarea repetible, esas líneas son un archivo versionado. Un caso real: armar el documento de un baseline costaba entre 6 y 10 llamadas de herramienta y se repitió 9 veces en una sesión; pasó a ser un comando.

Tabla de apoyo, una fila por necesidad:

| Necesidad | Qué sustituye |
|---|---|
| Estado del servidor | Media docena de llamadas SSH sueltas |
| Pre-commit completo | Revisar a mano sintaxis, fines de línea y reglas de diseño |
| Ejecutar tests | Resolver el entorno virtual, dos variables de entorno y limpiar la base |
| Commit, despliegue y push | Ocho a diez pasos encadenados |
| Verificación posterior al despliegue | Unas veinticinco líneas de heredoc y peticiones HTTP |
| Baseline | Seis a diez llamadas de herramienta |

### 2. Qué NO automatizar

Cada decisión de «no» lleva su porqué:

| Actividad | Por qué se queda manual |
|---|---|
| Fusionar a la rama compartida | Es una acción deliberada y poco frecuente que **debe** pedir confirmación; automatizarla elimina el punto de control |
| Verificar cabeceras de seguridad | Un script confirma que la cabecera está, no que la política sea correcta; el riesgo real lo ve un recorrido con navegador |
| Helpers compartidos de migraciones | Se extraen en la **próxima** migración, no antes: abstracción prematura con tres usos |
| Monitor de deriva del árbol de trabajo | Solo si ocurre una segunda vez |
| El porqué de un cambio y la verificación funcional | Requieren juicio y un navegador |

### 3. Tareas programadas con efectos: nacen inactivas

- Una tarea nueva se crea **inactiva**.
- La primera corrida real la hace el dueño, no el asistente.
- Flujo de activación: simular, revisar el resultado, «ejecutar ahora» una vez, revisar el historial y solo entonces activar el horario.
- Las que escriben en carpetas compartidas parten con un tope bajo de archivos por corrida y un registro de cada movimiento para poder deshacer a mano. Ver [scheduled-tasks-with-side-effects.md](../03_architecture_patterns/scheduled-tasks-with-side-effects.md).
- Cuando una tarea se ejecuta también desde un botón, reutiliza el mismo camino de escritura; no se añade otro.

### 4. Guard anti-leak de overrides en la suite

Caso real: un archivo de tests asignaba un override de dependencias a nivel de módulo sin limpiarlo. Contaminó toda la sesión de pytest, rompió más de cuarenta tests de otros archivos y enmascaró un bug de producción (un atributo que no existe en el modelo). Pasó desapercibido porque nunca se corría la suite **completa** tras agregar ese archivo.

Reglas:

- Un fixture `autouse=True` en `conftest` compara los overrides antes y después de cada test y falla con un mensaje explícito si algo quedó sucio.
- Los overrides solo se asignan dentro de una fixture con `yield`.
- Ante un cambio de tests, se corre la suite completa, no solo el archivo tocado.
- Nunca se muta un cliente de pruebas compartido con cabeceras de autenticación: se crea uno nuevo por variante autenticada.

Detalle en [test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md).

### 5. Parser de PowerShell 5.1 y caracteres tipográficos

Un guion largo en un `.ps1` sin BOM se lee como Windows-1252 y produce una comilla tipográfica que el parser toma como delimitador de cadena; los errores apuntan a líneas sin relación. Los acentos del español normal no causan el problema.

- Los `.ps1` con caracteres no ASCII se guardan con BOM.
- Los que no llevan BOM son ASCII puro.
- Se documenta en la guía del script bajo «cosas que históricamente nos rompieron».

Ver [encoding-and-text-hygiene.md](../03_architecture_patterns/encoding-and-text-hygiene.md) y [windows-shell-pitfalls.md](../03_architecture_patterns/windows-shell-pitfalls.md).

### 6. Matriz de permisos grande: casos parametrizados, pero cuando exista el diseño

Si el diseño de permisos (rol por módulo por función) produce una matriz grande, un generador `pytest.mark.parametrize` sobre la matriz es más barato que tests individuales. Reutiliza los helpers existentes (crear usuario con rol, asegurar módulos) en lugar de reinventarlos. No se construye nada antes de tener el diseño real.

### 7. Documentación viva: avisos y listas volátiles

- El pre-commit **avisa** (no bloquea) cuando se tocan modelos, servicios o permisos sin tocar ninguna documentación viva. Bloquear en avisos de documentación genera falsos positivos y entrena a ignorarlos: se mantiene la lista de «documentación viva» al día y el aviso no se ignora sin pensarlo.
- Las listas que cambian cada semana (migraciones, conteo de tests) **no se mantienen a mano**: el documento apunta al comando que da el dato real (por ejemplo, el historial de git del directorio de migraciones). Un número copiado envejece en días.
- Todo hallazgo del dominio se registra en la base de conocimiento en el mismo commit; ver [knowledge-base-operations.md](./knowledge-base-operations.md).

### 8. Revisar el resultado de la automatización

Cada vez que se cierra un plan grande de endurecimiento, se revisa qué se hizo a mano repetidamente y se clasifica: ya automatizado, automatizado hoy, identificado pero no automatizado (con su porqué). Esa tabla evita reabrir la misma discusión.

## Verificación

- La automatización tiene una sola responsabilidad y una salida mínima.
- Un código de salida documentado permite encadenarla.
- Una tarea programada nueva figura como inactiva en su historial.
- La suite completa pasa con el guard activo.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Automatizar el merge a la rama compartida | Se pierde el punto de control |
| Abstraer con dos usos | Helper que no encaja con el tercero |
| Activar la tarea y probarla «en producción» | Efectos reales sin revisión |
| Override a nivel de módulo en tests | Fallos en archivos no relacionados |
| Probar solo el archivo tocado | La contaminación no se ve |
| Guion largo en `.ps1` sin BOM | Errores de parser lejos de la causa |

## Checklist

- [ ] La actividad es determinista y se repitió tres veces.
- [ ] Revisé la lista de lo que no se automatiza.
- [ ] La tarea programada nace inactiva y la primera corrida la hace el dueño.
- [ ] Hay tope y registro de movimientos si escribe en recursos compartidos.
- [ ] El guard de overrides está activo y corrí la suite completa.
- [ ] Los `.ps1` nuevos son ASCII o llevan BOM.

## Relacionado

- [why-scripts-not-instructions.md](../00_philosophy/why-scripts-not-instructions.md), [token-economy-and-context.md](../00_philosophy/token-economy-and-context.md).
- [scheduled-tasks-with-side-effects.md](../03_architecture_patterns/scheduled-tasks-with-side-effects.md), [test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md), [windows-shell-pitfalls.md](../03_architecture_patterns/windows-shell-pitfalls.md), [ratchet-linter-baseline.md](../03_architecture_patterns/ratchet-linter-baseline.md).
- [backup-baseline-rollback.md](./backup-baseline-rollback.md), [new-module-playbook.md](./new-module-playbook.md).
