# Patrón: trampas de datos, consultas, caché y rendimiento

Aplica a cualquier backend con una BD relacional, caché y reportes. Reúne las lecciones de datos y de rendimiento que costaron más de una sesión de depuración: consultas que se degradan con el volumen, cachés que guardan basura, sumas que pierden centavos, límites ocultos del framework y mediciones que engañan.

## Consultas

- **`NOT IN` con una subconsulta sin acotar** degrada y devuelve resultados inesperados si hay nulos. Usa `NOT EXISTS` correlacionado.
- **Un N+1 oculto.** El precarga (`preload`/`joinedload`) que corre después de la acción no ayuda a la consulta que ya se ejecutó. Un listado de 1,003 líneas lanzaba unas 9,000 consultas. Mide la cantidad de consultas antes (A), con el arreglo (B) y con variaciones (C), y comprueba que el resultado es idéntico byte a byte.
- **Filtrado de parámetros costoso:** el filtrado de claves permitidas es O(claves por permitidas); con cuerpos grandes pesa más que la BD. Un `index` lineal contra uno por identificador vuelve cuadrática una carga.
- **SQLite no valida claves foráneas, PostgreSQL sí.** Un dato de prueba con ids falsos pasa en uno y falla en el otro (ver [test-suite-hygiene.md](test-suite-hygiene.md)).

## Caché

- **No caches nulos ni vacíos** (`skip_nil`, `.presence`). Una caché de 24 horas guardó la respuesta vacía de un fallo transitorio y la pantalla quedó en blanco todo el día.
- **La clave de caché debe reflejar todas las entradas que cambian el resultado.** Enumera todas (usuario, rol, filtros, idioma, versión) antes de elegir la clave; en las pruebas, la caché debe estar activa, o nunca verás el fallo de clave incompleta.
- **Un resultado degradado no se cachea.** Si una de las fuentes falló y devolviste lo que había, no lo guardes como si fuera completo.

## Números y formatos

- **Floats en sumas de dinero** acumulan error: usa decimal o enteros de la unidad menor.
- **Un límite de partes de multipart** (por ejemplo 128) se rompe antes de llegar al controlador. Configura el límite en un initializer y maneja el error con `rescue_from`, devolviendo un mensaje al usuario.
- **Un certificado autofirmado** no es motivo para desactivar la verificación TLS; solo con autorización explícita, acotada y documentada.
- **Un volcado producido con un cliente más nuevo que el servidor** no se pudo restaurar. Fija la mayor del cliente a la del servidor y prueba la restauración: un respaldo que nunca se restauró no es un respaldo.

## Reportes en JVM

Un contenedor de reportes se quedó sin memoria porque heap más off-heap superaban el límite de Docker. Se fijó el heap por debajo del límite (por ejemplo 2048 MB con un límite de 3072 MB), se añadió `HEALTHCHECK` y una limpieza programada de temporales. Regla: el límite del contenedor debe cubrir heap, off-heap y temporales.

## Rendimiento: perfila antes de optimizar

- La BD estaba por debajo del 1 % del tiempo; el costo real era CPU en código del framework. Optimizar consultas habría sido trabajo perdido.
- Usa dos métricas: el tiempo y una estable como el **conteo de objetos asignados**, que no depende del ruido del equipo.
- No publiques una cifra tras una sola ronda: repite y reporta rango.
- Verifica que el optimizado devuelve lo mismo (equivalencia byte a byte) antes de celebrar el cambio.

## Ejemplo real (caso B)

El guardado de una orden con más de mil líneas tardaba decenas de segundos. El perfil mostró que casi no había tiempo en BD y que el cuello era un N+1 con la precarga colocada después de la acción más un filtrado de parámetros cuadrático. Se corrigió en dos pasos medidos por conteo de objetos, con equivalencia verificada. La mejora bajó el tiempo lo bastante para que la mayoría de guardados dejaran de caer en el tiempo de espera del perímetro (ver [save-status-zero-verification.md](save-status-zero-verification.md)).

## Cómo medir sin engañarte

| Medición | Para qué sirve | Cuidado |
|---|---|---|
| Número de consultas por petición | Detectar N+1 | Cuenta también las de precarga |
| Objetos asignados | Comparar optimizaciones sin ruido | No refleja I/O |
| Tiempo total (mediana de varias rondas) | Experiencia real | Varía con la carga del equipo |
| Tiempo en BD contra tiempo en aplicación | Decidir dónde optimizar | Mide en el mismo punto siempre |

Antes de publicar una mejora: tres rondas, rango reportado, equivalencia del resultado comprobada y una nota de qué datos se usaron.

## Reglas para respaldos

- Un respaldo se considera válido solo después de una restauración probada en un entorno aparte.
- Nombra el cliente de volcado y su versión mayor en la documentación del servidor.
- Conserva más de una generación y verifica el tamaño contra la anterior.

## Checklist corto

- [ ] ¿Las exclusiones sobre subconsultas usan `NOT EXISTS` correlacionado?
- [ ] ¿Medí cantidad de consultas antes y después y verifiqué equivalencia de resultado?
- [ ] ¿La caché excluye nulos, vacíos y resultados degradados, y su clave cubre todas las entradas?
- [ ] ¿Las sumas de dinero usan decimal?
- [ ] ¿Los límites de framework (multipart, tamaño de cuerpo) están configurados y manejados?
- [ ] ¿El cliente de volcado coincide con la mayor del servidor y la restauración está probada?
- [ ] ¿Perfilé antes de optimizar y repetí la medición?

## Checklist de revisión de un reporte o listado nuevo

- La consulta tiene límite y orden determinista.
- Las columnas que filtran o unen tienen índice, comprobado con el plan de ejecución.
- El volumen se probó con datos del tamaño real, no con cinco filas.
- Un resultado vacío por error y uno vacío por falta de datos se distinguen.

Relacionado: [orm-serialization-safety.md](orm-serialization-safety.md), [external-integration-safety.md](external-integration-safety.md).
