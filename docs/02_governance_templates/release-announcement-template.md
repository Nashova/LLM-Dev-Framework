# Plantilla: Comunicado de liberación (cliente e interno) y evidencia de bug

**Cuándo usarla:** después de cada liberación a producción que cambie algo que los usuarios noten. Hay **dos plantillas vivas** (cliente e interna) que se **sobrescriben en cada release**: no guardan histórico, el historial lo guarda Git.
**Quién la llena:** quien prepara el release, con apoyo de una sesión de IA que sigue la skill del proyecto; la revisa el equipo y la envía una persona.

Proceso completo en [comunicaciones de release](../04_workflows/release-communications.md); la promoción en sí está en [release-promotion](../04_workflows/release-promotion.md) y la comprobación posterior en [post-release-validation](../04_workflows/post-release-validation.md).

---

## Reglas fijas

1. Se escribe en **el idioma del cliente**; la conversación con el equipo, en el del equipo.
2. **Firma única de equipo**: sin nombre ni cargo de una persona.
3. Se envía **después del merge y del despliegue**, desde una cuenta que no recibe respuestas (el texto lo dice).
4. **Sin fecha ni horario** («una nueva versión se ha publicado»). Sin IDs de work items, números de PR, nombres de rama o de archivo, ni jerga técnica.
5. **Dos audiencias:** lo que el cliente no ve no va en su correo; lo interno va solo en la versión interna.
6. No se comunican funciones **apagadas** en producción ni reglas que el negocio **no confirmó**.
7. **Solo se afirma lo verificado en el diff real** de la rama que se libera, no en los títulos de los PR.
8. Contacto de soporte distinto por audiencia.

**Qué va:** lo que el usuario nota (pantallas, mensajes, rendimiento perceptible, archivos generados) y los cambios de comportamiento que afectan cómo trabaja. **Qué no va:** pruebas, CI/CD, migraciones, refactors sin efecto visible, funciones apagadas, reglas sin confirmar.

---

## Esqueleto de la plantilla de cliente

Solo el contenido entre los marcadores se publica; debajo van las notas para quien envía.

```markdown
<!-- SEND-START -->
Asunto: [Producto]: nueva versión disponible

Hola,

Se ha publicado una nueva versión de [producto].

**Novedades y mejoras**
- [Qué puede hacer ahora el usuario, en sus palabras.]

**Correcciones**
- [Qué dejó de fallar, descrito por el síntoma que el usuario veía.]

**Qué podrías notar**
- [Cambio de comportamiento, texto o tiempo que afecte su forma de trabajar y qué hacer.]

Si tienes dudas, escribe a [contacto del cliente].
Este mensaje se envía desde una cuenta que no recibe respuestas.

Saludos,
[Equipo de producto]
<!-- SEND-END -->
```

Usa solo las secciones que apliquen. Cada punto describe un efecto para el usuario, no una implementación.

## Esqueleto de la plantilla interna

```markdown
<!-- SEND-START -->
Asunto: [Producto] - Release [etiqueta]: resumen para el equipo

**Qué cambia, por rol**
- [Rol de soporte]: [qué notará y qué responder si preguntan].
- [Rol de operación]: [qué cambia en su flujo].

**Qué pedir a los usuarios**
- [Acción concreta: recargar, volver a iniciar sesión, probar X y reportar].

**Riesgos y qué vigilar**
- [Síntoma esperable, cómo distinguirlo de un error, a quién escalar].

Contacto interno: [canal].
<!-- SEND-END -->

---
## Notas para quien envía (NO se envían)
- Work items y PR de origen: [lista; aquí sí pueden ir IDs].
- Qué se dejó fuera y por qué: [funciones apagadas, reglas sin confirmar].
- Qué confirmar antes de enviar: [despliegue verificado, filtros de destinatarios].
```

---

## Flujo de 9 pasos

1. **Reunir hechos** con un script de solo lectura: por repositorio, commits de la rama de pruebas que no están en la de producción, PR de promoción abierto y work items enlazados.
2. **Leer el diff real** y decidir qué ve cada audiencia.
3. **Actualizar las dos plantillas** (la skill del proyecto guía al asistente).
4. **Validar con un script**: firma, idioma, ausencia de fechas, IDs y marcadores, aviso de no-reply, contacto correcto y que el correo de cliente no contenga contenido interno. Si el script falla, no se avanza.
5. **Revisión del equipo.**
6. **Esperar** el PR de promoción completado y el despliegue, y confirmarlo.
7. **Publicar** las plantillas en la herramienta de envío con un token de servicio, solo tras pasar la validación; debe ser idempotente («sin cambios» al repetir).
8. **Enviar desde la herramienta**, solo con producción desplegada, con filtros y vista previa. El envío es **real e irreversible**; si la herramienta no tiene modo de prueba, quita los filtros y agrega solo tu propia dirección para probar. Lo envía una persona.
9. **Dejar las plantillas actualizadas** en el repositorio.

## Errores frecuentes

| Error | Remedio |
|---|---|
| Incluir algo que el cliente no ve | el validador lo detecta; muévelo a la versión interna |
| Anunciar algo que ya existía | compara contra la rama de producción |
| Fecha, ventana o IDs | el validador los rechaza |
| Dejar contenido del release anterior | reescribe completa cada vez |
| Enviar antes del despliegue | paso 6 obligatorio |
| Editar la plantilla a mano en la herramienta | la siguiente publicación la sobrescribe; edita en el repositorio |
| Probar con filtros activos y mandar a usuarios reales | quita filtros y deja solo tu dirección |
| Firmar con un nombre | firma de equipo |

Si cambian las reglas, actualiza **juntos** el README del proceso, las dos plantillas, el script de validación y la skill.

---

## Anexo: evidencia de un bug reportado

**Estructura:** una carpeta por incidente, **fuera del repositorio**, con la evidencia cruda que acompañó el reporte.

```
<carpeta-de-evidencias>/<Error AAAAMMDD descripción>/
├── respuesta.json        respuesta del servicio
├── cabeceras.txt         cabeceras de petición y respuesta
├── estado-pantalla.json  estado de la pantalla en el momento
└── descripcion.txt       lo que reportó el usuario
```

Reglas: la carpeta vive fuera del repositorio a propósito (puede contener tokens reales); **su contenido no se copia** a documentos ni a PR; no lleva datos reales de clientes en nada que se versione. El análisis va en un [diagnóstico de incidente](incident-diagnosis-template.md) que **referencia la carpeta, no su contenido**.

## Reglas de llenado

1. Escribe cada punto desde lo que el usuario ve; si no puedes decirlo sin nombrar un módulo interno, probablemente va a la versión interna o no va.
2. Verifica cada afirmación contra el diff de la rama que se libera.
3. Una función apagada o sin confirmación del negocio no se menciona, aunque esté en el código.
4. Errores típicos: reutilizar el comunicado anterior; copiar títulos de PR; enviar sin la validación; dar horarios de despliegue.
