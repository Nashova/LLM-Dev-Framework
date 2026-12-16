# Patrón: extensiones del modelo RBAC en cascada

Extiende [rbac-cascade.md](rbac-cascade.md). Aplica cuando el modelo base (Área, Aplicación, Sección, Módulo con rol mínimo) ya existe y hace falta granularidad extra: un superadministrador único, subperfiles por módulo, alcance por región o cliente, funciones puntuales y reactividad en vivo. Describe cada extensión, su receta y las pruebas mínimas.

## Superadministrador único y techo de delegación

- Un único usuario de identificador fijo es el superadministrador: no se replica, tiene acceso total, y solo él se modifica (y solo su contraseña).
- **Bypassa** la delegación y la cascada de área y aplicación, pero **no** el chequeo de nivel de rol.
- **Rol único y excluyente** por usuario con nivel numérico (por ejemplo 30, 20, 10). Un Administrador con el módulo de usuarios solo delega hasta su propio nivel (techo de delegación, validado en el servicio de usuarios).
- Para herramientas donde ni siquiera un Administrador debe entrar, hay un guard por identificador (`user.id == 1`). Las sesiones externas (id nulo) lo rechazan.
- La contraseña inicial del superadministrador nunca va fija en el código.

## Cascada de cuatro niveles e invariantes

Área → Aplicación → Sección → Módulo, cada nivel con `min_role`. Invariantes verificables por prueba:

- `Module.min_role.level >= Section.min_role.level`
- `Function.min_role.level >= Module.min_role.level`

Un módulo puede asignarse sin su sección (decisión deliberada). Un módulo nuevo se asigna automáticamente solo al superadministrador. El registro de un módulo en una migración sigue una receta tolerante de siete pasos (ver [tolerant-migrations.md](tolerant-migrations.md)).

## Subperfiles por módulo

Cuando un módulo necesita niveles distintos (lectura, edición, administración) y el rol no alcanza:

1. Siembra los subperfiles en la migración (`seed_module_subprofiles`).
2. Conserva el acceso existente en la **misma** migración (`_conservar_acceso`), para que nadie pierda lo que ya tenía.
3. Protege los endpoints con el guard `require_module_subprofile(codigo, minimo)`; ningún chequeo de rol ad hoc.
4. Los selectores aparecen solos en la gestión de usuarios.
5. En la SPA: `useModuleSubprofile(codigo).atLeast('lectura')`.
6. Pruebas: una por nivel, más «sin asignación = el nivel más bajo».

Rol y subperfil se cumplen a la vez; el rol es el techo.

## Alcance por región y cliente

Para que un usuario vea solo parte de los datos:

1. Una fila en la tabla de requisitos de alcance del módulo, sembrada en migración.
2. `resolver_alcance` y `alcance.permite(...)` en el servicio, no en el router.
3. Fuera de alcance responde 404, no 403, para no revelar que el recurso existe.
4. **Sin alcance asignado no ve nada.** El Administrador ve todo.
5. Unión de orígenes (asignaciones propias más heredadas); los clientes explícitos ganan, y si no hay, aplican todos los de sus regiones.
6. El filtro se aplica en la consulta; ocultar controles en la interfaz no es seguridad.
7. Siete casos de prueba mínimos: sin alcance, solo región, solo cliente, ambos, fuera de alcance, administrador, sesión externa.

## Funciones granulares

Para gatear una acción puntual dentro de un módulo (exportar, borrar masivamente):

- Tabla `module_functions` y guard `require_function(codigo)`. Si el código no está sembrado, el guard cae a «solo administrador».
- Servicio propio; no se toca el servicio de catálogos protegido (ver [protected-files-protocol.md](protected-files-protocol.md)).
- SPA: `useFunctionAccess().canAccess(codigo)`, hermano de `usePermissions`.
- El `codigo` de la función es inmutable una vez creado.
- Si el router del módulo es completamente de administrador, no se usa este mecanismo.

## Reactividad de permisos

Cuando un administrador cambia los permisos de alguien, esa persona no debe seguir con la UI vieja:

- WebSocket autenticado con el JWT en el parámetro de consulta.
- `permissionsUpdated` se envía (con BackgroundTasks) solo si la carga tocó rol, secciones, módulos, aplicaciones o áreas.
- El contexto de autenticación vuelve a ejecutar `checkAuth()`; un observador muestra un modal y redirige.
- Prerrequisito: que el WebSocket realmente conecte con un token válido (ver [dev-only-mock-auth.md](dev-only-mock-auth.md)).

## Otras reglas

- Reemplazar un sistema de permisos paralelo por el RBAC real es un cambio alto: migración de relleno (backfill) verificada contra una copia de datos reales.
- Endpoints que modifican: al menos `require_operator`. Un rol renombrado sigue funcionando por alias.
- En la interfaz se oculta, no se deshabilita (`usePermissions`); el backend es la fuente de verdad.
- Las decisiones del dueño se aplican con su alcance exacto (algunos módulos de administración son completos solo para Administrador, sin desglose por función).
- Registra las correcciones de seguridad ya hechas para que nadie las revierta: fijación de la huella del host SSH, lista blanca de nombres de contenedor, cookie `Secure`, rotación de refresh tokens con detección de reutilización por familia.

## Ejemplo real (caso B)

Un módulo de vault tenía un sistema de permisos propio. Se sustituyó por el RBAC real con una migración de relleno que preservó el acceso de cada usuario, verificada contra una copia de datos reales, y con pruebas por nivel de subperfil. El alcance regional de un módulo de reportes se implementó con la receta de arriba; el caso «sin alcance = no ve nada» detectó que un usuario nuevo veía todo.

## Checklist corto

- [ ] ¿El superadministrador solo bypassa delegación y cascada, no el nivel de rol?
- [ ] ¿Los invariantes de `min_role` tienen prueba?
- [ ] ¿La migración de subperfiles conserva el acceso previo?
- [ ] ¿El alcance se aplica en el servicio, responde 404 fuera de alcance y tiene los siete casos?
- [ ] ¿Cada función granular está sembrada y su código es inmutable?
- [ ] ¿Un cambio de permisos notifica por WebSocket solo cuando toca el acceso?
- [ ] ¿La interfaz oculta lo que el backend rechazaría?
