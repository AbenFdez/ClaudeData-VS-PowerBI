<p align="center">
  <img src="assets/logo-conservas-ardora.jpg" alt="Logo de Conservas Ardora, A Illa de Arousa" width="320">
</p>

# Claude Data vs Power BI · Conservas Ardora

El mismo panel de ventas construido con **Claude Data** y con **Power BI**, a partir de los mismos datos, para comparar las dos herramientas. Los datos se generan en **Snowflake** y también están exportados a CSV en este repositorio.

| Quieres… | Abre |
| --- | --- |
| Leer la comparación | [El artículo en Medium](https://medium.com/@alejandra.ben78/claude-data-vs-power-bi-el-mismo-panel-dos-formas-de-construirlo-6a2f63bda70a) o su copia en [`docs/articulo-claude-data-vs-power-bi.md`](docs/articulo-claude-data-vs-power-bi.md) |
| Construir el panel en Power BI | [`docs/guia-power-bi.md`](docs/guia-power-bi.md) |
| Hacer la demo de Claude Data | [`docs/guion-demo.md`](docs/guion-demo.md) |
| Usar los datos sin Snowflake | [`data/`](data) |

El repositorio incluye también los scripts SQL que generan los datos, el modelo de datos y las consultas para certificar.

La empresa de los datos es **Conservas Ardora, S.L.**, una conservera ficticia fundada en 1945 en **A Illa de Arousa (Pontevedra)**, en plena ría de Arousa, que vende conservas de marisco y pescado de las Rías Baixas a tiendas gourmet, hostelería, distribuidores y cadenas de supermercados de España y del extranjero.

> Todos los datos, nombres de clientes y personas son ficticios y se generan al azar en cada ejecución.

---

## Qué es Claude Data

Claude Data (antes *Claude Dashboards*) convierte preguntas sobre los datos de una empresa en paneles, historias de datos y vídeos cortos narrados. Te conectas a un almacén de datos (Snowflake, BigQuery, Databricks, Redshift o ClickHouse) o a otra app, preguntas en lenguaje natural y Claude escribe y ejecuta el SQL. Cada gráfico muestra su consulta y cuándo se actualizó por última vez.

Documentación oficial:
- [Get started with Claude Data](https://support.claude.com/en/articles/17454700-get-started-with-claude-data)
- [Dashboards and Motion](https://claude.com/resources/articles/dashboards-and-motion)
- [Introducing Claude Whiteboards, Claude Sheets, and Claude Data](https://claude.com/resources/articles/sheets-whiteboards-data)

## Requisitos

| Necesitas | Detalle |
| --- | --- |
| Un plan de pago de Claude | Claude Data está en Pro, Max, Ultra, Team y Enterprise. En Enterprise lo activa un administrador. |
| Una cuenta de Snowflake **de pago** | Con una [cuenta de prueba](https://signup.snowflake.com/) puedes crear los datos (`01_crear_demo.sql`), pero **no conectar Claude**: las cuentas de prueba no permiten usar servidores MCP y Claude recibe el error *Access denied for trial accounts*. Los scripts usan un warehouse X-Small que se apaga a los 60 s. |
| Permisos de ACCOUNTADMIN en Snowflake | Solo para ejecutar el script de creación. Claude se conecta con un rol de solo lectura. |

## Estructura del repositorio

```
.
├── README.md
├── data/
│   ├── ventas_detalle.csv             # Plan B: pedidos exportados de Snowflake
│   └── clientes.csv                   # Plan B: clientes exportados de Snowflake
├── assets/
│   ├── logo-conservas-ardora.jpg      # Logo de la conservera
│   ├── snowflake-resultado.png        # Resultado esperado de 01_crear_demo.sql
│   ├── snowflake-conexion.png         # Resultado de 03_conectar_claude.sql (claves ocultas)
│   ├── claude-conector-oauth.png      # Formulario del conector personalizado en Claude
│   ├── claude-conector-conectado.png  # Conector conectado (cuenta oculta)
│   ├── plan-b-exportar.png            # Plan B: exportar las ventas desde Snowsight
│   └── plan-b-exportar-clientes.png   # Plan B: exportar los clientes desde Snowsight
├── sql/
│   ├── 00_limite_gasto.sql            # Límite de gasto: resource monitor de 5 créditos al mes
│   ├── 01_crear_demo.sql              # Crea warehouse, base de datos, tablas, vista y rol de lectura
│   ├── 02_consultas_certificadas.sql  # Consultas para certificar en Claude Data
│   ├── 03_conectar_claude.sql         # Servidor MCP y acceso OAuth para Claude
│   ├── 04_exportar_plan_b.sql         # Plan B: exportar los datos a CSV
│   ├── 05_preparar_carga_csv.sql      # Tercera prueba: tablas vacías para cargar los CSV
│   ├── 06_comprobar_carga.sql         # Comprueba la carga (54.939 pedidos, 1.525 clientes)
│   ├── 07_consulta_panel_regiones.sql # La consulta del panel de Claude Data sobre Snowflake
│   ├── 08_usuario_powerbi.sql         # Usuario de servicio con par de claves para Power BI
│   ├── 99_limpieza.sql                # Borra todo lo creado
│   └── postgres/                      # Segunda prueba: los mismos datos en PostgreSQL (Supabase)
├── scripts/
│   └── agregar_ventas.py              # Resume las ventas para los filtros del panel de Claude Data
└── docs/
    ├── articulo-claude-data-vs-power-bi.md  # Artículo: la comparación completa
    ├── guia-power-bi.md               # El mismo panel, paso a paso en Power BI
    ├── modelo-de-datos.md             # Tablas, columnas y relaciones
    └── guion-demo.md                  # Paso a paso de la demo, con los prompts
```

## Puesta en marcha

### 1. Crea los datos en Snowflake

1. En Snowsight, abre **Projects › Workspaces** (antes *Worksheets*) y crea un archivo SQL nuevo con **+**.
2. Pega [`sql/01_crear_demo.sql`](sql/01_crear_demo.sql) y pulsa **Run All**.
3. Comprueba los resultados del apartado 8 del script: volumen de las tablas, variación por región, altas por canal y la sobreestimación al no filtrar por estado.

   Al terminar, Snowsight muestra el resultado de la última consulta (8.4). Debería parecerse a esto (las cifras cambian en cada ejecución):

   ![Resultado de la consulta 8.4 en Snowflake](assets/snowflake-resultado.png)

   Sumar todos los pedidos da una cifra ≈ 8 % más alta que sumar solo los completados (en la ejecución del 7 de diciembre: 9.786.495 € frente a 9.040.177 €). Es el motivo para certificar la consulta de ingresos.

> Ejecuta el script con **Run All** (flecha junto al botón ▶). El botón ▶ solo ejecuta la consulta donde está el cursor.

Se crea lo siguiente:

| Objeto | Nombre |
| --- | --- |
| Warehouse | `CLAUDE_DATA_WH` (X-Small, se apaga a los 60 s) |
| Base de datos y esquema | `DEMO_CLAUDE_DATA.VENTAS` |
| Tablas | `REGIONES`, `PRODUCTOS`, `CLIENTES`, `PEDIDOS`, `OBJETIVOS` |
| Vista | `V_VENTAS_DETALLE` |
| Rol de solo lectura | `CLAUDE_DATA_LECTOR`, que se asigna al usuario que ejecuta el script |

> **Las fechas son relativas.** Se generan 8 trimestres que terminan **ayer**. Vuelve a ejecutar el script el día antes de grabar o presentar para que «este trimestre» y «este mes» tengan datos frescos. El script borra y recrea la base de datos cada vez. No lo ejecutes el día 1 de un trimestre, porque el trimestre en curso quedaría vacío.

### 2. Conecta Snowflake a Claude

Claude Data consulta Snowflake a través de un **conector**: un servidor MCP que crea el propio Snowflake, con una herramienta SQL de **solo lectura**.

**2.1 · Prepara Snowflake.** Ejecuta [`sql/03_conectar_claude.sql`](sql/03_conectar_claude.sql) con **Run All**. El script:

| Crea | Para qué |
| --- | --- |
| Servidor MCP `DEMO_CLAUDE_DATA.VENTAS.CLAUDE_MCP` | Es la «puerta» por la que Claude ejecuta consultas, solo de lectura, con el warehouse `CLAUDE_DATA_WH` |
| Integración OAuth `CLAUDE_OAUTH` | Permite que Claude inicie sesión en Snowflake en tu nombre. Solo admite el rol `CLAUDE_DATA_LECTOR` |
| Rol por defecto `CLAUDE_DATA_LECTOR` en tu usuario | Claude entra con tu rol por defecto, y Snowflake bloquea `ACCOUNTADMIN` para OAuth. En Snowsight puedes seguir cambiando a `ACCOUNTADMIN` cuando lo necesites |

Al terminar muestra una fila con los tres datos que pide el conector:

![Resultado de 03_conectar_claude.sql, con la cuenta y las claves ocultas](assets/snowflake-conexion.png)

> ⚠ **El `CLIENT_SECRET` es una contraseña.** Pégalo solo en el formulario del conector de Claude: nunca en un chat, una diapositiva, una captura ni en GitHub. Si se te escapa, vuelve a ejecutar el script para generar unas claves nuevas; las anteriores dejan de valer.

**2.2 · Añade el conector en Claude.** En Claude, abre **Plugins › Add › conector personalizado** (*Add custom connector*):

| Campo | Valor |
| --- | --- |
| Nombre | `Snowflake_Conservas_Ardora` (o el que quieras) |
| URL | `URL_SERVIDOR_MCP` del paso anterior |
| Tipo de autenticación | **Use your own OAuth client** (Claude lo detecta solo) |
| OAuth client ID | `CLIENT_ID` |
| OAuth client secret | `CLIENT_SECRET`. Aunque el formulario dice *optional*, aquí **es obligatorio** |

<img src="assets/claude-conector-oauth.png" alt="Formulario Add custom connector con Use your own OAuth client" width="420">

Pulsa **Add** y luego **Connect**. Se abre Snowflake en el navegador: inicia sesión, acepta el permiso y, si lo pide, vuelve a la app de escritorio con **Open desktop app**. El conector queda como **Connected**, con una sola herramienta, `sql_exec_tool`, de solo lectura:

![Conector Snowflake_Conservas_Ardora conectado en Claude (cuenta oculta)](assets/claude-conector-conectado.png)

> ⚠ **Con una cuenta de prueba de Snowflake el conector aparece como *Connected*, pero las consultas fallan** con `Access denied for trial accounts`. El servidor MCP de Snowflake solo funciona en cuentas de pago.

Claude trabaja con los permisos de la conexión: con el rol `CLAUDE_DATA_LECTOR` solo puede **leer** la base de datos de la demo.

### Plan B · Sin servidor MCP: exporta los datos a CSV

Si tu cuenta de Snowflake es de prueba, Claude no puede consultarla en directo. La demo funciona igual con los datos exportados:

1. Ejecuta las dos consultas de [`sql/04_exportar_plan_b.sql`](sql/04_exportar_plan_b.sql), cada una por separado.
2. Descarga cada resultado en CSV con el botón de descarga de la barra de resultados (marcado en rojo):

   ![Exportar V_VENTAS_DETALLE desde Snowsight](assets/plan-b-exportar.png)

   ![Exportar los clientes desde Snowsight](assets/plan-b-exportar-clientes.png)

3. En un chat de Claude, adjunta `ventas_detalle.csv` y `clientes.csv` y haz la pregunta de la demo.

> **¿Sin Snowflake?** En la carpeta [`data/`](data) están los dos CSV ya exportados (54.939 pedidos del 1 de enero de 2025 al 6 de diciembre de 2026 y 1.525 clientes, exportados el 7 de diciembre de 2026). Con ellos puedes repetir la demo directamente en Claude.

El panel muestra los datos de los archivos, no una consulta en vivo: si vuelves a generar los datos en Snowflake, exporta de nuevo.

**Filtros del panel.** Para filtrar por segmento y canal de venta, Claude adjunta al panel un resumen de las ventas de los dos últimos trimestres, agrupado por día, región, categoría, segmento, canal y estado, sin nombres de clientes. Ese resumen lo genera [`scripts/agregar_ventas.py`](scripts/agregar_ventas.py), que escribió Claude durante la demo. Para regenerarlo con un CSV nuevo hace falta Python con pandas:

```bash
python scripts/agregar_ventas.py data/ventas_detalle.csv ventas_trimestres.json
```

Con los CSV de `data/` salen 10.997 filas (unos 3 MB). Después se sube el JSON al panel, o se le pasa el CSV nuevo a Claude para que lo haga.

### 3. Haz la demo

Sigue [`docs/guion-demo.md`](docs/guion-demo.md).

### 4. Certifica las consultas clave

[`sql/02_consultas_certificadas.sql`](sql/02_consultas_certificadas.sql) trae tres consultas, cada una con instrucciones para Claude:

- **C1:** ingresos netos por región y trimestre.
- **C2:** ingresos frente a objetivo.
- **C3:** margen bruto por categoría y mes.

Para certificar una consulta, abre la de un gráfico, edítala, activa **Certificar consulta**, añade las instrucciones (una por línea) y pulsa **Probar** y después **Publicar**. Las consultas certificadas están en beta.

### 5. Limpieza

Cuando termines, ejecuta [`sql/99_limpieza.sql`](sql/99_limpieza.sql). Borra el usuario de Power BI, la integración OAuth, la base de datos con el servidor MCP, el warehouse y el rol, y devuelve tu rol por defecto a ACCOUNTADMIN. No se puede deshacer. Quita también el conector de Snowflake en Claude. Si tu organización de Snowflake solo tiene esta cuenta, para cerrarla hay que pedirlo al soporte de Snowflake.

## La historia que esconden los datos

Los datos están preparados para que Claude encuentre algo interesante:

| Hallazgo | Cómo aparece |
| --- | --- |
| Todas las regiones crecen en el trimestre en curso | En los datos de `data/`: +50,2 % en total del 1 de octubre al 6 de diciembre, frente al 1 de julio–6 de septiembre. Diciembre es temporada alta por la Navidad |
| **Sur es la región que menos crece** | +26,5 % en los datos de `data/`: la cadena *Supermercados Hispalis* (Sevilla), su mayor cliente, dejó de comprar el 8 de septiembre (251.524 € en el periodo anterior, 0 € ahora). Según las fechas en que se generen los datos, Sur puede llegar a caer |
| **Internacional es la que más crece** | +118,7 % en los datos de `data/`, empujado por importadores (canal *Distribuidor*: de 48.820 € a 458.805 €) de Portugal, Francia, Reino Unido y México |
| Pico de **altas por el canal Feria** en el último mes | En los datos de `data/`: 26 altas por Feria del 1 al 6 de diciembre, frente a 0 en los mismos días de noviembre |
| Campaña de Navidad | Los lotes y estuches de regalo suben en noviembre y diciembre |
| ~8 % de pedidos devueltos o cancelados (7,6 % del importe en el trimestre en curso) | Si se suma el importe sin filtrar `ESTADO = 'Completado'`, los ingresos salen inflados. Es el motivo para certificar consultas |
| Galicia es el mercado principal | ≈ 30 % de las ventas |

Si vuelves a ejecutar `01_crear_demo.sql`, los datos se generan de nuevo y las cifras cambian, pero la historia se mantiene.

## 📚 Aprende más en Microsoft Learn

Si quieres comparar con el mismo análisis en Power BI y Fabric:

| Tema | Recurso |
| --- | --- |
| Snowflake | [Conectar Power BI a Snowflake](https://learn.microsoft.com/power-query/connectors/snowflake?wt.mc_id=studentamb_637257) |
| Snowflake | [Mirroring de Snowflake en Microsoft Fabric](https://learn.microsoft.com/fabric/mirroring/snowflake?wt.mc_id=studentamb_637257) |
| Power BI | [Ruta: introducción al análisis de datos de Microsoft](https://learn.microsoft.com/training/paths/get-started-power-bi?wt.mc_id=studentamb_637257) |
| Power BI | [Ruta: modelar datos con Power BI](https://learn.microsoft.com/training/paths/model-power-bi?wt.mc_id=studentamb_637257) |
| DAX | [Ruta: usar DAX en modelos semánticos](https://learn.microsoft.com/training/paths/dax-power-bi?wt.mc_id=studentamb_637257) |

<sub>Enlaces compartidos como Microsoft Learn Student Ambassador.</sub>

## Licencia

[MIT](LICENSE)
