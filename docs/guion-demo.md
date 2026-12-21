# Guion de la demo · Claude Data sobre Conservas Ardora

Duración orientativa: **6-8 minutos**. Los prompts están pensados para que aparezcan los hallazgos que esconden los datos (ver el [README](../README.md#la-historia-que-esconden-los-datos)).

## Antes de grabar

- [ ] Ejecuta `sql/01_crear_demo.sql` **el día antes** para que los datos lleguen hasta ayer.
- [ ] Revisa el apartado 8 del script y confirma que Sur es la región que peor evoluciona e Internacional la que más crece.
- [ ] Comprueba que la conexión de Snowflake en Claude usa el rol `CLAUDE_DATA_LECTOR` (o, en el plan B, ten a mano los dos CSV).
- [ ] Ten **un panel ya creado** como plan B, por si falla la conexión en directo.
- [ ] Cierra pestañas y notificaciones.

> **Plan B, sin servidor MCP (cuenta de prueba de Snowflake):** antes de cada pregunta, adjunta en el chat `data/ventas_detalle.csv` y `data/clientes.csv`, o tus propias exportaciones (ver el README). Las preguntas son las mismas.

## 1. Una pregunta, un panel (≈ 2 min)

> Construye un panel con los ingresos de Conservas Ardora en lo que va de trimestre, hasta el último día con datos, por región y compáralos con el mismo periodo del trimestre anterior.

**Qué contar:** Claude explora el esquema, escribe el SQL, lo ejecuta y monta el panel. Nadie ha tenido que abrir una herramienta de BI.

**Qué debería salir:** **Internacional** es la que más crece y **Sur** la que peor evoluciona: crece menos que el resto o cae, según las fechas de los datos.

> ⚠ Si los datos no llegan hasta ayer (por ejemplo, si usas los CSV de `data/`, que terminan el 6 de diciembre de 2026), añade a la pregunta «hasta el último día con datos». Si no, Claude calculará el trimestre y el mes hasta hoy.

> ⚠ Pide la comparación «en lo que va de trimestre» frente al «mismo periodo». Si comparas un trimestre a medias con el anterior completo, todo sale a la baja.

## 2. Ajustar sin empezar de cero (≈ 3 min)

Pega esto en el mismo chat donde Claude creó el panel, para que modifique ese y no haga uno nuevo:

```
Añade filtros al panel para poder explorarlo:

1. Arriba, tres desplegables que afecten a todo el panel (resumen escrito, tarjetas, gráficos y tabla): segmento de cliente, canal de venta y categoría de producto. Cada uno con la opción «Todos» por defecto.
2. Que al pulsar una región en el gráfico de barras se filtre el resto del panel por esa región, y al volver a pulsarla se quite.
3. Que se vea qué filtros están activos y haya un botón para quitarlos todos.

Mantén la misma definición de ingresos (importe neto de los pedidos completados) y la misma comparación con los mismos 67 días del trimestre anterior.
```

**Qué contar:** el panel se refina conversando, y al filtrar por *Gran cuenta* se ve el efecto de perder a Supermercados Hispalis en Sur.

> ⚠ Para los filtros de segmento y canal, Claude necesita adjuntar al panel un resumen de ventas con más detalle. Si el panel está compartido con personas de fuera de tu organización, Claude te pedirá permiso antes de subirlo, porque esas personas también podrán leerlo. Ese resumen lo genera [`scripts/agregar_ventas.py`](../scripts/agregar_ventas.py).

## 3. Preguntar el porqué (≈ 1,5 min)

> ¿Por qué Sur evoluciona peor que el resto de regiones? Desglósalo por cliente.

**Qué debería salir:** *Supermercados Hispalis* (Sevilla) compraba mucho y ha dejado de hacerlo.

> ¿Qué está impulsando el crecimiento de Internacional?

**Qué debería salir:** los pedidos por el canal *Distribuidor* (importadores) en Portugal, Francia, Reino Unido y México.

## 4. Transparencia y confianza (≈ 1,5 min)

1. Haz clic en una cifra o un gráfico y **abre su consulta**. Pide: *«Explícame esta consulta»*.
2. Señala el filtro `ESTADO = 'Completado'` y explica que, sin él, los ingresos salen inflados por devoluciones y cancelaciones (≈ 8 %).
3. **Certifica la consulta**: activa *Certificar consulta*, pega las instrucciones de la consulta C1 de `sql/02_consultas_certificadas.sql`, pulsa *Probar* y después *Publicar*. Enseña la insignia.

## 5. Otra pregunta de negocio (≈ 1 min)

> ¿Cómo se comparan las altas de clientes por canal del último mes con datos con las de los mismos días del mes anterior?

**Qué debería salir:** un pico de altas por el canal **Feria** en el último mes con datos.

## 6. Compartir (≈ 30 s)

Enseña **Compartir**. Recuerda que cada persona ve los datos con sus propios permisos: si alguien no tiene acceso a la fuente, esa parte del panel le muestra un error en lugar de los datos.

## Mensajes clave para cerrar

- De la pregunta al panel en minutos, sin escribir SQL.
- Cada cifra muestra su consulta: se puede revisar y certificar.
- Es para explorar rápido; para análisis profundos se sigue en la herramienta de BI.
