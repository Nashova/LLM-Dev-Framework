# Patrón: empaquetado de escritorio compilado e higiene con el sistema operativo

Aplica a aplicaciones de escritorio compiladas (Tauri, Electron, Rust, C++, .NET) distribuidas como ejecutables portables o instaladores, especialmente en Windows.

## El problema

En desarrollo web basta recargar el navegador para ver el código más reciente. En aplicaciones compiladas que se integran con el sistema operativo (íconos embebidos, arranque automático, múltiples monitores, procesos auxiliares), aparecen trampas silenciosas que pasan todas las pruebas unitarias y rompen la entrega real:

1. **Recursos obsoletos cacheados al compilar**: los scripts de compilación que enlazan recursos Windows (`.ico`, manifiestos, `.rc`) sin declarar dependencias incrementales explícitas reutilizan el recurso compilado anterior; el desarrollador ve el archivo nuevo en disco, pero el ejecutable final conserva el ícono viejo.
2. **Autostart apuntando al binario de desarrollo**: habilitar el registro de arranque automático (`HKCU\...\Run`, `launchd`, `systemd`) sin excluir compilaciones debug deja instalado el binario de desarrollo, que al iniciar sesión busca un servidor local (`localhost`) apagado y abre una ventana de error con consola negra.
3. **Destellos de consola**: invocar utilidades del sistema (`reg`, shells interactivos) desde una app gráfica abre brevemente consolas negras frente al usuario.
4. **Multipantalla estática y DPI mixto**: leer la lista de monitores solo al arrancar falla si conectan una pantalla externa después; además, maximizar antes de ubicar la ventana en un monitor secundario con distinta escala DPI produce ventanas recortadas o en el monitor equivocado.

## El patrón: invalidación explícita, aislamiento debug/release y detección dinámica

1. **Declarar cada recurso embebido en el build script**: en herramientas compiladas (p. ej. `build.rs`), emitir directivas explícitas de re-ejecución (`rerun-if-changed`) por cada ícono, manifiesto o recurso binario embebido.
2. **Verificar el binario generado, no el archivo fuente**: tras cambiar un ícono o artefacto empaquetado, extraer o inspeccionar el recurso directamente dentro del `.exe` / paquete final (y refrescar caché del explorador si se prueba en Windows), en lugar de asumir que la compilación incremental lo actualizó.
3. **Aislar la integración con el SO solo a release**: proteger el registro de arranque automático y asociaciones de sistema con compilación condicional (`#[cfg(not(debug_assertions))]` o equivalente) para que una corrida local de desarrollo nunca sobrescriba la instalación productiva del usuario.
4. **Cero shells interactivos en apps GUI**: usar APIs nativas del sistema operativo o banderas sin ventana (`CREATE_NO_WINDOW`) y subsistema gráfico explícito.
5. **Multipantalla hot-plug, DPI mixto y dueño único de audio**: re-escanear monitores periódicamente o al enfocar la ventana comparando una huella de hardware, autoseleccionar pantallas externas recién conectadas, posicionar la ventana dentro de los límites del monitor destino antes de pasar a pantalla completa y designar una única ventana propietaria del audio al espejar en N pantallas.
6. **Guardas de runtime para vista previa web**: proteger el acceso a APIs globales del contenedor nativo para que el frontend pueda renderizarse en un navegador estándar durante auditorías visuales sin lanzar excepciones.

## Regla práctica

- Todo cambio de ícono o recurso binario exige verificar el recurso extraído del artefacto compilado final, no solo la carpeta de código fuente.
- Nunca registrar autostart o rutas permanentes del SO cuando el binario corre en modo debug o sin bandera de release.
- Cualquier integración con monitores externos debe asumir conexión en caliente después de abrir la aplicación y escalas DPI heterogéneas.
- Si una aplicación abre más de una ventana de proyección sincronizada, exactamente una debe reproducir audio y las demás permanecer silenciadas siguiendo marcas de tiempo.

## Ejemplo real (caso anónimo)

Dos incidentes de escritorio en sistemas distintos originaron este patrón. En el primero, al iniciar sesión en Windows una app abría una terminal negra y mostraba conexión rechazada contra un servidor local de desarrollo porque una corrida debug previa había escrito el ejecutable de desarrollo en la clave de inicio automático al faltar una guarda de compilación release. En el segundo, tras renovar por completo la identidad visual y los archivos de ícono de un reproductor compilado, el ejecutable portable de distribución seguía mostrando el ícono anterior: el script de build no declaraba cambios sobre la carpeta de íconos y la caché incremental había re-enlazado el archivo de recursos viejo; además, al probarlo en una portátil con monitor externo conectado después de abrir la app, la lista de pantallas no se refrescaba en caliente.

## Checklist corto

- [ ] ¿El build script declara dependencias (`rerun-if-changed` o equivalente) sobre todos los íconos y recursos embebidos?
- [ ] ¿Se verificó el ícono/recurso directamente sobre el ejecutable o paquete final compilado?
- [ ] ¿El registro de autostart del SO está protegido para ejecutarse únicamente en compilaciones release?
- [ ] ¿Se evitaron llamadas a shells externos visibles usando APIs nativas o `CREATE_NO_WINDOW`?
- [ ] ¿La detección de pantallas externas funciona en caliente tras abrir la app y con escalas DPI mixtas?
- [ ] ¿La interfaz arranca sin excepciones fatales en navegador normal cuando falta el runtime nativo de escritorio?
