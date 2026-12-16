# Patrón: fugas y mal manejo de secretos vistos en la práctica

Catálogo de formas concretas en que un secreto termina expuesto o alterado, con su regla. Complementa `secrets-management.md`, que define el patrón de dos archivos (configuración versionada más secretos locales ignorados por git) y la disyuntiva rotar o reescribir historial. Aquí está lo que ese patrón no cubre: los modos de falla reales y las claves de cifrado de datos.

## 1. Contraseña hardcodeada en un script versionado, mientras la documentación decía otra cosa

- **Hallazgo:** el archivo de configuración común de los scripts (versionado, fuera del `.gitignore`) tenía la contraseña del servidor en texto plano y quedó en el historial de **ambos** remotos. La documentación afirmaba que las credenciales vivían en un JSON ignorado por git, pero ese archivo nunca había existido: la afirmación era aspiracional, no real.
- **Lección de documentación:** verifica que lo que la documentación afirma sobre seguridad sea cierto en disco. «Aspiracional» es un antipatrón. La documentación debe describir el formato del archivo de secretos, porque no viaja con el repositorio y cada clon o worktree nuevo debe crearlo a mano.
- **Fix:** una función lee el archivo ignorado por git en tiempo de ejecución y **lanza error explícito** si falta (nunca cae a un valor por omisión ni a la contraseña vieja). El resto de los scripts no cambia.
- **Aparece también en documentos:** un `SKILL.md` o una guía versionada con la contraseña o el host real. Un skill o documento versionado referencia variables, no valores.
- **Fallback hardcodeado:** un script de deploy con host, puerto y contraseña de respaldo que se activa cuando no encuentra la configuración contradice la propia regla de secretos. Elimina esos fallbacks.

## 2. La decisión de rotar o no, como decisión del responsable

Rotar es lo único que invalida lo que ya quedó en el historial; reescribir el historial (`git filter-repo`, BFG) rompe clones y obliga a forzar el push en cada remoto. En el caso de origen el responsable del producto decidió **no rotar** y solo reubicar el secreto. Esa decisión es legítima si queda escrita con su riesgo:

- El valor viejo sigue válido para cualquiera que tenga un clon o un remoto con ese historial.
- Cualquier acceso concedido por ese secreto es explotable hasta que alguien lo rote.
- La decisión se anota con fecha y alcance, para que ninguna sesión la reabra ni la amplíe por inercia (`../00_philosophy/authorization-and-autonomy.md`).

El asistente no propone rotar como pendiente si el responsable ya lo descartó; sí documenta el riesgo.

## 3. Claves de cifrado y de firmado de datos de la aplicación

`secrets-management.md` trata secretos de automatización. Las claves que la propia aplicación usa tienen otra consecuencia:

| Clave | Qué pasa si la rotas |
|---|---|
| Firmado de tokens de sesión | Todas las sesiones se invalidan (re-login global). Es reversible. |
| Cifrado del almacén de contraseñas (vault) | Todos los secretos guardados quedan **indescifrables**. No es reversible sin la clave vieja. |

**Regla:** nunca rotes la clave de cifrado de datos sin un plan de migración (descifrar con la vieja, recifrar con la nueva, con respaldo previo). Rota la de sesión solo para forzar un re-login y avisando antes. Si la clave de cifrado quedó expuesta, el plan de migración es el único camino seguro.

## 4. La contraseña viaja como argumento de línea de comandos

- **Hallazgo:** un cliente SSH recibía `-pw <contraseña>` y, para `sudo`, un `echo '<contraseña>' | sudo -S ...` dentro del comando remoto. Ambos quedan visibles en la lista de procesos local, en el historial remoto y en los logs.
- **Regla:** usa llave SSH o agente; si debes pasar un token, por stdin (`curl --config -`) o por variable de entorno de ese único proceso, nunca como argumento.

## 5. Sustitución en línea de variables en pipelines

- **Hallazgo:** en un pipeline se usó la sintaxis de sustitución en línea para una contraseña; el agente de build alteró el valor (de 19 a 17 caracteres) y el envío de correo falló con un error de autenticación durante dos días.
- **Regla:** los secretos de pipeline viajan en un bloque `env:` (variable de entorno) y nunca incrustados en el script.

## 6. No reformatees archivos con credenciales

Si un archivo contiene credenciales, no lo toques ni lo reformatees: el diff arrastraría el secreto al historial o lo alteraría. Si debes editar una línea ajena al secreto, hazlo con una edición mínima y revisa el diff antes de guardar.

## 7. Consulta «de solo lectura» con un usuario con privilegios

- **Hallazgo:** una herramienta de consulta a la base de otro sistema usaba por omisión el superusuario de la base. Su protección era doble: (a) el cliente rechazaba lo que no empezara con `SELECT`/`WITH`/`SHOW`/`EXPLAIN`, y (b) la sesión se abría con `default_transaction_read_only=on`.
- **Lección:** el filtro de la primera palabra es evadible (sentencias encadenadas). La garantía real es la sesión de solo lectura del servidor. Al generalizar, usa un **rol de solo lectura** real, no un superusuario, y un límite de filas por omisión.

## 8. Tokens personales (PAT) y sus límites

- Uno por persona y cuenta propia; alcances mínimos; vigencia máxima razonable (por ejemplo 90 días); restringido a la organización; guardado como variable de entorno de usuario o en el archivo local ignorado, **nunca en el chat**.
- Un token vencido no devuelve un error: algunos proveedores devuelven la página HTML de inicio de sesión como usuario anónimo. Los scripts deben detectar `<html` en la respuesta y decir «el proveedor rechazó el token».
- **Un token no puede dar más permisos que la cuenta.** Un token con alcance de escritura de código dio 401 al modificar un repositorio y con alcance total dio 403: autentica, pero la cuenta no tiene rol para cambiar la rama por defecto. Esas tareas se hacen a mano con la cuenta correcta y se documentan.
- **El archivo manda sobre la variable de entorno:** una variable de usuario antigua pisaba al token nuevo y daba permisos distintos según la herramienta. Define una sola prioridad y documéntala.
- Nunca uses el token de otra persona: las acciones quedarían a su nombre.

## 9. Otros hábitos que evitan fugas

- Un volcado de datos nunca se guarda sin pasar por un saneador (por ejemplo, para quitar de las URLs prefirmadas la clave, la firma y el token), y se verifica después que no quede el patrón (`dev-environment-reproducibility.md`).
- El log de auditoría de login registra el largo de la contraseña y si trae espacios en los bordes, nunca el valor; el log de aplicación nunca registra cabeceras `Authorization` ni cuerpos de petición.
- La contraseña inicial del administrador viene de una variable de entorno o se genera y se muestra una vez en el log; siempre queda como temporal y fuerza el cambio. Si un README conserva el valor viejo, está desactualizado.
- La contraseña se guarda solo después de validar la conexión que la usa (un script de montaje que guarda antes de probar deja basura).
- Las credenciales de un código heredado: ubica en qué archivo y línea están, sin imprimirlas; pídelas al responsable por el catálogo de conexiones.
- Al llamar a un servicio interno con certificado propio, fija la CA interna en vez de desactivar la verificación (`corporate-network-pitfalls.md`).
- Una huella de host SSH es una clave **pública**: va versionada a propósito, no es un secreto.
- Las consultas de inspección de contenedores usan `--format` con campos concretos: un `inspect` completo arrastra el bloque de variables de entorno.

## Ejemplo real (caso A)

La contraseña de un servidor de pruebas quedó en un script versionado «solo por ahora» y en el historial de dos remotos durante semanas, mientras la documentación decía que vivía en un archivo local. El responsable decidió reubicarla sin rotar; el riesgo se documentó, la función de lectura pasó a fallar con error claro y la afirmación aspiracional se reemplazó por el formato real del archivo.

## Checklist corto

- [ ] ¿Lo que la documentación dice sobre dónde viven los secretos es cierto en disco?
- [ ] ¿Ningún script tiene fallbacks con valores reales ni pasa contraseñas como argumento?
- [ ] ¿Los secretos de pipeline van en `env:` y no en línea?
- [ ] ¿La consulta «de solo lectura» usa un rol de solo lectura y una sesión de solo lectura, no solo un filtro de texto?
- [ ] ¿La clave de cifrado de datos tiene un plan de migración antes de cualquier rotación?
- [ ] ¿La decisión de no rotar está escrita con su riesgo y su fecha?
