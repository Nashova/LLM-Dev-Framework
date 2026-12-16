# Patrón: trampas de la red corporativa

Aplica a equipos que desarrollan y despliegan desde una red empresarial con firewall de inspección, DNS segmentado y VPN. La mayoría de estos fallos se presentan como un problema de credenciales o de código y no lo son: miran la capa equivocada. Las trampas de shell y de Windows están en `windows-shell-pitfalls.md`; las de host compartido, en `shared-host-operations.md`.

## 1. La inspección TLS rompe herramientas basadas en Python, npm y Docker

- **Síntoma engañoso:** `pip`, un CLI de un proveedor escrito en Python o `npm` fallan con `unable to get local issuer certificate`. Al exportar la CA del firewall y combinarla con el bundle de certificados de Python aparece otro error, `Missing Authority Key Identifier`: las versiones recientes de OpenSSL rechazan el certificado autofirmado del firewall aunque esté en la lista de confianza.
- **Causa raíz:** el firewall hace man-in-the-middle del HTTPS saliente. Windows confía en su raíz (política de dominio), pero Python y Node usan su propio almacén de certificados.
- **Diagnóstico rápido:** si el **mismo host** funciona con herramientas que usan el almacén del sistema (`curl` con schannel, git, ssh, `Invoke-RestMethod`) y falla con las basadas en Python o Node, es el firewall, no un token mal configurado.
- **Soluciones, en orden de preferencia:**
  1. Evita Python por completo para llamar a un proveedor: usa su API REST directamente con una herramienta del sistema (`Invoke-RestMethod`, autenticación básica con usuario vacío y un token de alcance mínimo) en vez de instalar su CLI.
  2. Si la herramienta es imprescindible, inyecta la CA corporativa donde corra: en la imagen de Docker (copiada al almacén del contenedor) y en la variable `NODE_EXTRA_CA_CERTS` para npm y los CLI en Node, que no confían en el almacén de Windows. Un script de preparación puede detectar si el emisor de un sitio público es una CA pública y, si no lo es, exportar la CA corporativa.
  3. **El certificado es local y no se versiona.** Cada persona lo exporta en su equipo.
- Fija la CA interna al llamar a servicios propios con certificado privado; no uses `verify=False`, porque enviaría credenciales a un servidor no autenticado (`secret-leak-incident-patterns.md`).

## 2. Ante «no puedo entrar», mira primero la red y no las credenciales

Antes de rotar una contraseña o regenerar un token:

1. ¿Responde el host a ping y a una prueba de puerto desde fuera? Compara el puerto de SSH, el de la aplicación y el del proxy. Un host con ping correcto, SSH rechazado y la aplicación aceptando TCP pero sin responder HTTP está colgado (`shared-host-operations.md`).
2. ¿La VPN está conectada y es la misma ruta que usa el script? Un cambio de VPN o de segmento cambia el DNS y las rutas.
3. ¿El mismo host funciona con otra herramienta del sistema? Si sí, es la capa de TLS o de certificados.
4. ¿El mensaje de error es de autenticación (401/403) o de red (timeout, `ConnectTimeout`, certificado)? Solo el primero apunta a credenciales.
5. Si el error es «host key is not cached» o equivalente, ver el punto 4.

## 3. DNS split

El DNS del segmento donde está el servidor puede resolver el dominio corporativo a una IP pública bloqueada por el firewall, mientras que la IP interna sí es alcanzable y el navegador de los usuarios, en otro segmento, abre bien. Un healthcheck de una aplicación interna da `ConnectTimeout` aunque la aplicación funciona. Corrígelo con `extra_hosts` en el Compose, no cambiando la URL a la IP (rompe la verificación del certificado). El detalle está en `deployment-hazards-catalog.md`, entrada 3.

Una conexión a una base configurada **por IP de contenedor** se rompe cuando el contenedor cambia de IP al recrearse: usa un nombre o una red estable.

## 4. plink y el archivo de host keys tras reinstalar el sistema

- **Síntoma engañoso:** todos los scripts de operación abortan a la vez con `The host key is not cached for this server` o `Cannot confirm a host key in batch mode`; el servidor está sano.
- **Causa raíz:** `plink` no usa `known_hosts`: cachea las huellas de los servidores en el registro de Windows, por usuario. Se pierden con una reinstalación, un perfil nuevo o una máquina nueva, y con la opción de lote no pregunta, aborta. La huella del servidor tampoco estaba documentada en ningún sitio.
- **Fix:** fija la huella como variable en la configuración versionada y pásala con `-hostkey` a **todas** las invocaciones de `plink` y `pscp`. Es la clave **pública** del servidor, no un secreto. No es un bypass: alterar un carácter aborta con «Host key not in manually configured list».
- **Si el servidor rota su host key** (por ejemplo, tras reinstalar el sistema operativo), todos los scripts fallan igual: actualiza la variable con `ssh-keyscan -p <puerto> -t ed25519 <host> | ssh-keygen -lf -`. No lo confundas con una caída del servidor.
- Algunos portales de proveedores solo aceptan claves SSH RSA y rechazan ed25519.

## 5. Dependencias servidas por una CDN externa

Un paquete que se distribuye como tarball desde una CDN y no desde el registro estándar rompe el build cuando el runner no alcanza esa CDN o cuando la red corporativa re-firma el HTTPS.

**Política:** vendoriza el tarball en el repositorio o publícalo en un feed privado; nunca dependas de una URL externa en el archivo de dependencias.

## 6. Un perímetro que corta peticiones largas

Los timeouts y límites de tamaño del perímetro (balanceador, firewall, proxy) pueden cortar una petición larga aunque el servidor la termine bien: el cliente recibe status 0 y el dato sí se guardó. Trata ese caso con el patrón de verificación posterior al guardado (`save-status-zero-verification.md`) y pide al equipo de TI los timeouts y el tamaño de cuerpo permitidos; registra el tiempo de petición en el proxy para poder medirlo.

## 7. Otras señales de que el problema es de red

- Un redirect inesperado a HTTPS al probar con el hostname público: prueba desde dentro del servidor contra `localhost`.
- Ráfagas de comandos que producen 502/503 transitorios por presión de conexiones en el proxy, no por un limitador de la aplicación: usa reintentos con retroceso.
- Una herramienta que pide una URL de producción hardcodeada: no la copies a documentos públicos.

## Del síntoma a la capa

| Síntoma | Capa probable | Primera comprobación |
|---|---|---|
| `unable to get local issuer certificate` en una herramienta Python o Node | Inspección TLS | ¿Funciona `curl` o `Invoke-RestMethod` contra el mismo host? |
| `Missing Authority Key Identifier` tras agregar la CA | Versión reciente de OpenSSL con CA autofirmada | Evitar Python o usar el almacén del sistema |
| `ConnectTimeout` en un healthcheck, pero el navegador abre | DNS split | Resolución del dominio desde el segmento del servidor |
| `host key is not cached` en todos los scripts a la vez | Huella perdida (reinstalación, perfil nuevo) | Huella pública fijada en la configuración |
| El build falla solo en el runner | Dependencia en una CDN externa | Origen de cada paquete en el archivo de dependencias |
| Petición larga con status 0 pero el dato se guardó | Timeout o tamaño del perímetro | Registro del tiempo de petición en el proxy |

## Ejemplo real (caso A)

Un equipo no logró instalar un CLI de proveedor ni hacer `pip install` desde su red; `curl` y git funcionaban para el mismo host. Tras confirmar el firewall de inspección, dejó de usar el CLI y llamó a la API REST del proveedor desde PowerShell con un token de alcance mínimo. Meses después, una reinstalación de Windows mató todos los scripts a la vez por la huella SSH perdida; el remedio fue fijar la huella pública en la configuración versionada.

## Relacionado

- `windows-shell-pitfalls.md`: política de ejecución y `2>&1` en PowerShell 5.1.
- `shared-host-operations.md`: host colgado y diagnóstico sin acceso SSH.
- `secret-leak-incident-patterns.md`: por qué no desactivar la verificación de certificados.
- `deployment-hazards-catalog.md`: `extra_hosts` frente a cambiar la URL por una IP.

## Checklist corto

- [ ] ¿Comparaste el mismo host con una herramienta del sistema y una de Python o Node antes de culpar al token?
- [ ] ¿La CA corporativa se inyecta en la imagen y en `NODE_EXTRA_CA_CERTS`, y el certificado no se versiona?
- [ ] ¿La huella SSH está fijada en la configuración y pasada a todas las invocaciones?
- [ ] ¿Ninguna dependencia apunta a una URL externa fuera del registro estándar?
- [ ] ¿El DNS split se resuelve con `extra_hosts` y no cambiando URLs a IP?
