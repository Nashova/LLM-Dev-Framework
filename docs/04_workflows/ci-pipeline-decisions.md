# Flujo: decisiones de diseño de un pipeline de validación

Un pipeline de CI es una promesa sobre qué se comprobó antes de fusionar. Este documento reúne las decisiones de diseño de un pipeline de **validación** (que no despliega), lo que cada etapa valida de verdad, qué hacer cuando el CI deja de estar disponible y las trampas de pipelines de despliegue de frontend, secretos y dependencias externas. Está escrito a partir de dos proyectos reales con proveedores y costos distintos; las afirmaciones sobre el estado de un pipeline envejecen rápido, por eso la última sección exige fecharlas.

## Propósito

- Diseñar un pipeline barato, rápido y honesto sobre lo que valida.
- Tener un plan cuando el CI hospedado se agota o se deshabilita: la suite local completa pasa a ser el requisito de entrega.
- Evitar tres fallas repetidas: el pipeline que borra antes de compilar, el secreto alterado por sustitución en línea y la dependencia que no viene del registro público.

## Cuándo aplica

Equipos pequeños con un proveedor de CI hospedado (Azure Pipelines, GitHub Actions, GitLab CI u otro), con cuota gratuita o limitada de minutos y agentes paralelos.

## Precondiciones

1. Saber qué valida hoy cada pipeline (no suponerlo): léelo del YAML y de la política de rama ([protected-branch-policies.md](protected-branch-policies.md)).
2. Versiones de runtime conocidas (las de los Dockerfiles).

## Diseño de un pipeline de validación

El pipeline **no despliega**: solo valida. Un solo stage con **un** job y pasos secuenciales:

| Paso | Qué hace |
|---|---|
| Cambios | Compara contra la rama destino y decide si hubo cambios de backend o frontend; un PR solo de docs no gasta pruebas |
| Higiene | En segundos: `.sh` en LF, sin secretos, volcados ni certificados versionados, todo el Python compila |
| Backend | Si cambió backend, scripts o YAML: una sola cabeza de migraciones y revisiones de largo acotado; suite completa contra SQLite con el mismo paralelismo que el script local; publica resultados |
| Frontend | Instalación limpia (`npm ci`), build y pruebas con la misma versión de Node que el Dockerfile |

### Decisiones y su motivo

| Decisión | Motivo |
|---|---|
| Imagen fija (por ejemplo `ubuntu-24.04`, no `ubuntu-latest`) | Un alias que migra no debe romper la validación sin cambio en el repo |
| Un solo job | Con cuota gratuita hay un job paralelo; cada job extra volvía a hacer fila (un build de 5.5 minutos de trabajo marcaba 13 de reloj) |
| Credenciales persistentes solo en el paso que hace `git fetch` de la rama destino | Sin eso, la primera corrida como PR falló con «could not read Password»; las corridas que no eran PR no lo habían mostrado |
| Versiones de runtime iguales a las de los Dockerfiles | Si cambian, cambian en el YAML en el mismo PR |
| Sin secretos en el pipeline | Las claves de prueba las siembra el script local |
| Caches por hash del lockfile | Menos minutos |
| `pr: none` en el YAML | La validación de PR se configura en la política de rama, no en el YAML |
| Disparadores: cada merge a la principal y cada PR contra ella | La validación posterior a la fusión cubre la vigencia de la política |

Verificación antes de adoptarlo: preview del YAML antes de registrarlo; primera corrida en verde sobre la rama del PR y otra sobre la principal **antes** de hacerlo requisito.

### Por qué no se copió el pipeline de otro proyecto

El pipeline del proyecto hermano obligaba a instalar un agente self-hosted en el servidor compartido y a subir credenciales de despliegue a la nube, a cambio de nada que la validación necesitara. Copiar un pipeline trae su modelo de riesgo. Regla: antes de reutilizar un pipeline, lista qué credenciales, agentes y permisos exige y si tu caso los necesita.

## Qué valida realmente cada etapa: compilar la imagen no es probar

- La validación de PR de un API que solo **compila la imagen** no corre pruebas. Compilar demuestra que el código se empaqueta, no que funciona.
- Un frontend que no validaba PR (`pr: none`) pasó a validar con pruebas en navegador sin interfaz tras una migración de versión mayor; las pruebas del backend siguieron corriéndose en local.
- En un caso real, ningún pipeline corrió jamás las pruebas del backend: acumularon cientos de fallos por deriva entre especificaciones y código, que solo se vieron al medir la línea base.
- Un build no detecta errores de ejecución (usar una variable antes de declararla): las pruebas del frontend sí.

Regla: escribe, para cada etapa, una de tres cosas: «compila», «prueba» o «solo despliega»; no dejes que el nombre de la etapa prometa más.

## Cuando se agotan los minutos o se deshabilita el pipeline como política

Caso real: el build de la rama principal falló por «no free minutes». El dueño ordenó quitar el pipeline como política (se deshabilita, no se borra: se reactiva desde el portal; el YAML se conserva). Motivos acumulados: validación en cola que caducaba con cada cambio de la principal, conflictos constantes, pruebas inestables que rechazaban PRs, agentes lentos y minutos agotados.

1. **La suite local completa es el requisito de entrega** y se declara en el PR (sección «Cómo se probó»): backend completo, pruebas de frontend con pocos workers, build, linter de diseño y safety-check, **antes de cada envío**. Sin pipeline obligatorio no significa sin pruebas.
2. El script de envío corre la suite o declara qué omitió. El cierre del PR ya no espera build.
3. **Línea base de fallos preexistentes**: cuando la suite completa falla por el entorno o por deriva antigua, no se afirma «todo en verde». Se corre por bloques, se compara contra la rama base y se demuestra que los fallos son idénticos con y sin el cambio («los mismos N fallos que la rama base, ninguno nuevo»). Cita el número de fallos junto al de ejemplos. Un resumen que imprime «en verde» según el código de salida del último comando puede ocultar fallos al encadenar comandos: lee la línea «N examples, M failures».
4. Reporta aparte los fallos preexistentes en cada entrega; la corrección de fondo queda como deuda registrada.
5. Un test que pasa en Windows y falla en Linux es un hallazgo real (rutas, mayúsculas, finales de línea): se arregla el código o el test, no se desactiva el job.
6. No se vuelve a habilitar el pipeline sin orden del dueño; si se reactiva, no se elimina la verificación local.
7. Anota en el handoff que la suite local es la única red ([../02_governance_templates/session-handoff-template.md](../02_governance_templates/session-handoff-template.md)).
8. Contrapartida de bajo costo: verificación remota de solo lectura en cada despliegue ([post-release-validation.md](post-release-validation.md)).

Detalles de suites: una prueba que espera estado asíncrono usa `findBy`/`waitFor`, nunca un tiempo fijo; las pantallas pesadas pueden rozar el límite por prueba del agente Linux (en un caso se subió de 5 a 30 s); la contaminación entre pruebas se detecta repitiendo la suite varias veces en el mismo contenedor ([../03_architecture_patterns/test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md)).

## El pipeline de frontend que borra antes de compilar

Un runner antiguo ejecutaba un borrado recursivo del directorio publicado **antes** de una compilación de uno a dos minutos: la aplicación quedaba en blanco unos tres minutos por despliegue.

1. Compila primero en un directorio temporal.
2. Reemplaza el publicado al final y de forma atómica (copiar o intercambiar), nunca «borrar y luego compilar».
3. Si la compilación falla, el directorio publicado sigue intacto.

## Secretos de pipeline: bloque `env` y no sustitución en línea

En un pipeline se usó la sintaxis de sustitución en línea de variables (`$(variable)`) para una contraseña; el agente alteró el valor (de 19 a 17 caracteres) y el envío de correo falló con un error de autenticación durante dos días.

1. Los secretos viajan en un bloque `env:` (variable de entorno) y nunca incrustados en el script.
2. No se tocan ni se reformatean archivos que contengan credenciales: el diff arrastraría el secreto al historial o lo alteraría.
3. Los pipelines se leen en modo solo lectura; las variables secretas viven en grupos de variables del proveedor.
4. Un linter puede buscar el patrón de sustitución en línea en los YAML ([../03_architecture_patterns/secrets-management.md](../03_architecture_patterns/secrets-management.md)).

## Dependencias externas fuera del registro público

Un paquete distribuido como tarball desde una CDN (no desde el registro estándar) rompe el build cuando el runner no alcanza esa CDN o cuando la red corporativa vuelve a firmar el HTTPS. Política:

1. Vendoriza el tarball en el repo o publícalo en un feed privado.
2. Nunca dependas de una URL externa en `package.json` o su equivalente.
3. Si la red corporativa inspecciona TLS, inyecta la CA corporativa en el build en vez de desactivar la verificación ([../03_architecture_patterns/corporate-network-pitfalls.md](../03_architecture_patterns/corporate-network-pitfalls.md)).

## Fechar toda afirmación sobre el estado del pipeline

Un caso real: el procedimiento operativo y los estándares decían que el frontend no validaba PRs; los documentos más recientes decían que sí. Ambos eran ciertos en su día. Además quedaron archivos de pipeline de un proveedor anterior, muertos pero presentes, que confunden a los asistentes.

1. Toda frase del tipo «el pipeline X solo compila / no valida PRs / corre pruebas» lleva la fecha de corte («al AAAA-MM-DD»).
2. Se revisa en cada cambio de pipeline o de política; el cambio de pipeline y la actualización de las docs van en el mismo PR.
3. Los archivos de CI muertos se borran o se marcan como tales.
4. Rarezas que se decide no corregir (nombres heredados de rutas, ambientes con la variable de entorno de la aplicación distinta) se documentan como «decisión: no corregir» para que nadie las «arregle» y rompa el ambiente.

## Verificación

- Para cada etapa del pipeline hay una línea fechada: compila, prueba o despliega.
- Si no hay CI de pruebas, los PRs recientes declaran la suite local y su línea base.
- Ningún YAML contiene secretos ni sustitución en línea de variables secretas.
- Ningún `package.json` apunta a una URL externa.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Creer que compilar la imagen es probar | Código roto llega a la rama |
| `latest` como imagen del agente | Validación que se rompe sin cambio en el repo |
| Cuatro jobs con un agente paralelo | Colas y minutos desperdiciados |
| Borrar antes de compilar | Aplicación en blanco durante el despliegue |
| Contraseña en sustitución en línea | Valor alterado; falla silenciosa de días |
| Dependencia por URL de CDN | Build roto por la red |
| Afirmación sin fecha | Documentos contradictorios |

## Checklist

- [ ] Pipeline con un job, imagen fija, runtime igual al Dockerfile.
- [ ] Cada etapa descrita como compila, prueba o despliega, con fecha.
- [ ] Suite local completa y línea base de fallos preexistentes declaradas en el PR (si no hay CI).
- [ ] Frontend: compilar en temporal y reemplazar atómicamente.
- [ ] Secretos en bloque `env`, no en línea.
- [ ] Dependencias externas vendorizadas o en feed privado.
- [ ] Archivos de CI muertos eliminados.

## Relacionado

- [protected-branch-policies.md](protected-branch-policies.md), [pr-review-and-merge.md](pr-review-and-merge.md), [release-promotion.md](release-promotion.md), [post-release-validation.md](post-release-validation.md).
- [../03_architecture_patterns/test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md), [../03_architecture_patterns/secrets-management.md](../03_architecture_patterns/secrets-management.md), [../03_architecture_patterns/corporate-network-pitfalls.md](../03_architecture_patterns/corporate-network-pitfalls.md).
