# Patrón: independencia de módulos, mapeo 3D y las tres reglas que gobiernan todo

Aplica a aplicaciones modulares (un panel con decenas de pantallas) construidas por varias sesiones de LLM o varias personas en paralelo. Reúne cuatro reglas de método: módulos autónomos con interfaces estables, documentación con mapeo pantalla-endpoint-tabla, sincronizar con el remoto antes de cambiar nada, y convertir lo repetido en script. Cierra con las tres reglas que resumen el resto.

## Independencia de módulos e interfaces estables

Cada módulo es autónomo: tiene su propia carpeta en modelos, schemas, servicios, API y pruebas, y en el frontend su carpeta y su cliente de API.

- Un módulo puede **consumir** servicios compartidos, nunca modificarlos. Si falta funcionalidad compartida, crea un servicio compartido nuevo y documéntalo (ver [protected-files-protocol.md](protected-files-protocol.md)).
- Un módulo puede interconectarse con otro por la API HTTP, nunca importando los servicios internos del otro.
- Los endpoints y los schemas de respuesta son contratos: no los renombres ni los reestructures tras el despliegue sin coordinar con el frontend. Los campos nuevos son siempre opcionales.
- No-regresión: nunca elimines imports ni registros ajenos, y corre la suite completa tras cualquier cambio.
- Al reemplazar un módulo, borra el código viejo (servicio, schemas, componentes) en el mismo commit, después de un `grep` que confirme que nada lo importa. Dejarlo «por si acaso» deja helpers con defectos ya corregidos en el módulo nuevo.

Por qué: con varias sesiones trabajando sin coordinación en tiempo real, cada módulo que toca archivos de otro es una fuente de conflictos de merge y de regresiones que nadie ve. El registro central de [zero-routing-frontend.md](zero-routing-frontend.md) es la misma idea aplicada al enrutador.

## Mapeo 3D: pantalla, endpoint, tabla

Todo proceso documentado se expresa en tres dimensiones:

> Se ve en [Pantalla X] → se procesa en [Endpoint Y] → se guarda en [Tabla Z].

Un proceso que no tiene ese mapeo no está entendido, y un código sin documentación es deuda. Esto sirve a quien depura («esta pantalla muestra un valor raro, ¿de qué tabla sale?») y a un LLM que llega en frío. Conviene que cada fila del mapeo cite archivo y línea, y que se valide con un script (ver [ai-knowledge-base-verification.md](ai-knowledge-base-verification.md)).

Complemento: organiza la documentación en cuatro familias (análisis de negocio, arquitectura técnica, reglas y gobernanza, hoja de ruta y deuda) y asigna a la sesión de LLM el perfil de un equipo completo: arquitecto, analista de negocio, diseñador de UX y desarrollador senior.

## Sincronizar con el remoto antes de cambiar nada

Varios agentes y personas trabajan a la vez sobre el mismo repositorio y el mismo servicio. Empezar sobre una rama desactualizada produce:

- Conflictos de merge.
- Cadena de migraciones con cabezas múltiples (dos ramas crean una migración desde el mismo padre).
- Pérdida del trabajo ajeno, cuando un despliegue local sincroniza con borrado sobre el servidor.

Regla: actualiza la rama (`git pull`) **antes** de modificar código, crear migraciones o iniciar un flujo nuevo. Criterio verificable: `git status -sb` sin «behind». Si ya hay conflictos por haberlo omitido, fusiona ambas partes a mano sin destruir lo ajeno. El script de envío puede hacer `fetch` y comparar con el remoto como primer paso.

Al cambiar de contexto con un trabajo abierto: detecta la rama actual, pregunta explícitamente si el trabajo anterior terminó, y si no, guarda o commitea lo pendiente antes de cambiar de rama. Nunca trabajes en la rama principal en cambios estructurales.

## Cuándo convertir algo en script

Regla de la tercera vez: si vas a hacer lo mismo una tercera vez y es determinista, hazlo script. Si un LLM tiene que regenerar más de unas 10 líneas de shell para una tarea repetible, esas líneas son un archivo versionado.

| Necesidad repetida | Se reemplaza por |
|---|---|
| Estado del servidor (varias llamadas SSH) | un script de estado |
| Pre-commit completo (sintaxis, linter, avisos) | un safety-check |
| Pruebas con entorno virtual, variables y limpieza de BD | un wrapper de pruebas |
| Commit más despliegue más push (8-10 pasos) | un script de envío |
| Verificación posterior al despliegue (25 líneas de heredoc) | un script de verificación de solo lectura |

Lo que un script verifica cuesta cero tokens. Fundamento: [why-scripts-not-instructions.md](../00_philosophy/why-scripts-not-instructions.md).

## Las tres reglas que gobiernan todo

Resumen ejecutivo para un LLM; cada una cuesta menos que descubrirla:

1. **Corre los scripts, no adivines.** Todo lo que un script verifica no gasta tu atención ni tus tokens.
2. **Copia del archivo de referencia viva, no de tu memoria.** Las clases de estilo que «suenan bien» fallan en silencio (ver [ui-design-rules-as-code.md](ui-design-rules-as-code.md)).
3. **La verdad está en el sistema corriendo, no en el documento de diseño.** Nombres de columna, nulabilidad y conteos se consultan a la base real (ver [verify-external-assumptions.md](verify-external-assumptions.md)).

Origen: un módulo se rehízo cuatro veces en 48 horas por errores ya documentados en otro archivo que nadie leyó a tiempo. El remedio fue concentrar las reglas en un playbook y automatizar la mayoría en un linter ([ratchet-linter-baseline.md](ratchet-linter-baseline.md)).

## Cuando algo no está decidido

Orden de decisión: (1) busca el precedente más reciente (el historial del módulo más parecido, una pantalla de referencia) y no inventes una convención nueva en silencio; (2) si la decisión es de negocio (qué columna manda, qué ve un rol, qué valor por omisión aplica), pregunta, porque los datos no siempre implican la respuesta; (3) si es una decisión técnica con un default sensato, tómala, documéntala en el mismo commit y, si es verificable, conviértela en regla del linter.

## Ejemplo real (caso A)

Un módulo de administración de clientes era el modelo del equipo: cada decisión de diseño que se cerraba tenía fecha, motivo y, cuando era verificable, una regla de linter. Una sesión nueva que reinvestigaba «cómo se registra un módulo» costaba decenas de miles de tokens; se escribió una vez la receta en el playbook y desde entonces costó una lectura acotada.

## Checklist corto

- [ ] ¿Actualicé la rama antes de empezar y no hay «behind»?
- [ ] ¿Mi módulo solo consume servicios compartidos y se comunica con otros por API?
- [ ] ¿Los campos nuevos de respuesta son opcionales y no renombré ningún contrato?
- [ ] ¿Cada proceso nuevo documentado dice pantalla, endpoint y tabla?
- [ ] ¿Reemplacé un módulo y borré el viejo tras un `grep`?
- [ ] ¿Lo que repetí tres veces ya es un script?
