# Plantilla: Plan de pruebas integrales comparativo (versión nueva vs versión vigente)

> **Cuándo usarla:** para validar una migración del cliente (framework de UI, librería de componentes, salto de varias versiones mayores) comparando el ambiente de desarrollo con la versión nueva contra el ambiente previo con la versión vigente. **Quién la llena:** quien lidera la migración; el dueño decide las diferencias que se dejan. Método detallado: [ui-parity-testing.md](../04_workflows/ui-parity-testing.md). Resultados: [integrated-comparison-test-results-template.md](integrated-comparison-test-results-template.md).

Nombre de archivo sugerido: `PLAN_Pruebas_Integrales_<nuevo>_vs_<vigente>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# PLAN: Pruebas integrales [versión nueva] vs [versión vigente]

## 1. Objetivo
[Demostrar que el cliente migrado se comporta y se ve como el vigente, salvo diferencias clasificadas y aceptadas.]

## 2. Qué cambia (y la prueba de que solo cambia eso)
- Cambia: [capa de cliente, librería de UI, versión del framework].
- **No cambia:** el backend. Prueba: script de diff entre ramas del backend con **0 commits de diferencia**. Así toda diferencia observada se atribuye a la migración.
- Salida del script pegada aquí: [comando y resultado].

## 3. Checklist antes de empezar
- [ ] Versiones desplegadas verificadas en **ambos** lados (commit o hash del bundle).
- [ ] Los datos difieren entre ambientes: se compara comportamiento y apariencia, **no cifras**.
- [ ] Mismas credenciales, mismo navegador, mismos tamaños de ventana ([1440x900], [1100x700], [768], [móvil]).
- [ ] Los **tres tipos de sesión** del producto: [interno], [autoservicio externo], [interno con perfil externo].
- [ ] Limpieza de lo creado durante la prueba.

## 4. Método de comparación
| Pantalla o flujo | Sesión | Vigente | Nuevo | Diferencia | Clasificación | Evidencia |
|---|---|---|---|---|---|---|

Por cada flujo:
- **Consola:** códigos de error propios del framework nuevo y avisos de obsolescencia.
- **Red:** mismas llamadas, mismos códigos y mismas cargas útiles.
- **Funcional:** el flujo completo, incluidos errores y estados vacíos.
- **Estilos computados:** `getComputedStyle` de los elementos sospechosos en ambos lados (tabla `elemento | propiedad | vigente | nuevo`). Una regla CSS candidata se **valida inyectándola** en el ambiente nuevo antes de escribirla en el código.

## 5. Clasificación de cada diferencia
| Clase | Significado | ¿Bloquea? |
|---|---|---|
| **Defecto** | algo no funciona | sí |
| **Regresión visual** | se ve distinto sin razón | sí, salvo decisión del dueño |
| **Esperada** | consecuencia del framework o de una mejora acordada (cita la causa) | no |
| **Mejora** | se ve mejor; se anota | no |

## 6. Matriz A-I
| Bloque | Qué cubre |
|---|---|
| A | Plataforma y arranque (carga, rutas, errores de consola) |
| B | Autenticación y tipos de sesión |
| C | Navegación y menús |
| D | Listados y tablas (orden, filtros, paginación, scroll virtual) |
| E | Formularios y validaciones |
| F | Diálogos y notificaciones |
| G | Flujos principales de negocio |
| H | Rendimiento percibido |
| I | Accesibilidad y responsive |

## 7. Qué cuenta como mejora de UI
[Criterios: se anota, no bloquea ni se corrige en esta migración.]

## 8. Cierre
- Cada defecto = una **Task** bajo el work item de la migración, con `archivo:línea` de la causa probable, horas y PR.

## 9. Criterios de salida
- Cero defectos funcionales abiertos.
- Todas las diferencias visuales clasificadas, con decisión del dueño en las que se dejan.

## 10. Fuera de alcance
```

---

## Reglas de llenado

- **Primero prueba que el backend es idéntico.** Sin esa prueba no sabes si una diferencia viene de la migración o del servidor.
- Compara con los tres tipos de sesión: la sesión determina menús, permisos y carga de datos; un flujo bueno para un tipo puede fallar para otro. Nunca uses el id de usuario como condición de carga en las pruebas.
- Una diferencia visual se mide (estilos computados) o se captura; «se ve parecido» no es evidencia. Las capturas son solo del panel y sin datos reales.
- Los tamaños de ventana y el navegador se fijan una vez y se repiten en todas las pasadas.
- Valida una regla CSS inyectándola antes de abrir el PR: evita ciclos de PR por prueba y error.
- Lo que no se puede probar en el ambiente (datos que solo existen en otro) se declara fuera de alcance.

## Relacionado
[integrated-comparison-test-results-template.md](integrated-comparison-test-results-template.md) · [visual-review-template.md](visual-review-template.md) · [ui-parity-testing.md](../04_workflows/ui-parity-testing.md) · [ui-parity-validation skill](../../skills/ui-parity-validation/SKILL.md)
