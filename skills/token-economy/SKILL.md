---
name: token-economy
description: Reducir el gasto de contexto y tokens antes de leer o ejecutar algo costoso. Úsala cuando vayas a leer un archivo de más de unas 300 líneas, correr una suite, un build o un envío largo, lanzar un agente de exploración amplio, parchear código, retomar una sesión, o cuando el usuario diga "gasta menos tokens", "esto se está volviendo caro", "no leas todo". NO la uses como excusa para no verificar: ahorrar contexto nunca justifica afirmar sin leer.
---

# Economía de tokens

En una medición sobre una sesión larga, cerca del 78 % del costo venía de lecturas completas con `cat` o
`sed`, salidas sin filtrar de herramientas ruidosas y fallos de comillas con heredocs. El costo está en la
**rutina repetida**, no en el trabajo: se ataca comprimiendo las 3 o 4 rutinas mayores.

## 1. Mapa antes de leer

- Un archivo de más de 300 líneas no se lee completo. Corre
  `python scripts/file-map.py <archivo>` (clases, funciones o encabezados con rango de líneas) y lee solo el
  tramo con `offset` y `limit`. Un archivo de ~20,000 tokens se resume en ~100.
- Para ubicar algo, `grep -n` con el patrón, no leer el archivo.
- Para barrer el repo en busca de candidatos: `file-map.py --scan <dir> --min-lines 300`.
- No releas lo que acabas de editar: la herramienta de edición ya confirmó el cambio.
- Si un archivo se lee una y otra vez, su contenido estable debe vivir en una referencia compacta (ver 6).

## 2. Procesos largos: segundo plano y sin sondeo

- Suites completas, builds y envíos se lanzan **en segundo plano** y se espera la notificación de fin. Los
  bucles de `sleep` y los «¿ya terminó?» gastan tokens (en un caso, más de mil consultas innecesarias).
- Ante un fallo, busca solo el nombre de la prueba (`grep FAILED` sobre el log), no abras el log entero.
- No lances scripts de PowerShell desde Bash con `&`: se pierden la salida y el aviso de fin.

## 3. Salida corta por diseño

- Envuelve lo ruidoso con `scripts/compact-run.sh -- <comando>`: guarda todo en un archivo y muestra el
  código de salida **real**, el total de líneas, la cola y las líneas con fallos.
- Toda herramienta de uso frecuente necesita modo conciso por defecto y log completo a archivo.
- Las verificaciones imprimen conteos y el dato que prueba el cambio, nunca listas completas. Corta con
  `head` o con rebanadas dentro del script.
- Lectura de PR, builds y comentarios: resumen compacto, no JSON crudo (decenas de miles de tokens).

## 4. No despachar un agente amplio para algo ubicable

- Si con 1 o 2 `grep` sabes en qué archivos vive lo que buscas, lee directo con rangos. Un agente de
  exploración con «sé exhaustivo» consumió más de cien mil tokens y luego hubo que releer los mismos
  archivos para escribir el código.
- Reserva agentes para exploración de alcance genuinamente incierto, y acota el pedido.
- Antes de investigar «cómo se registra un módulo», busca la receta en el playbook. Si no existe, investiga
  **y agrégala** en el mismo commit: lo que se reconstruyó dos veces se vuelve receta con código.

## 5. Parches por archivo, no por heredoc

Escribe un `.py` corto con la herramienta de archivos y úsalo con `scripts/patchlib.py` (ancla única,
fin de línea preservado, diff en seco). Nunca heredoc con comillas. Corre de inmediato las pruebas del
archivo parcheado.

## 6. Contexto fijo y sesiones

- El archivo de entrada de la IA se carga en cada sesión y tras cada compactación: mantenlo corto (un caso
  real pasó de ~35 KB a ~14 KB), con reglas, flujo, checklist y enlaces; el detalle va a una referencia.
- Apaga plugins y conectores que el proyecto no usa: cada uno carga descripciones en el contexto.
- Al retomar, un solo comando de estado (rama, cambios, PRs), no cinco sueltos.
- Una sesión por work item o lote; después de fusionar, sesión nueva con el handoff.
- Pruebas dirigidas mientras desarrollas; la suite completa la corre el script de envío. Limita workers en
  máquinas con poca RAM.
- Las pruebas en vivo en el navegador solo cuando el cambio es visual y la persona no puede verificarlo.

## Antipatrones

- Releer 100 veces el mismo manual en vez de dejar su dato estable en una referencia corta.
- Imprimir listas largas para «ver que funcionó».
- Reescribir un archivo completo para cambiar tres líneas.
- Ahorrar leyendo menos y luego afirmar lo que no viste (`verify-before-claiming`).

## Checklist

- [ ] Mapa generado antes de leer un archivo largo; solo se leyó el tramo.
- [ ] Procesos largos en segundo plano, sin sondeo, con salida compacta.
- [ ] Ningún agente amplio para algo que dos `grep` resolvían.
- [ ] Parches por archivo; pruebas dirigidas tras cada uno.
- [ ] Lo estable que se reinvestigó quedó en una referencia.

## Relacionado

- `docs/00_philosophy/token-economy-and-context.md`
- `docs/00_philosophy/why-scripts-not-instructions.md` y `docs/00_philosophy/working-with-small-models.md`
- `scripts/file-map.py`, `scripts/compact-run.sh`, `scripts/patchlib.py`
- `skills/windows-shell-safety/SKILL.md` y `skills/session-handoff/SKILL.md`
