# Plantilla: Paquete de medición de carga (solo lectura)

**Cuándo usarla:** cuando necesitas medir el comportamiento de un servidor o servicio al que **no tienes acceso** y otra persona (o una sesión de IA con acceso) puede ejecutar la medición por ti. El paquete es autosuficiente: lo recibe quien ejecuta, corre scripts y consultas de solo lectura y devuelve los resultados en un formato fijo.
**Quién la llena:** quien diseña la medición (el autor). Quien ejecuta solo llena la plantilla de resultados (parte B).

Se entrega como un ZIP con la fecha en el nombre: `Paquete_<tema>_<AAAA-MM-DD>.zip`. Sirve de insumo para la [evaluación de infraestructura](infrastructure-evaluation-template.md) y se enmarca en el flujo de [investigación de rendimiento](../04_workflows/performance-investigation.md).

## Estructura del paquete

```
Paquete_<tema>_<AAAA-MM-DD>.zip
├── 00_MAESTRO.md          qué se pide, reglas, hipótesis, entregable   (parte A)
├── 02_Scripts/            solo lectura; ninguno imprime secretos
├── 03_Consultas/          SQL o comandos de solo lectura, cada uno con "Cómo leer el resultado"
└── 04_Plantilla/          formato del resultado que debe volver        (parte B)
```

Los secretos (contraseñas, tokens, cadenas de conexión) **nunca viajan en el paquete**: el ejecutor usa los suyos.

---

## Parte A. Documento maestro (`00_MAESTRO.md`)

### A1. Qué se le pide a quien ejecuta
<!-- 3-5 líneas: qué debe correr, en qué máquinas, cuánto tarda, qué debe devolver y en qué plazo. -->

### A2. Reglas innegociables
- Solo lectura: ningún script modifica configuración, datos ni procesos.
- No imprimir ni copiar secretos en la salida ni en el resultado.
- «Sin lectura» **nunca** se rellena con 0: si una medición no se pudo tomar, se escribe `sin lectura` y el motivo.
- Un promedio no es un pico: cada métrica declara si es promedio, máximo o percentil, y sobre qué ventana.
- Separar lo **medido** de lo **estimado**; toda cifra estimada se marca «estimación».
- <!-- Reglas propias de este entorno: ventanas de mantenimiento, horario en que no se debe medir, etc. -->

### A3. Topología verificada
<!-- Tabla: componente | máquina o contenedor | rol | cómo se verificó (configuración, pipeline, inventario). -->

| Componente | Dónde corre | Rol | Verificado por |
|---|---|---|---|
| [componente] | [host/contenedor] | [rol] | [configuración / inventario] |

### A4. Hipótesis a confirmar o descartar

| # | Hipótesis | Qué medir | Herramienta (script o consulta) | «Se confirma si…» |
|---|---|---|---|---|
| H1 | [p. ej. la memoria se agota en el pico de la mañana] | [uso de memoria y swap por minuto] | [`02_Scripts/mem.sh` (ejemplo)] | [el swap supera X % durante más de Y min] |
| H2 | [hipótesis] | [métrica] | [herramienta] | [umbral] |

Cada hipótesis termina en uno de tres estados: **confirmada**, **descartada** o **sin lectura**.

### A5. Qué NO cubre la medición
<!-- Límites del monitor o de los scripts: qué métricas no ven, qué ventanas no cubren, qué procesos ajenos no se pueden aislar. -->

### A6. Modelo de proyección y supuestos
<!-- Cómo se proyecta el crecimiento con estas mediciones. Lista de supuestos a reemplazar cuando lleguen los datos reales (tasa de crecimiento, concurrencia, tamaño medio de carga). -->

### A7. Prueba de carga sintética (opcional)
- Solo en el ambiente de QA y con **autorización expresa** de quien administra el ambiente.
- Condiciones de parada: [p. ej. memoria libre < X %, errores 5xx > Y %, latencia > Z s sostenida]. Si se cumple una, se detiene sin esperar confirmación.
- Rampa: [escalones de carga y duración de cada uno].
- Qué se mide en cada escalón y dónde se anota.

### A8. Entregable esperado
<!-- Plantilla de resultados completa (parte B) + salidas crudas en anexos, en un solo archivo comprimido. -->

### A9. Contexto que afecta la lectura
<!-- Eventos del periodo medido: despliegues, cargas masivas, mantenimiento, picos conocidos de uso. Sin esto, un pico se confunde con una anomalía. -->

---

## Parte B. Plantilla de resultados (`04_Plantilla/PLANTILLA_Resultados.md`) (template)

**Fecha y hora de la medición:** [AAAA-MM-DD hh:mm, zona horaria]
**Máquina o servicio:** [nombre lógico, no credenciales]
**Ejecutó:** [rol o persona]
**Ventana medida:** [desde - hasta]

| Hipótesis | Medición | Valor | Unidad | Tipo (prom. / pico / p95) | Estado |
|---|---|---|---|---|---|
| H1 | [métrica] | [valor o `sin lectura`] | [unidad] | [tipo] | [confirmada / descartada / sin lectura] |

### Anomalías observadas
<!-- Lo que apareció y no estaba en las hipótesis. Hora, métrica y valor. -->

### Qué no se pudo medir y por qué
<!-- Cada «sin lectura» con su motivo (permiso, herramienta ausente, ventana sin tráfico). -->

### Anexos
<!-- Salidas crudas por script, con el nombre del script y la hora. Sin secretos. -->

---

## Reglas de llenado

1. Escribe el maestro **antes** de armar los scripts: cada script debe responder una hipótesis de la tabla A4; si no responde ninguna, sobra.
2. Cada consulta de `03_Consultas/` lleva su propia sección «Cómo leer el resultado» (qué valor confirma o descarta qué hipótesis).
3. Revisa los scripts buscando secretos y comandos que escriban antes de comprimir el paquete.
4. Errores típicos: poner 0 donde no hubo lectura; comparar un promedio con un umbral de pico; lanzar la prueba sintética en un ambiente que comparte host con otros equipos; omitir el contexto de eventos (A9) y leer como defecto un pico esperado.
5. Cuando los resultados vuelven, cierra cada hipótesis en el documento de evaluación y registra qué mediciones siguen faltando.
