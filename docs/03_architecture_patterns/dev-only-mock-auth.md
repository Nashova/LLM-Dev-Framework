# Patrón: autenticación simulada y emulación de usuarios solo en desarrollo

Aplica a aplicaciones con login real (y a veces con proveedores de identidad externos) donde un desarrollador o un LLM necesita probar pantallas con distintos perfiles sin credenciales reales. Define cómo hacerlo con triple candado para que nunca llegue a producción, y por qué todo lo que se construya debe probarse con todos los tipos de sesión.

## El problema

Sin un login de desarrollo, probar una pantalla exige credenciales reales o un servidor de pruebas; las sesiones de IA acaban pidiéndolas o improvisando atajos (desactivar el guard, un token fijo en el código). Un atajo mal contenido es una puerta trasera en producción. Y al probar con un único tipo de sesión, una pantalla «funciona» y falla para otro tipo, que es justamente el que no se probó.

## Autenticación simulada con triple guard

Una estrategia de login se antepone a la real y solo actúa si se cumplen **las tres condiciones a la vez**:

1. el entorno es de desarrollo (`ENV=development`);
2. una variable de activación explícita está encendida (por ejemplo `DEV_MOCK_AUTH=1`);
3. el token recibido coincide exactamente con un valor esperado de desarrollo.

Si falta cualquiera, la estrategia cede el paso a la autenticación real como si no existiera. La sesión simulada **no envía** la marca `auth_time` (u otro dato de sesión real), de modo que no escribe registros de acceso en el log de auditoría de usuarios reales. El token vive en el archivo de ejemplo de configuración de desarrollo, nunca en el de producción.

## Barra de emulación de usuarios

Para ver la aplicación como otro usuario (diagnosticar un reporte de permisos, probar un rol) se añade una barra con **cuatro candados**:

1. entorno y bandera activos en el backend;
2. bandera de la SPA activa **y** `localhost` como origen;
3. el usuario real autenticado debe ser el administrador;
4. la sesión emulada es de solo lectura, salvo una bandera explícita que permita escribir.

Cada candado se prueba por separado. Una barra de emulación que se pueda activar con una sola condición equivale a un permiso de suplantación.

## Todos los tipos de sesión

Todo lo que se construya (menús, buscadores, permisos, preferencias, carga de datos) debe funcionar para cada tipo de sesión y probarse con cada uno:

- **Principal real:** usuario con fila en la tabla de usuarios.
- **Externa:** usuario de un sistema autoritativo distinto, con `id = null` (no hay fila en la tabla local).
- **Mixta:** unión de asignaciones de ambos orígenes, calculada en cada acceso y nunca persistida.

Reglas concretas:

- Nunca uses `user.id` como condición para cargar algo: una sesión externa lo tiene nulo y la pantalla queda vacía sin error. Usa una clave estable como `user?.id ?? user?.username`, o `session_type`.
- Añade una prueba con `{id: null, username: 'X', session_type: '...'}` por cada pantalla que dependa del usuario.
- Escribir sobre el usuario exige desenvolver el objeto real, no el de la sesión; las claves de mensajes de WebSocket son cadenas, no números.
- Leer un campo que el proveedor de contexto no expone no falla: devuelve `undefined`. Un token de WebSocket que siempre estaba indefinido hizo que la reactividad de permisos no funcionara durante semanas sin un solo error visible.

## Trampas

- Dejar el token simulado como valor por omisión del archivo de producción.
- Condicionar solo por el nombre del entorno: un typo en la variable deja el candado abierto. Exige la igualdad exacta.
- Que el modo emulado conserve cookies o tokens del administrador real y los reenvíe a servicios externos.
- Probar solo con el usuario administrador, que bypassa casi todos los chequeos.

## Ejemplo real (caso A)

Una pantalla de preferencias cargaba la configuración con `user.id`. Funcionaba con usuarios normales; con la sesión externa no mostraba nada y no daba error. Se reemplazó por una clave estable y se agregó el caso de prueba con id nulo a la lista de verificación del playbook de módulos. Con el login simulado de desarrollo y la barra de emulación, cada tipo de sesión se prueba en segundos sin credenciales reales.

## Cómo se verifica que no llegó a producción

- Una prueba arranca la aplicación con `ENV=production` y la variable de activación encendida, y comprueba que el token de desarrollo recibe 401.
- El safety-check busca el valor del token de desarrollo en los archivos de configuración de producción y bloquea el commit si aparece.
- La barra de emulación no se incluye en el bundle de producción (bandera de build), además de estar deshabilitada en tiempo de ejecución.

## Cuándo no usar emulación

- Para validar permisos de un rol real concreto cuando el cambio es de seguridad: crea un usuario de prueba con ese rol en el entorno de desarrollo y entra con el login normal.
- Para probar integraciones con el proveedor de identidad externo: la sesión simulada no ejerce ese flujo.

## Checklist corto

- [ ] ¿La autenticación simulada exige entorno, variable de activación y token exacto?
- [ ] ¿No genera registros de acceso reales?
- [ ] ¿La barra de emulación tiene los cuatro candados y cada uno tiene prueba?
- [ ] ¿La pantalla nueva se probó con sesión real, externa (id nulo) y mixta?
- [ ] ¿Ninguna carga de datos depende de `user.id`?
- [ ] ¿Los campos leídos del contexto realmente existen en el proveedor?

Relacionado: [rbac-cascade.md](rbac-cascade.md), [rbac-extensions.md](rbac-extensions.md), [sandbox-mode-safety.md](sandbox-mode-safety.md), [secrets-management.md](secrets-management.md).
