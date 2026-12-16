# Patrón: entorno de desarrollo local reproducible

Aplica a equipos donde cada persona (y cada sesión de un asistente de IA) debe poder levantar el proyecto en una máquina nueva o en un worktree nuevo sin pasos tácitos. Un entorno que «funciona en mi equipo» pero que nadie puede recrear se descubre en el peor momento: una reinstalación, una persona nueva, un worktree sin archivos locales. Las trampas de recursos están en `limited-machine-discipline.md`; las de Windows, en `windows-shell-pitfalls.md`; el entorno de pruebas con autenticación simulada, en `dev-only-mock-auth.md`; el arranque de un integrante nuevo, en `../04_workflows/onboarding-new-developer.md`.

## 1. Un script de arranque que solo dice «todo listo» si no queda nada pendiente

Un script de preparación de máquina nueva verifica, en orden: herramientas (git, ssh, docker), la prueba de la llave SSH (en algunos proveedores, el mensaje «Shell access is not supported» significa que la llave es válida), la validez del token del proveedor y la visibilidad de los repositorios, clona los que faltan, corre la verificación de sincronización de repos y fija la identidad de git. **Imprime «todo listo» únicamente cuando no queda nada pendiente.** Una versión anterior decía «listo» con pendientes; es la clase de mentira que hace que la gente deje de leer el resultado.

Activa los hooks de git en cada clon (`git config core.hooksPath .githooks`): git no versiona esa configuración, así que sin el paso un clon o worktree nuevo pasa sin hooks. El script comprueba que los hooks existan y estén en LF; un prompt de arranque verifica `git config --get core.hooksPath`.

## 2. Validación del entorno con código de salida

Un script de validación revisa herramientas instaladas, SSH, token y puertos, y termina con exit 0 (todo bien) o 1 (algo falta), de modo que se pueda encadenar. Un script de sincronización de repos informa estados explícitos (falta, origen distinto, detached, divergido, atrasado, adelantado, OK, rama de trabajo) y **nunca** hace push, merge, rebase ni reset: imprime los comandos sugeridos.

Antes de editar en un worktree, confirma la raíz (`git rev-parse --show-toplevel`) y que las rutas de edición salen de ese directorio. Una sesión editó la copia principal con rutas absolutas y el parche resultó obsoleto porque el worktree estaba cientos de commits atrás (`multi-repo-orchestrator.md`).

## 3. Restaurar un volcado local saneado

- Los volcados crudos de una base **nunca** se versionan.
- Un saneador limpia los parámetros sensibles de las URLs prefirmadas (clave de acceso, firma, token) antes de guardar un volcado, y después se verifica que no quede el patrón de la clave.
- Un script de restauración carga el volcado saneado en la base local.
- Tampoco se versionan los archivos de ayuda locales (autenticación simulada, Compose local, certificado corporativo; este último por `corporate-network-pitfalls.md`).
- Perfila en local con una copia de la base de desarrollo; nunca arranques procesos extra dentro de contenedores compartidos.

## 4. Archivos locales no versionados de un worktree

Los archivos ignorados por git (Compose local, Dockerfile local, mock de autenticación, secretos locales, `.env`, entorno virtual) **no viajan** a un worktree. Cópialos desde el checkout principal; si un script de pruebas busca el `.env`, hace que lo copie del clon principal o siembre uno mínimo para desarrollo. Resuelve el entorno virtual subiendo hasta el clon principal cuando estés en un worktree. La ausencia del archivo de secretos en un clon nuevo debe fallar al arrancar con un error explícito (`secrets-management.md`).

## 5. Preparar solo lo propio cuando otra sesión dejó cambios

En un repositorio compartido con cambios sin commitear de otra sesión, no hagas `git add` del archivo entero ni `git add -A`: agrega solo tus archivos por nombre. Cuando el mismo archivo tiene tus cambios y los de otra sesión, prepara únicamente lo tuyo en el índice (`git update-index --cacheinfo` con un blob que parte de HEAD más tu cambio) en vez de agregar el archivo completo.

## 6. Migraciones locales que ensucian el esquema versionado

Correr una migración local puede regenerar el archivo de esquema versionado (o modificar una base binaria rastreada). Antes de commitear, restáuralo y revisa `git status`. El detalle de por qué un override de URL de la herramienta de migraciones no te protege está en `migration-chain-hygiene.md`.

## 7. Entorno de pruebas apuntando a un servidor compartido

- Si el entorno de pruebas apunta a un servidor compartido con datos reales, los comandos destructivos de esquema (`drop`, `reset`, `setup`, `seed`) quedan **prohibidos**.
- Algunas clases abren conexiones propias a mitad de una prueba; esos pools no participan de las transacciones de las fixtures, así que lo que escriben **se commitea**. Úsalo solo para los specs afectados y con el riesgo aceptado por el responsable.
- Un wrapper de pruebas fija el entorno por ti: entorno de desarrollo (con el modo producción, la cookie `Secure` rompe los tests de login) y motor embebido para el backend, limpia la base de pruebas antes y después y propaga el código de salida real. No fijes esas variables a mano. Cuando un servidor compartido de pruebas es inevitable, escribe qué se puede y qué no (`../04_workflows/test-data-and-environments.md`) y sustituye las tareas destructivas por verificaciones de solo lectura (`scheduled-tasks-with-side-effects.md`).

## 8. La suite en contenedores y su costo

- La primera construcción de la imagen de pruebas del backend tarda 15 a 25 minutos, el primer arranque de la suite unos 3 minutos y la aplicación 30 a 40 segundos. Planea una prueba por archivo, no la suite completa, durante el desarrollo; la suite completa corre antes de entregar.
- Ofrece un modo de bajos recursos (2 CPU y 3 GB) y una bandera para omitir los componentes del sistema externo en los specs que no los tocan.
- En proyectos heredados, la suite completa puede no cargarse en un solo proceso (por ejemplo, parches globales a nivel de archivo que contaminan a otros). Córrela en bloques, registra una línea base (cuántos ejemplos, fallos y pendientes) y reporta aparte los fallos preexistentes en cada entrega.
- Ante un fallo intermitente, compara N corridas de la base con N de la rama y bisecta por archivo antes de culpar al cambio; repite la prueba N veces dentro del mismo contenedor para hacerlo rápido.
- Las suites del frontend deben limpiar su estado global entre specs (por ejemplo, restaurar selectores simulados de un store); un spec que lo sobrescribe contamina a otros según el orden aleatorio.

## 9. Requisitos de conexión verificables sin imprimir secretos

Un prompt de arranque para una sesión nueva comprueba la conexión con un comando de verificación que **no imprime el token**: la llave SSH está registrada, el token tiene alcance de lectura y escritura, los hooks de git están activos. La persona o el asistente reporta «sí» o «no» por cada requisito; nunca pega el valor. Las credenciales de prueba temporales para un asistente viven en un archivo persistente ignorado por git y solo en ambientes de prueba.

## 10. Lectura en frío de la documentación

Una forma barata de saber si el entorno es reproducible es pedir a un agente sin historial que lo levante leyendo solo la documentación. En un caso encontró nueve huecos (pasos que solo existían en la cabeza del autor). Cada hueco se convierte en un paso del script de arranque o de la guía, no en una nota aparte.

## Ejemplo real (caso B)

Un script de arranque de máquina nueva decía «todo listo» aunque faltaban cosas; se corrigió para imprimirlo solo sin pendientes. La suite completa del backend heredado no cargaba en un proceso y se corrió por bloques con una línea base documentada. Un worktree nuevo no traía el Compose local ni la autenticación simulada hasta que alguien los copió del checkout principal.

## Relacionado

- `secrets-management.md`: archivo de secretos local ignorado por git.
- `multi-repo-orchestrator.md`: worktrees y repos anidados vacíos.
- `migration-chain-hygiene.md`: migraciones locales y base versionada.
- `limited-machine-discipline.md`: límites de memoria al correr la suite.
- `windows-shell-pitfalls.md`: política de ejecución, rutas y codificación en Windows.
- `scheduled-tasks-with-side-effects.md`: sustituir tareas destructivas por verificaciones de solo lectura.

## Checklist corto

- [ ] ¿El script de arranque dice «todo listo» solo si no queda nada pendiente?
- [ ] ¿Un script de validación termina con exit 0 o 1 y revisa herramientas, SSH, token y puertos?
- [ ] ¿Los volcados se sanean antes de guardarlos y los crudos nunca se versionan?
- [ ] ¿Copiaste los archivos locales no versionados al worktree?
- [ ] ¿Agregas solo tus archivos al índice cuando otra sesión dejó cambios?
- [ ] ¿Restauraste el esquema versionado que una migración local ensució?
- [ ] ¿Está prohibido ejecutar comandos destructivos de esquema mientras el entorno de pruebas apunte a un servidor compartido?
