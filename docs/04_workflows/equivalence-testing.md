# Flujo: prueba de equivalencia (golden master) con el código real de dos ramas

Cómo demostrar que una optimización o un refactor no cambia el comportamiento: ejecutar el **código real**
de la rama base y de la rama candidata sobre los mismos escenarios y casos reales, y comparar la respuesta
y el estado persistido. Incluye cómo usar la misma estrategia para planear una migración por olas.

## Propósito

Sustituir el «creo que no cambia nada» por una cifra auditable: casos totales, casos idénticos y casos no
cubiertos, con la razón de lo no cubierto. Es la red de seguridad de los cambios de rendimiento y de las
migraciones, donde las pruebas unitarias existentes no demuestran equivalencia.

## Cuándo aplica

- Optimización de una operación crítica (guardado, generación de archivos, listados) que no debe cambiar su
  resultado.
- Refactor de una capa de acceso a datos o de validación.
- Migración por olas de una plataforma, donde cada ola debe mantener el comportamiento.

## Precondiciones

- Una copia saneada de los datos en un ambiente local o de desarrollo (nunca producción ni un ambiente
  compartido cargado).
- Las dos ramas disponibles para ejecutarse lado a lado (dos worktrees o dos contenedores).
- Una forma de ejecutar una petición completa de principio a fin (la misma que envía el cliente real) y de
  leer el estado persistido de todas las tablas implicadas.

## Pasos

1. **Vuelca el código de ambas ramas y ejecuta ese código.** No uses módulos de prueba que se activan por
   una bandera: no prueban lo que vas a fusionar. La rama base y la candidata se ejecutan tal cual.
2. **Define escenarios fijos** de la petición bajo prueba. Una lista típica (unos quince):
   - sin cambios; editar un campo; quitar líneas; reordenar; línea nueva; línea tomada de otro registro;
   - datos inválidos (espera un rechazo de validación); id inexistente; claves extra;
   - arreglos u objetos donde se espera un escalar; respuesta mínima;
   - la forma **exacta** que envía la interfaz real.
3. **Elige la muestra por tamaño y rareza.** Los registros más grandes, con series, con adjuntos, de tipos y
   estados distintos, más algunos al azar. La muestra debe incluir lo raro: ahí se esconden las diferencias.
4. **Cada caso corre en una transacción no unible que se revierte.** Así el rollback interno del controlador
   se comporta como en producción y la base local queda intacta. Fija una **semilla** aleatoria.
5. **Compara respuesta y estado persistido.** Respuesta HTTP (código y cuerpo) y todas las tablas
   implicadas, caso por caso.
6. **Corrida de control.** El mismo código contra sí mismo debe dar **0 diferencias** antes de creer en el
   banco. Si da diferencias, el banco es no determinista: corrígelo primero.
7. **Normaliza lo no determinista**: marcas de tiempo, ids de secuencias (no se revierten con el
   rollback), URLs firmadas con expiración, colecciones sin orden definido. Documenta cada normalización.
8. **Para archivos de formato fijo** (ancho fijo, binarios): comparación byte a byte con y sin el cambio.
9. **Informa y declara.** Casos totales, idénticos, desglose por tipo de respuesta y **casos no cubiertos**
   con el motivo (p. ej. entidades cuya base externa no era accesible).

## Informe modelo

| Métrica | Valor |
|---------|-------|
| Casos totales | N (cientos) |
| Idénticos | N de N |
| Con respuesta exitosa | n1 |
| Con rechazo de validación | n2 |
| No cubiertos | k, con motivo |
| Corrida de control | 0 diferencias |
| Normalizaciones aplicadas | marcas de tiempo, ids de secuencia, URLs firmadas |

Un informe que dice «todo idéntico» sin declarar lo no cubierto no es un informe de equivalencia.

## Plan de migración por olas con estrategia de equivalencia

Para una migración grande se escribe un plan con la plantilla
[migration-waves-plan-template.md](../02_governance_templates/migration-waves-plan-template.md): inventario
verificado (cada cifra con su fuente), principios, olas con tamaño (S, M, L, XL) y dependencias, estrategia
de equivalencia, riesgos, liberación y reversa, mantenimiento durante la migración y backlog sugerido.

La estrategia de equivalencia de cada ola define: qué se compara (respuestas, estado, archivos), con qué
muestra, qué se normaliza y qué criterio cierra la ola (0 diferencias no explicadas). Las olas posteriores
reutilizan el banco; cada ola añade escenarios para lo que introduce.

## Verificación

- La corrida de control da 0 diferencias.
- El banco ejecuta el código real de las dos ramas, verificado por el commit de cada lado.
- El informe publica totales, idénticos, por tipo de respuesta y no cubiertos.
- Los escenarios incluyen errores de validación, no solo casos felices.

## Ejemplo real (ecosistema multi-repo)

Para una optimización de guardado de registros grandes se compararon la rama base y la optimizada con una
quincena de escenarios sobre decenas de registros reales de una copia saneada. Resultado: todos los casos
idénticos, separados entre respuestas exitosas y rechazos de validación, con un puñado de registros no
cubiertos porque su base externa no era accesible. Los ids de secuencia y las URLs firmadas se normalizaron.
Para un generador de archivos de ancho fijo la comparación fue byte a byte con y sin precarga.

## Errores frecuentes

- Probar un módulo activado por bandera en vez del código de cada rama.
- Saltarse la corrida de control: un banco que no es determinista produce falsas alarmas o falsa calma.
- Muestra solo de casos típicos.
- Comparar solo la respuesta y no el estado persistido.
- No declarar lo no cubierto.
- Dejar transacciones sin revertir en una base compartida.

## Checklist

- [ ] Código real de ambas ramas, no módulos por bandera.
- [ ] Escenarios fijos, con errores y con la forma exacta del cliente real.
- [ ] Muestra por tamaño y rareza; semilla fija.
- [ ] Transacción no unible con rollback por caso.
- [ ] Respuesta y estado persistido comparados.
- [ ] Corrida de control con 0 diferencias.
- [ ] Normalizaciones documentadas; no cubiertos declarados.

## Relacionado

- [performance-investigation.md](performance-investigation.md)
- [migration-waves-plan-template.md](../02_governance_templates/migration-waves-plan-template.md)
- [ui-parity-testing.md](ui-parity-testing.md)
- [test-data-and-environments.md](test-data-and-environments.md)
- `../03_architecture_patterns/db-engine-migration.md`
- `../../skills/verify-before-claiming/SKILL.md`
