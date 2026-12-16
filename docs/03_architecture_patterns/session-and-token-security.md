# Patrón: seguridad de sesión, tokens y ejecución remota

**Alcance:** aplica a cualquier proyecto con login de usuarios, tokens de renovación o una función que ejecuta
comandos en otra máquina (SSH, contenedores). Si tu aplicación no autentica personas ni ejecuta nada remoto,
puedes ignorarlo. Complementa [`rbac-extensions.md`](rbac-extensions.md) (qué puede hacer cada rol) y
[`secrets-management.md`](secrets-management.md) (dónde viven las credenciales): aquí se trata **cómo viaja y
cuánto dura** una sesión, y cómo se evita que una función de operación se convierta en una puerta de entrada.

## 1. Refresh token con rotación y detección de reutilización

Un login persistente no debe depender de un token de larga vida que, si se roba, sirve para siempre.

| Decisión | Regla |
|---|---|
| Formato | Token opaco aleatorio (no un JWT autofirmado). Longitud suficiente para no ser adivinable. |
| Almacenamiento en servidor | Solo el **hash** (SHA-256) en una tabla propia, nunca el token en claro. |
| Almacenamiento en el cliente | Cookie `httpOnly`, con ruta acotada al endpoint de renovación y `SameSite=Strict`. El JavaScript de la página nunca lo ve. |
| Rotación | Cada renovación emite un token nuevo y revoca el anterior. Los tokens de una misma cadena comparten un `family_id`. |
| Detección de robo | Si se presenta un token **ya revocado**, se revoca **toda la familia**: el atacante y el usuario legítimo quedan fuera y el usuario vuelve a iniciar sesión. |
| «Recordarme» | Desmarcado por defecto: cookie de sesión y una vida corta en el servidor (del orden de horas). Marcado: vida larga (decenas de días) renovada en cada uso. |
| Cambio de contraseña | Revoca **todas** las sesiones del usuario. |
| Access tokens ya emitidos | Siguen valiendo hasta expirar. Declara esa ventana por escrito: no hay «cerrar todas las sesiones» instantáneo salvo que se agregue una lista de revocación. |

**Interceptor 401 en el cliente:** una sola promesa de renovación compartida entre todas las peticiones fallidas
(evita decenas de renovaciones simultáneas) y un guard anti-bucle que impide reintentar la renovación si la
propia renovación devuelve 401. Ver [`centralized-api-interceptors.md`](centralized-api-interceptors.md).

## 2. La bandera `Secure` de la cookie depende del ambiente, y se prueba con ese ambiente

Una cookie `Secure=False` «porque no hay HTTPS» deja de ser correcta el día que se activa el certificado. Y al revés,
con `Secure=True` en un ambiente local sin HTTPS el navegador **descarta la cookie en silencio** y el login parece
roto sin ningún error.

- Calcúlala desde una variable de ambiente (`Secure = (ambiente == producción)`), no la fijes a mano.
- Las pruebas de login deben correr con el ambiente de desarrollo; con el de producción fallan por la cookie, no por
  el código. Haz que el script de pruebas del proyecto fije el ambiente correcto en vez de depender de que cada
  persona lo recuerde (ver [`test-suite-hygiene.md`](test-suite-hygiene.md)).

## 3. Ejecución remota: valida el dato antes de armar el comando

Toda función que construye un comando o una ruta con un valor que viene del usuario (nombre de contenedor, ruta de
log, nombre de servicio) es ejecución remota de código disponible para **cualquier persona autenticada**.

1. **Lista blanca por expresión regular**, ejecutada **al inicio de cada función** que use el valor, sin suponer
   que quien la llamó ya lo validó. Ejemplo de forma: comienza con alfanumérico, luego letras, números, `_`, `.`, `-`,
   y un máximo de longitud.
2. Nunca interpoles el valor sin validar en una cadena de shell ni en una ruta (previene inyección de comandos y
   recorrido de directorios).
3. El ejecutor de SQL o de comandos ad hoc es una herramienta de administración: restringido al rol más alto y, si
   es de «solo lectura», con una sesión o un rol de base **realmente** de solo lectura. Un filtro que mira la primera
   palabra de la consulta no es una garantía (ver [`external-integration-safety.md`](external-integration-safety.md)).

## 4. SSH: fija la clave del servidor (no «aceptar todo»)

Una política que acepta automáticamente cualquier clave de host permite que un intermediario capture la credencial
que la función descifra para conectarse.

- Usa trust-on-first-use **fijado**: la primera conexión guarda la huella en la base de datos y las siguientes la
  exigen idéntica.
- Un cambio legítimo de huella se resetea con una acción explícita y auditada (por ejemplo, un parámetro
  `reset_host_key` en el endpoint de administración), **nunca** editando la base a mano ni volviendo a la política
  de aceptar todo.
- Si la huella cambia sin que nadie la haya rotado, es una **señal real de intermediario**, no un estorbo.
- En scripts de operación con clientes que guardan las claves por usuario (en Windows, algunos clientes las
  guardan en el registro), fija la huella en el archivo de configuración: tras reinstalar el sistema o cambiar de
  perfil la caché se pierde y todos los scripts abortan a la vez con «no se puede confirmar la clave en modo
  batch». La huella pública sí se versiona; la credencial no.

## 5. Contraseña inicial del administrador

Nunca hardcodeada. Sale de una variable de entorno o se genera (16 caracteres) y se imprime **una vez** en el log de
arranque. Siempre queda como temporal, forzando el cambio en el primer login. Si un README muestra un valor
concreto, está desactualizado y es un riesgo.

## 6. Los hallazgos corregidos se documentan para que nadie los revierta

Tras una auditoría, cada corrección deja en el documento de onboarding, junto al archivo o código, una nota
«**NO lo reviertas — ver auditoría X**». El documento que sigue describiendo el estado viejo es un riesgo de
regresión: otro asistente lo lee, cree que el comportamiento «correcto» era el anterior y lo restaura.
Aplica a: el ejecutor ad hoc que pasó a solo administrador, la lista blanca de nombres, la clave de host fijada y
la bandera `Secure` dependiente del ambiente.

## Ejemplo real (caso A)

Una auditoría previa a producción encontró cuatro problemas a la vez: un ejecutor de SQL accesible a cualquier
rol (corría `DROP` y `UPDATE`), un comando de logs por SSH con el nombre del contenedor interpolado sin validar
(inyección de comandos y recorrido de rutas alcanzable por cualquier usuario autenticado), una política SSH que
aceptaba cualquier clave de host y una cookie de renovación sin `Secure`. Los cuatro se corrigieron con las
reglas de arriba, y cada corrección quedó anotada para que no se revirtiera.

## Checklist corto

- [ ] ¿El refresh token es opaco, está hasheado en servidor y rota en cada uso con detección de reutilización por familia?
- [ ] ¿La cookie es `httpOnly`, de ruta acotada, `SameSite=Strict` y con `Secure` calculado desde el ambiente?
- [ ] ¿Cambiar la contraseña revoca todas las sesiones, y la ventana de los access tokens vigentes está declarada?
- [ ] ¿Todo valor de usuario usado en un comando o ruta pasa por una lista blanca al inicio de la función?
- [ ] ¿Las claves de host SSH están fijadas y su cambio exige una acción explícita y auditada?
- [ ] ¿La contraseña inicial del administrador viene de entorno o se genera, y es temporal?
- [ ] ¿Cada corrección de seguridad dejó una nota de «no revertir» donde un asistente la leerá?

## Relacionado

- [`rbac-extensions.md`](rbac-extensions.md), [`secrets-management.md`](secrets-management.md),
  [`secret-leak-incident-patterns.md`](secret-leak-incident-patterns.md)
- [`external-integration-safety.md`](external-integration-safety.md), [`centralized-api-interceptors.md`](centralized-api-interceptors.md)
- [`../02_governance_templates/security-audit-template.md`](../02_governance_templates/security-audit-template.md)
