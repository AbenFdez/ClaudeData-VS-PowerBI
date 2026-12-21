# Guía · El mismo panel en Power BI Service

Esta guía reproduce en **Power BI Service**, el Power BI del navegador, el panel que Claude Data construye con los datos de Conservas Ardora. El objetivo es comparar las dos herramientas en igualdad de condiciones: los mismos datos, las mismas cifras y los mismos gráficos. Acompaña al artículo [Claude Data vs Power BI: el mismo panel, dos formas de construirlo](articulo-claude-data-vs-power-bi.md).

En el artículo, Power BI lee los datos directamente de Snowflake. Esta guía es la alternativa sin Snowflake: parte de los dos CSV y solo necesita una cuenta de Power BI.

Datos de partida: los dos CSV de la carpeta [`data/`](../data).

| Archivo | Qué contiene |
| --- | --- |
| `ventas_detalle.csv` | Una fila por pedido: fecha, región, cliente, segmento, producto, canal de venta, importes y estado |
| `clientes.csv` | Una fila por cliente: región, ciudad, segmento, canal de captación y fecha de alta |

## Antes de empezar

- **Todo se hace en el navegador**, también en un Mac. Entra en [app.powerbi.com](https://app.powerbi.com) con tu cuenta de trabajo.
- **Basta con la licencia gratuita** para crear el modelo y el informe en **Mi área de trabajo** (*My workspace*). Para compartirlo con otra persona necesitas Power BI Pro o Premium por usuario.
- **Los nombres de los menús** aparecen en inglés, con la traducción al lado; según el idioma de tu Power BI verás unos u otros.

## 1. Subir las ventas y crear el modelo

1. En **Mi área de trabajo**, pulsa **New item** (*Nuevo elemento*) y, en *Store data*, elige **Semantic model** (*Modelo semántico*).
2. Elige **CSV**, pulsa **Upload file** (*Cargar archivo*) y selecciona `ventas_detalle.csv`. Pulsa **Next**.
3. En la vista previa, pulsa **Transform data** (*Transformar datos*) para abrir Power Query en el navegador y revisar los tipos:

   | Columnas | Tipo |
   | --- | --- |
   | `FECHA_PEDIDO`, `MES`, `TRIMESTRE_INICIO` | Fecha |
   | `PEDIDO_ID`, `CAJAS` | Número entero |
   | `PRECIO_CAJA_EUR`, `DESCUENTO_PCT`, `IMPORTE_BRUTO_EUR`, `IMPORTE_NETO_EUR`, `COSTE_EUR`, `MARGEN_EUR` | Número decimal |
   | Resto | Texto |

   > ⚠ **Separador decimal.** Los CSV usan el punto (`1234.56`). Si los importes salen multiplicados o como texto, cambia el tipo de cada columna de importe con **Change type › Using locale** (*Cambiar tipo › Usar configuración regional*): *Decimal number* y *English (United States)*.

4. Renombra la consulta a `ventas`.
5. Elige **Create a semantic model only** (*Crear solo un modelo semántico*), llama al modelo `Conservas Ardora` y pulsa **Create**.

Se abre el editor del modelo en el navegador. Si arriba pone **Viewing** (*Visualización*), cambia a **Editing** (*Edición*).

## 2. Añadir los clientes

1. En el editor del modelo, pulsa **Get data** (*Obtener datos*) › **Text/CSV** › **Upload file** y elige `clientes.csv`.
2. Tipos: `CLIENTE_ID` es número entero, `FECHA_ALTA` es fecha y el resto es texto.
3. Renombra la consulta a `clientes` y carga la tabla en el modelo.

> Solo quien creó el modelo puede añadir tablas con *Get data*. Si haces la guía con el modelo de otra persona, pídele que te lo pase o crea el tuyo.

## 3. Modelo

### Tabla de fechas

Selecciona cualquier tabla y pulsa **New table** (*Nueva tabla*):

```dax
Calendario =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2025, 1, 1 ), MAX ( ventas[FECHA_PEDIDO] ) ),
    "Año", YEAR ( [Date] ),
    "Mes", DATE ( YEAR ( [Date] ), MONTH ( [Date] ), 1 ),
    "Trimestre", "T" & QUARTER ( [Date] ) & "-" & YEAR ( [Date] )
)
```

Haz clic derecho en `Calendario` en el panel **Data** › **Mark as date table** (*Marcar como tabla de fechas*) y elige la columna `Date`.

### Relaciones

Arrastra una columna sobre la otra en el diagrama, o usa **Manage relationships** (*Administrar relaciones*) › **New relationship**:

| Desde | Hacia | Cardinalidad |
| --- | --- | --- |
| `clientes[NOMBRE_CLIENTE]` | `ventas[NOMBRE_CLIENTE]` | 1 : * |
| `Calendario[Date]` | `ventas[FECHA_PEDIDO]` | 1 : * |

`NOMBRE_CLIENTE` es único en `clientes`, así que sirve de clave. Las altas de clientes no se relacionan con el calendario: sus medidas filtran `FECHA_ALTA` directamente (apartado 4).

Usa las columnas de `clientes` (`REGION`, `SEGMENTO`) en las segmentaciones y los ejes. Así filtran a la vez los pedidos y las altas.

## 4. Medidas DAX

Selecciona la tabla `ventas` y crea cada medida con **New measure** (*Nueva medida*).

> Si el editor da error con las comas de las fórmulas, prueba a cambiarlas por punto y coma.

### Ingresos y periodos

Igual que en el panel de Claude Data, el «trimestre en curso» va desde el primer día del trimestre hasta **el último pedido de los datos**, y se compara con los mismos días del trimestre anterior.

```dax
Última fecha = CALCULATE ( MAX ( ventas[FECHA_PEDIDO] ), REMOVEFILTERS () )

Ingresos netos =
CALCULATE ( SUM ( ventas[IMPORTE_NETO_EUR] ), ventas[ESTADO] = "Completado" )

Ingresos trimestre en curso =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), ( QUARTER ( Fin ) - 1 ) * 3 + 1, 1 )
RETURN
    CALCULATE ( [Ingresos netos], DATESBETWEEN ( Calendario[Date], Inicio, Fin ) )

Ingresos mismo periodo anterior =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), ( QUARTER ( Fin ) - 1 ) * 3 + 1, 1 )
RETURN
    CALCULATE (
        [Ingresos netos],
        DATESBETWEEN ( Calendario[Date], EDATE ( Inicio, -3 ), EDATE ( Fin, -3 ) )
    )

Variación % =
DIVIDE (
    [Ingresos trimestre en curso] - [Ingresos mismo periodo anterior],
    [Ingresos mismo periodo anterior]
)
```

### Pedidos y el porqué de certificar

```dax
Pedidos completados trimestre =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), ( QUARTER ( Fin ) - 1 ) * 3 + 1, 1 )
RETURN
    CALCULATE (
        COUNTROWS ( ventas ),
        ventas[ESTADO] = "Completado",
        DATESBETWEEN ( Calendario[Date], Inicio, Fin )
    )

Suma todos los estados trimestre =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), ( QUARTER ( Fin ) - 1 ) * 3 + 1, 1 )
RETURN
    CALCULATE ( SUM ( ventas[IMPORTE_NETO_EUR] ), DATESBETWEEN ( Calendario[Date], Inicio, Fin ) )

% devoluciones y cancelaciones =
1 - DIVIDE ( [Ingresos trimestre en curso], [Suma todos los estados trimestre] )
```

### Clientes que más cambian

```dax
Diferencia = [Ingresos trimestre en curso] - [Ingresos mismo periodo anterior]

Diferencia absoluta = ABS ( [Diferencia] )
```

### Altas de clientes por canal

```dax
Altas este mes =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), MONTH ( Fin ), 1 )
RETURN
    CALCULATE (
        COUNTROWS ( clientes ),
        clientes[FECHA_ALTA] >= Inicio,
        clientes[FECHA_ALTA] <= Fin
    )

Altas mismos días mes anterior =
VAR Fin = [Última fecha]
VAR Inicio = DATE ( YEAR ( Fin ), MONTH ( Fin ), 1 )
RETURN
    CALCULATE (
        COUNTROWS ( clientes ),
        clientes[FECHA_ALTA] >= EDATE ( Inicio, -1 ),
        clientes[FECHA_ALTA] <= EDATE ( Fin, -1 )
    )

Diferencia altas = [Altas este mes] - [Altas mismos días mes anterior]
```

### El resumen escrito (opcional)

Claude Data escribe solo la frase de resumen («Todas las regiones crecen; la que menos, Sur…»). En Power BI hay que construirla con medidas de texto y mostrarla en una tarjeta:

```dax
Región que menos crece =
VAR Regiones =
    ADDCOLUMNS ( VALUES ( clientes[REGION] ), "@Var", [Variación %] )
RETURN
    MAXX ( TOPN ( 1, Regiones, [@Var], ASC ), clientes[REGION] )

Resumen =
VAR Peor = [Región que menos crece]
VAR VarPeor = CALCULATE ( [Variación %], clientes[REGION] = Peor )
RETURN
    "Los ingresos netos varían un " & FORMAT ( [Variación %], "+0.0%;-0.0%" )
        & " frente al mismo periodo del trimestre anterior. La región que menos crece es "
        & Peor & " (" & FORMAT ( VarPeor, "+0.0%;-0.0%" ) & ")."
```

## 5. Informe

En el editor del modelo, pulsa **Create report** (*Crear informe*) o, desde Mi área de trabajo, **New report** sobre el modelo `Conservas Ardora`. Una sola página, con la misma estructura que el panel de Claude Data:

| # | Visual | Campos |
| --- | --- | --- |
| 1 | **Segmentación** (desplegable) | `clientes[SEGMENTO]` |
| 2 | **Tarjetas** (4) | `Ingresos trimestre en curso` · `Variación %` · `Pedidos completados trimestre` · `Suma todos los estados trimestre` con `% devoluciones y cancelaciones` |
| 3 | **Gráfico de barras agrupadas** (horizontal) | Eje: `clientes[REGION]` · Valores: `Ingresos trimestre en curso`, `Ingresos mismo periodo anterior` · Información sobre herramientas: `Variación %` |
| 4 | **Tabla** | `clientes[NOMBRE_CLIENTE]`, `clientes[CIUDAD]`, `clientes[SEGMENTO]`, `Ingresos trimestre en curso`, `Ingresos mismo periodo anterior`, `Diferencia` · Filtro del visual: **N superior = 8** por `Diferencia absoluta` |
| 5 | **Gráfico de barras agrupadas** | Eje: `ventas[CANAL_VENTA]` · Valores: las dos medidas de ingresos |
| 6 | **Gráfico de barras agrupadas** | Eje: `clientes[CANAL_ALTA]` · Valores: `Altas este mes`, `Altas mismos días mes anterior` · Etiqueta: `Diferencia altas` |
| 7 | **Gráfico de columnas** | Eje: `Calendario[Mes]` · Valores: `Ingresos netos` |
| 8 | **Tarjeta** (opcional) | `Resumen` |

Detalles para que se parezca al de Claude Data:

- **Al pulsar una región** en el visual 3, la tabla y el gráfico de canales se filtran solos. Es la interacción por defecto de Power BI.
- **Formato condicional** en `Variación %` y `Diferencia`: verde si es positivo, rojo si es negativo.
- **Formato de los números:** euros sin decimales y porcentajes con un decimal.

Guarda el informe con **File › Save** (*Archivo › Guardar*).

## 6. Comprueba las cifras

Con el filtro de segmento en «Todos», el informe debe dar **las mismas cifras que el panel de Claude Data**. Con los CSV de `data/` (datos hasta el 6 de diciembre de 2026):

| Medida | Valor esperado |
| --- | --- |
| Ingresos trimestre en curso | 9.040.177 € |
| Ingresos mismo periodo anterior | 6.017.279 € |
| Variación % | +50,2 % |
| Pedidos completados trimestre | 6.551 |
| Suma todos los estados trimestre | 9.786.495 € |
| % devoluciones y cancelaciones | 7,6 % |
| Variación de Sur / Internacional | +26,5 % / +118,7 % |
| Altas este mes por Feria | 26 (0 el mes anterior) |

Si no coinciden, revisa primero el separador decimal del paso 1.3: es el error más habitual.

## 7. Compara con Claude Data

Con el informe terminado, ábrelo junto al panel de Claude Data y fíjate en:
- qué te costó más en cada herramienta;
- qué errores aparecieron y cómo los resolviste;
- qué tiene un panel que no tenga el otro.
