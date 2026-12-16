---
name: ui-parity-validation
description: Comparar una UI nueva contra la vigente midiendo estilos computados y clasificando cada diferencia. Úsala cuando el usuario diga "valida la migración de la interfaz", "compara con staging", "se ve distinto", "revisa la pantalla nueva", "pruebas integrales de la UI", o tras subir de versión un framework o librería de componentes. NO la uses para diseñar una pantalla desde cero ni para pruebas funcionales de la API.
---

# Paridad de UI: medir, no mirar

Mirar capturas reducidas lleva a malinterpretar botones y espaciados. El método que funciona es medir los
mismos elementos en ambas versiones y comparar números. Lo que no se pudo medir ni provocar se declara.

## Preparación

1. **Prueba que el backend es idéntico** entre ambientes (diff de ramas del backend con 0 commits de
   diferencia). Así toda diferencia observada se atribuye al cambio del cliente.
2. Verifica la versión desplegada en ambos lados (bundle o commit). Los datos difieren entre ambientes:
   compara comportamiento y apariencia, no cifras.
3. Mismas credenciales, mismo navegador y mismos tamaños de ventana (por ejemplo ancho de escritorio, de
   menú compacto, tablet y móvil).
4. **Repite cada flujo con todos los tipos de sesión** del producto (usuario interno, sesión externa sin
   fila en la tabla de usuarios, interno con perfil externo): la sesión cambia menús, permisos y carga.
5. Arma la matriz: lista, detalle, modales, estados vacío y de error, una fila por pantalla o diálogo.

## Por pantalla

1. Extrae con JavaScript `getComputedStyle` de los selectores clave en ambos ambientes (tamaño, color,
   espaciado, tipografía) y llena `elemento | propiedad | vigente | nueva`.
2. Revisa consola (errores específicos del framework nuevo) y red (mismas llamadas, códigos y cargas).
3. Para un arreglo, **inyecta el CSS candidato** en la página nueva y vuelve a medir antes de escribirlo en
   el código. Evita ciclos de PR por prueba y error.
4. Usa capturas solo del panel de la aplicación, sin datos reales, como apoyo y nunca como evidencia única.
   Nunca captures la pantalla completa del sistema.

## Clasificación de cada diferencia

| Clase | Qué es | Efecto |
|---|---|---|
| Defecto | algo no funciona | bloquea |
| Regresión visual | se ve distinto sin razón | se corrige |
| Esperada | consecuencia del framework o de un cambio acordado | se documenta la causa |
| Mejora | se ve mejor | se anota, no bloquea |

Cada defecto es una Task bajo el work item de la migración, con `archivo:línea` de la causa probable. Las
diferencias que el dueño decide dejar se registran como decisión. Cada pasada actualiza el documento y lista
lo que salió «sin diferencias» para no repetirlo. Salida: cero defectos funcionales abiertos y toda
diferencia visual clasificada con decisión.

## Falsos positivos y negativos

- Los toasts desaparecen rápido: dispáralos y mídelos en la misma llamada.
- Las capturas llegan con un fotograma de retraso: espera un par de segundos o toma dos seguidas.
- `innerText` no incluye el valor de los inputs; los inputs de archivo ocultos solo existen tras el clic.
- Las coordenadas de una captura escalada no coinciden con el viewport: usa referencias de elemento.
- Un clic que «no hizo nada» se confirma con la petición de red.
- Un arnés con datos simulados no reproduce lo que ve el usuario: ante «sigue fallando», sospecha del arnés.
- Una medición debe cuadrar aritméticamente (en listas virtualizadas, espaciador = filas x alto de fila).
- Tablas enormes congelan la pestaña: ciérrala y abre otra. Llamadas de más de unos 45 s chocan con el
  timeout; sondea en llamadas cortas.
- Si la sesión caduca, la persona inicia sesión; tú no tocas el formulario de login.

## No verifiques lo que no pudiste provocar

Anota qué se confirmó con medición, qué solo por lectura de código y qué no se pudo provocar (un estado de
error raro, una sesión que no tienes). Eso va en el reporte como «no verificado a ojo», no como «OK». Si
el cambio es visual y la persona lo va a probar igual en su navegador, entrégalo con instrucciones concretas
en vez de gastar capturas.

## Checklist

- [ ] Backend idéntico probado; versiones de ambos lados verificadas.
- [ ] Matriz de pantallas por cada tipo de sesión.
- [ ] Estilos computados medidos; CSS candidato validado por inyección.
- [ ] Cada diferencia clasificada; defectos con Task y causa probable.
- [ ] Lo no verificado y lo no provocable declarado.

## Relacionado

- `docs/04_workflows/ui-parity-testing.md`
- `docs/02_governance_templates/visual-review-template.md`
- `docs/02_governance_templates/integrated-comparison-test-plan-template.md`
- `docs/00_philosophy/honest-reporting-and-verification.md`
- `skills/verify-before-claiming/SKILL.md`
