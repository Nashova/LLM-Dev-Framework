# Patrón: seguridad al integrar bases y sistemas externos

Aplica a cualquier módulo que lee o escribe en una base de datos o un sistema que no administras (otro motor, otro equipo, un sistema heredado) a través de un servicio de conexiones compartido. Reúne las reglas que evitaron, o habrían evitado, incidentes reales: nombres inventados, inyección, truncamiento silencioso, escrituras parciales y «solo lectura» que no lo era. Extiende [verify-external-assumptions.md](verify-external-assumptions.md) con el detalle de consultas y escrituras.

## 1. La estructura sale del sistema real, no del documento de diseño

Los nombres de columna, el tipo y la nulabilidad se obtienen del catálogo de información del motor (`INFORMATION_SCHEMA.COLUMNS` o equivalente), consultado en vivo. En un caso real la primera versión de un módulo traía cuatro columnas con mayúsculas equivocadas y catorce NOT NULL tratadas como opcionales; todo salió de un diseño escrito de memoria. Los valores por omisión de las columnas NOT NULL salen de la distribución real de los datos, no de lo que «parece razonable».

- Un nombre de columna heredado es una afirmación histórica, no una descripción: dos pares de columnas parecidos («método» y «factor») hicieron que se escribiera un factor equivocado.
- Una discrepancia entre tablas no es necesariamente un bug; confirma cuál es la fuente de verdad antes de «corregirla».
- Distingue `False` de «ausente»: comprueba la presencia de la clave.
- Un valor centinela puede confundirse con dato real; documenta cuáles existen.
- Dimensiona una regla de negocio con una consulta antes de proponerla, y confirma la clasificación con la lista real de valores.

## 2. Parámetros enlazados, nunca interpolación

Todo valor que no sea un literal fijo de tu propio código viaja por `params=`, nunca por f-string. Se encontraron inyecciones en ocho sitios.

- Los **identificadores** (nombres de tabla o columna) solo se interpolan si son literales fijos de tu archivo.
- Las listas se construyen como `:p0, :p1, ...` y los valores se pasan en `params`.
- Se verifica con un doble en memoria que solo puede leer los valores a través de `params`: si el SQL trae el dato inline, la prueba falla.
- Usa el constructor de SQL totalmente calificado de la librería para que el motor haga el enlace.
- Una consulta de «solo lectura» filtrada por la primera palabra se evade; la garantía real es la opción de sesión (`default_transaction_read_only=on`) y un rol realmente de solo lectura, no un superusuario. Verifica que la regla «sin lectura» devuelva un resultado distinto de cero.

## 3. Trampas del ejecutor de consultas compartido

- **Truncamiento silencioso:** sin `limit` explícito, el ejecutor corta en 100 filas y no avisa. Tanto la consulta de datos como la de conteo necesitan límites explícitos.
- **`TOP n` interno** rompe el envoltorio de paginación y puede devolver cero filas sin error (según el motor). Pagina con el mecanismo del ejecutor.
- **Sentencias no SELECT** (ejecutar un procedimiento) se tratan como DML y descartan el conjunto de resultados; hace falta una opción (`fetch_result`) para recuperarlo.
- **Escribir solo por la función DML** (la que abre transacción con `begin()`), nunca por la de SELECT: la segunda hace rollback silencioso.
- **POST con `model_dump()` completo; PUT/PATCH con `exclude_unset=True`.** Un POST con `exclude_unset` omite columnas NOT NULL con default de aplicación.
- **Dos tiempos de espera independientes** (driver y HTTP). Ajusta ambos y aísla en proceso aparte las consultas que superen el global.

## 4. Escrituras en varias tablas o servidores sin transacción real

Cuando la transacción distribuida no es viable (un BEGIN explícito promueve a distribuida y falla; se trabaja en autocommit), la consistencia es responsabilidad del código:

1. Define el orden de escritura y la acción compensatoria de cada paso.
2. Ante un fallo parcial, ejecuta la compensación.
3. Si la compensación también falla, responde un error de escritura parcial (HTTP 409) que diga **exactamente qué se escribió y qué no**, para que un humano repare.
4. Haz una validación previa (pre-flight) antes de un UPDATE masivo: cuántas filas afecta, contra qué clave.
5. Prefiere conexión directa a servidor vinculado cuando el vinculado fuerza la distribución; fuerza la base inicial correcta (por ejemplo `master`) y normaliza mayúsculas en ambos extremos.

## 5. Precedencia declarada entre fuentes

Cuando un dato existe en varias fuentes (maestro, local, plantilla), declara en un documento cuál manda para qué campo. Ejemplo: el maestro manda en descripciones, unidades y clasificación; la plantilla manda en factores de conversión. No «corrijas» el dato local si la fuente de verdad está en otro sistema: un UPDATE a la copia local se ignoró porque el código leía el sistema externo, que lo recalculaba al guardar. La clasificación de negocio vive en **una** función.

## 6. Entornos, secretos y conexiones

- Diccionario de entornos con tres invariantes: el valor por omisión es producción (nunca el de pruebas por accidente), nunca se mezclan entornos en una misma operación, un entorno desconocido es un error explícito.
- Codifica en URL el usuario y la contraseña de las cadenas de conexión.
- En la interfaz enmascara las contraseñas y recupera el secreto real en el backend; una prueba de conexión con un borrador sin guardar necesita su propio resolutor.
- Cierra los túneles en `finally`. No lances N consultas por SSH al listar: una sola.
- Una consulta peligrosa se ejecuta con la herramienta de solo lectura prevista para scripts.
- Compatibilidad: si debes escribir en dos formatos durante una transición (escritura doble), documenta cuándo termina.
- Un certificado autofirmado no justifica desactivar la verificación TLS sin autorización explícita.

## Ejemplo real (caso A)

Un módulo de sincronización tenía una consulta con valores interpolados, un listado que cortaba en 100 filas sin avisar y una escritura en dos servidores sin compensación. Se corrigieron en este orden: parámetros enlazados con prueba de doble en memoria, límites explícitos en datos y conteo, y compensación con error 409 que enumera lo escrito. La estructura de las tablas se validó contra el catálogo real y las diferencias se documentaron como decisiones, no como bugs.

## Checklist corto

- [ ] ¿Nombres y nulabilidad salen de una consulta en vivo al catálogo?
- [ ] ¿Todo valor no fijo va por `params=` y hay prueba de que ningún dato va inline?
- [ ] ¿Cada consulta de listado tiene límite explícito y no usa `TOP` interno?
- [ ] ¿Las escrituras usan la función DML y los POST el `model_dump()` completo?
- [ ] ¿Las escrituras multi-sistema tienen compensación y error de escritura parcial?
- [ ] ¿La precedencia entre fuentes está documentada y la clasificación vive en una función?
- [ ] ¿La «solo lectura» está garantizada por el motor y no por un filtro de texto?
