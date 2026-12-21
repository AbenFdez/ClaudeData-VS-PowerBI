![Imagen generada con IA Gemini.](https://cdn-images-1.medium.com/max/1600/1*5S5_Bf3CC-i3pI0WDyYOVw.jpeg)

*Imagen generada con IA Gemini.*

# Claude Data vs Power BI: el mismo panel, dos formas de construirlo

*El mismo panel de ventas, hecho con IA y con Power BI en Microsoft Fabric*

Vengo del mundo de los datos y he trabajado con distintas herramientas de BI: fundamentalmente con Microsoft Power BI, así que, cuando Anthropic presentó **Claude Data**, que nos permite crear paneles a partir de una pregunta en lenguaje natural, me picó la curiosidad: **¿qué pasa si le pido a una IA el mismo panel que construiría yo?**

Para salir de dudas, hice un experimento: construir el mismo panel, con los mismos datos y las mismas preguntas de negocio, en Claude Data y en el **servicio de Power BI**, la versión web de Microsoft Power BI, en un área de trabajo de Microsoft Fabric con capacidad F2.

![Escanea el código para abrir el repositorio en GitHub.](https://cdn-images-1.medium.com/max/1600/1*iw0oGrvsSBAUtjm41lposw.png)

*Escanea el código para abrir el repositorio en GitHub.*

## El caso: Conservas Ardora

Para la prueba inventé una empresa gallega: **Conservas Ardora**, una conservera fundada en 1945 en A Illa de Arousa. Vende mejillones, berberechos, pulpo y bonito a tiendas gourmet, hostelería, distribuidores y supermercados de España y del extranjero.

Un script de Snowflake genera dos años de ventas ficticias: 54.939 pedidos y 1.525 clientes, del 1 de enero de 2025 al 6 de diciembre de 2026. Los datos esconden varias historias para que un buen análisis las encuentre:

- **Internacional** es la región que más crece (+118,7 %), empujada por importadores de Portugal, Francia, Reino Unido y México.
- **Sur** es la que menos crece (+26,5 %): su mayor cliente, la cadena *Supermercados Hispalis*, dejó de comprar el 8 de septiembre.
- En diciembre hay un **pico de altas de clientes** que llegan por una feria: 26 en seis días, frente a ninguna en los mismos días de noviembre.
- El **7,6 %** del importe del trimestre son devoluciones y cancelaciones. Si se suman todos los pedidos sin filtrar el estado, los ingresos salen un 8,3 % inflados.

El panel objetivo responde a una pregunta: *¿cómo van los ingresos del trimestre en curso por región, frente al mismo periodo del trimestre anterior?* Además, permite filtrar por segmento de cliente, ver los clientes y canales de una región, las altas por canal y la evolución mensual.

## Los datos: de Snowflake a dos CSV

### De dónde puede leer los datos Claude Data

Claude Data no necesita que le subas los datos: puede consultarlos directamente donde están, a través de los conectores de Claude. A 19 de diciembre de 2026, la documentación de Anthropic nombra estas fuentes:

- **Almacenes de datos:** Amazon Redshift, BigQuery, ClickHouse, Databricks y Snowflake.
- **Aplicaciones:** pone Salesforce como ejemplo y añade que funciona también con los demás conectores que tengas en Claude.
- **Capas semánticas, para las consultas certificadas:** dbt, Looker y Cube.

La documentación no habla de archivos, pero también se pueden adjuntar al chat, como hice yo con dos CSV. PostgreSQL, MySQL y SQL Server no aparecen en esa lista. En el directorio de conectores de Claude sí hay conectores para PostgreSQL, como Supabase o Neon. Para SQL Server, el único que encontré es Blaze SQL, que es de pago.

Quería que la prueba partiera de un almacén de datos, como en una empresa real, así que monté los datos en Snowflake con una cuenta de prueba. Fueron cuatro pasos, y los scripts los podéis encontrar en la carpeta *sql* del repositorio.

### Paso 1. Generar los datos en Snowflake

**1. Crear una cuenta de prueba.** Snowflake ofrece una cuenta de prueba gratuita con 400 $ de crédito. Generar los datos y hacer todas las consultas gastó apenas 1 $ de ese crédito.

![Snowsight, la consola web de Snowflake, en la cuenta de prueba](https://cdn-images-1.medium.com/max/1600/1*dNBnHnA_TBfGKT6O1IfMiA.png)

*Snowsight, la consola web de Snowflake, en la cuenta de prueba*

**2. Crear el archivo del script.** En el menú de la izquierda, *Workspaces* › **+** › *SQL File*. Lo llamé `01_crear_demo.sql`, igual que el script del repositorio, que está en `sql/01_crear_demo.sql`.

**3. Pegar el script y ejecutarlo entero.** Copié el contenido de `sql/01_crear_demo.sql`, lo pegué en el archivo y lo ejecuté con la flecha que hay junto al botón ▶ › *Run All*. El botón ▶ solo ejecuta la consulta donde está el cursor.

**4. Lo que crea el script:**

- un *warehouse*, el motor que ejecuta las consultas, del tamaño más pequeño y que se apaga solo tras un minuto sin uso;
- una base de datos con cinco tablas (regiones, productos, clientes, pedidos y objetivos) y una vista que junta cada pedido con su cliente, su región y su producto;
- un rol de solo lectura, que es el que usará Claude.

Las fechas son relativas: los datos cubren los ocho últimos trimestres y terminan el día anterior a la ejecución.

**5. Comprobar el resultado.** El script termina con una consulta que calcula los ingresos del trimestre en curso de dos formas:

- sumando todos los pedidos: 9.786.495 €;
- sumando solo los pedidos completados: 9.040.177 €.

La diferencia, 746.318 €, son devoluciones y cancelaciones: el 7,6 % de la suma total. Es una trampa típica, porque quien no filtre por el estado del pedido dará unos ingresos más altos de lo real.

![El resultado de esa consulta en Snowflake](https://cdn-images-1.medium.com/max/1600/1*U35Bnki3RsgP8vmnDtVRlQ.png)

*El resultado de esa consulta en Snowflake*

### Paso 2. Preparar la conexión para Claude

**1. Crear el archivo del script.** Igual que antes: *Workspaces* › **+** › *SQL File*, esta vez con el nombre `03_conectar_claude.sql`.

**2. Pegar el script y ejecutarlo entero.** Copié el contenido de `sql/03_conectar_claude.sql`, lo pegué en el archivo y lo ejecuté con *Run All*.

**3. Lo que crea el script:**

- un **servidor MCP**, la puerta por la que Claude puede lanzar consultas a Snowflake, con una sola herramienta SQL de solo lectura. MCP (*Model Context Protocol*) es el estándar que usa Claude para conectarse a otras aplicaciones;
- una **integración OAuth**, que registra a Claude en Snowflake como aplicación de confianza (lo explico justo debajo);
- un cambio en tu usuario: el rol de solo lectura pasa a ser tu rol por defecto. Claude entra con ese rol, y Snowflake no deja entrar por OAuth con el rol de administrador.

**¿Qué es una integración OAuth?** OAuth es el estándar que permite que una aplicación use tu cuenta de otro servicio sin conocer tu contraseña, como cuando das permiso a una app para leer tu calendario de Google. Aquí funciona así: Claude te lleva a la página de Snowflake, inicias sesión allí y Snowflake le da a Claude un permiso limitado. La integración es el registro de Claude dentro de Snowflake: indica a qué dirección de Claude debe volver tras el inicio de sesión, qué rol puede usar (solo el de lectura) y genera el identificador y el secreto que luego pide Claude.

**4. Copiar los tres datos que pide Claude.** Al terminar, el script muestra una fila con la dirección del servidor MCP, el identificador del cliente OAuth (*client ID*) y su secreto (*client secret*).

![He ocultado la cuenta y las claves: el secreto es una contraseña y nunca debe compartirse](https://cdn-images-1.medium.com/max/1600/1*MegYMVrQcNVmRDB-MF_tlQ.png)

*He ocultado la cuenta y las claves: el secreto es una contraseña y nunca debe compartirse*

### Paso 3. Añadir el conector en Claude

**1. Abrir el formulario.** En Claude, *Plugins* › *Add* › *Add custom connector* (conector personalizado).

**2. Rellenarlo con los tres datos del Paso 2:**

- nombre: `Snowflake_Conservas_Ardora`, o el que quieras;
- URL: la dirección del servidor MCP;
- tipo de autenticación: *Use your own OAuth client*, que Claude detecta solo;
- *OAuth client ID* y *OAuth client secret*: el identificador y el secreto.

![Aunque el formulario marca el secreto como opcional, Snowflake lo exige](https://cdn-images-1.medium.com/max/1600/1*asl_misewhMrbT0PQlCM4w.png)

*Aunque el formulario marca el secreto como opcional, Snowflake lo exige*

**3. Conectar.** Pulsé *Add* y después *Connect*. Se abrió Snowflake en el navegador, inicié sesión y acepté el permiso. El conector quedó como *Connected*, con una sola herramienta de solo lectura: `sql_exec_tool`.

![El conector, ya conectado (cuenta oculta)](https://cdn-images-1.medium.com/max/1600/1*bvzDwfGRBGEGCJDqKYwGCw.png)

*El conector, ya conectado (cuenta oculta)*

### El tropiezo: las cuentas de prueba no permiten MCP

La primera consulta devolvió **«Access denied for trial accounts»**. Las cuentas de prueba de Snowflake no permiten usar servidores MCP, y el fallo solo aparece al consultar, no al conectar. Con una cuenta de pago, todo lo anterior funcionaría tal cual.

**Segundo intento: con tarjeta.** Snowflake activa las funciones de IA de las cuentas de prueba cuando se añade una tarjeta, así que lo probé. Volví a ejecutar el script de conexión, que crea credenciales nuevas, y añadí el conector otra vez. Esta vez el inicio de sesión funcionó: Snowflake registró los accesos de Claude como correctos. Pero la conexión con el servidor MCP siguió fallando.

![El conector, después de iniciar sesión: «Server not responding»](https://cdn-images-1.medium.com/max/1600/1*azMzvlqeV5JnhTtqMV3GWA.png)

*El conector, después de iniciar sesión: «Server not responding»*

![Los inicios de sesión de Claude en Snowflake: todos correctos (IS_SUCCESS = YES)](https://cdn-images-1.medium.com/max/1600/1*l6Orw6IoWFqAQrWICOnNAA.png)

*Los inicios de sesión de Claude en Snowflake: todos correctos (IS_SUCCESS = YES)*

En ese momento pensé que el problema era la cuenta de prueba, así que seguí con el plan B. Más adelante, el soporte de Snowflake me explicó que no era exactamente así, como cuento justo debajo.

**Un susto con la tarjeta.** Poco después de añadir la tarjeta, me apareció en ella un cargo de 19,50 € de Snowflake. En realidad es una retención, no un cobro: en *Billing › Payment history* figura como *Authorization Hold* de 20 $, que sirve para verificar la tarjeta, y no hay ninguna factura. Cuando la retención se levanta, su estado pasa a *Released* y no se cobra nada. Según el soporte de Snowflake, estas retenciones se levantan solas en unos cinco días laborables. Aun así, si solo quieres probar, no hace falta añadir la tarjeta: con la cuenta de prueba y el plan B puedes seguir todo este artículo.

![La retención de 20 $ en el historial de pagos de Snowflake. No hay ninguna factura](https://cdn-images-1.medium.com/max/1600/1*f_p9Gw8P7bpTA7qLXP_BhQ.png)

*La retención de 20 $ en el historial de pagos de Snowflake. No hay ninguna factura*

### Lo que me contestó el soporte de Snowflake

Como no entendía qué había pasado, abrí una consulta en el soporte de Snowflake. La respuesta llegó algo más de un día después, generada con su IA, Cortex, y revisada por una persona. Aclaraba cuatro cosas:

- **Mi cuenta había pasado a pago por uso** el 17 de diciembre, el día en que añadí la tarjeta. Sus registros no dicen qué lo provocó, y confirman que añadir una tarjeta no basta para ese cambio.
- **No me habían cobrado nada:** todo lo gastado había salido del crédito gratuito. Me quedaban unos 397 $, que puedo usar hasta el final del periodo de prueba, el 26 de diciembre. Lo que pase de ahí sí se cobra en la tarjeta.
- **Los 20 $ eran una retención** para verificar la tarjeta, que se levanta sola en unos cinco días laborables.
- **MCP no está reservado a las cuentas de pago.** El «Access denied for trial accounts» era la restricción por defecto de las cuentas de prueba sin tarjeta, y con la tarjeta ya no debería aplicarse. Cuando el inicio de sesión funciona pero la conexión falla, suele ser un problema de configuración: la dirección del servidor MCP o los permisos del rol.

Es decir, mi conclusión del tropiezo era solo una parte de la historia. Con el crédito que me quedaba, decidí repetir la prueba con Claude Data y conectar también Power BI a Snowflake. Lo cuento más abajo.

### Paso 4. Plan B: exportar los datos a CSV

Como no quería pagar una cuenta de Snowflake solo para una demo, exporté los datos a dos archivos CSV.

**1. Crear el archivo del script.** *Workspaces* › **+** › *SQL File*, con el nombre `04_exportar_plan_b.sql`, y pegar el contenido de `sql/04_exportar_plan_b.sql`.

**2. Ejecutar cada consulta por separado.** El script tiene dos consultas: una saca los pedidos de la vista `V_VENTAS_DETALLE`, con una fila por pedido, y la otra saca los clientes con su región, con una fila por cliente. Esta vez se ejecutan con ▶, con el cursor en cada consulta, para ver el resultado de cada una.

**3. Descargar cada resultado en CSV.** Con el botón de descarga de la barra de resultados. Después renombré los archivos como `ventas_detalle.csv` (54.939 pedidos) y `clientes.csv` (1.525 clientes).

![La exportación de los clientes: 1.525 filas. El botón de descarga está marcado en rojo](https://cdn-images-1.medium.com/max/1600/1*m-fVO8Zo3dUDmen27tv9Lw.png)

*La exportación de los clientes: 1.525 filas. El botón de descarga está marcado en rojo*

Así la comparación es justa: Claude Data y Power BI parten exactamente de los mismos dos archivos, que están en la carpeta *data* del repositorio.

## Claude Data: de la pregunta al panel

Con Claude Data, el panel no se dibuja: se pide en una conversación. Estos fueron los pasos.

**1. Adjuntar los datos.** En un chat nuevo de Claude, con el clip, adjunté `ventas_detalle.csv` y `clientes.csv`.

**2. Hacer la pregunta de negocio.** Le escribí:

> *Construye un panel con los ingresos de Conservas Ardora en lo que va de trimestre, hasta el último día con datos, por región, y compáralos con el mismo periodo del trimestre anterior.*

Lo de «hasta el último día con datos» importa: los CSV terminan el 6 de diciembre y, sin esa precisión, Claude compararía hasta el día de hoy.

**3. Dejar trabajar a Claude.** Sin que yo hiciera nada más, Claude:

- exploró los datos: columnas, tipos, rango de fechas y valores de cada campo, y comprobó que «ingresos» son los pedidos con estado *Completado*;
- definió los cálculos como pasos con nombre que cualquiera puede leer: periodos comparados, ingresos por región, resumen del trimestre…;
- diseñó la página: resumen, tarjetas, barras por región, tabla de clientes, canales y evolución mensual;
- comprobó que la página carga sin errores y que cada cifra está ligada a su cálculo.

En total, **5 minutos** desde que pulsé Enter hasta tener el panel terminado, sin tocar nada más.

**4. Revisar el panel.** Arriba aparece un resumen que Claude escribe con los datos: *«Los ingresos netos del trimestre suman 9.040.177 €, un +50,7 % frente a los mismos días del trimestre anterior. La región que más crece es Internacional (+120,1 %). Por producto, Packs y regalo explica el 91,7 % del aumento, en plena campaña de Navidad: buena parte del salto es estacional.»*

Debajo vienen las tarjetas con el total, las barras por región, una tabla con el detalle, el ritmo acumulado día a día y de dónde sale el aumento por categoría de producto.

![El panel que generó Claude Data en 5 minutos: resumen, tarjetas e ingresos por región](https://cdn-images-1.medium.com/max/1600/1*DHDnkczsoyTXujTg2oTusw.png)

*El panel que generó Claude Data en 5 minutos: resumen, tarjetas e ingresos por región*

![La segunda mitad: detalle por región, ritmo acumulado y de dónde sale el aumento](https://cdn-images-1.medium.com/max/1600/1*yaPJz6cGjG8t8oASRqNw8g.png)

*La segunda mitad: detalle por región, ritmo acumulado y de dónde sale el aumento*

Tres cosas me sorprendieron:

- **Sin pedírselo, buscó el porqué.** Añadió de dónde sale el aumento y avisó de que buena parte es estacional: el 91,7 % viene de los packs de regalo, en plena campaña de Navidad.
- **Comparó también con el año anterior.** En su mensaje añadió que, frente a los mismos días de 2025, la subida es de alrededor del 30 %, no del 50 %. Es la comparación que tiene sentido en un negocio con campaña de Navidad, y vuelvo sobre ella más abajo.
- **Explicó qué había calculado.** Tomó como ingresos el importe neto de los pedidos completados, sin cancelados ni devueltos, así que no cayó en la trampa del 7,6 %. Y comparó el mismo número de días, 67: del 1 de julio al 5 de septiembre. Mis cálculos de comprobación usan las mismas fechas del trimestre anterior, hasta el 6 de septiembre, y dan +50,2 % en lugar de +50,7 %. Las dos formas son válidas; lo importante es que el panel indica cuál usa, en el subtítulo y en «Cómo se calcula».

**5. Ajustar conversando.** Cualquier cambio se pide igual, en una frase. El panel no tenía filtros, así que se los pedí en un solo mensaje: tres desplegables (segmento de cliente, canal de venta y categoría de producto), filtrar por región al pulsar las barras y un botón para quitarlos todos, manteniendo la misma definición de ingresos y la misma comparación de 67 días. El prompt completo está en el repositorio.

Tardó unos **3 minutos**.

Claude añadió los tres desplegables, el filtro por región y unas etiquetas con los filtros activos, que se quitan con un clic. Sin filtros, las cifras siguen siendo las mismas: 9.040.177 € y +50,7 %.

![Los filtros nuevos del panel](https://cdn-images-1.medium.com/max/1600/1*E2Zt7czMQHxoVaHajEv-lA.png)

*Los filtros nuevos del panel*

**Me pidió permiso antes de compartir más datos.** Para dos de los filtros, segmento y canal, Claude necesitaba subir al panel un fichero con más detalle: unos 3 MB con los ingresos por día, región, categoría, segmento, canal y estado del pedido, sin nombres de clientes. Como el panel lo pueden abrir invitados de fuera de mi organización, se paró, me explicó qué subiría y quién podría leerlo, y no lo subió hasta que le dije que sí.

**Cómo se genera ese fichero.** Claude escribió un pequeño script de Python, `agregar_ventas.py`, que está en el repositorio. Agrupa los pedidos de los dos últimos trimestres por día, región, categoría, segmento, canal y estado: de unos 15.600 pedidos pasa a 10.997 filas. El fichero no lleva filtros ni cálculos; el panel los hace al mostrarlo, y por eso los filtros responden al momento.

### Lo que más me gustó

- **Cada cifra dice de dónde sale.** Cada gráfico muestra su consulta y cuándo se actualizaron sus datos por última vez. Para quien viene de Power BI, es como abrir la medida DAX sin abrir ninguna herramienta.
- **Consultas certificadas (beta).** El equipo de datos aprueba las consultas clave y Claude las reutiliza en paneles nuevos, marcadas con una insignia; también puede tomarlas de dbt, Looker o Cube. Es la respuesta al 8,3 % inflado: que «ingresos» signifique lo mismo en todos los paneles.
- **La conversación sustituye al lienzo.** «Añade un filtro por segmento» o «¿por qué Sur crece menos?» cambian o amplían el panel sin tocar un menú.

### Sus límites

- **No hay actualización programada.** Los datos se refrescan cuando alguien abre el panel y toca hacerlo. Con archivos, como en mi plan B, el panel no cambia hasta que se sube un archivo nuevo.
- **Está pensado para explorar.** La propia documentación lo plantea para preguntas rápidas y recomienda llevar el análisis profundo a otra herramienta.
- **Consume el uso de tu plan.** Cada panel cuenta para los límites de uso del plan de Claude.
- **Las cifras son las que hay, no las que esperas.** Al regenerar los datos, la historia cambió: Sur pasó de caer a crecer menos que el resto. Lo cuento más abajo.
- **Lo que ve quien abre el panel.** Para montarlo, Claude adjuntó al panel un resumen de las ventas por día, región, categoría, segmento, canal y estado, sin nombres de clientes: cualquiera que pueda abrir el panel puede consultar ese fichero. Conviene tenerlo en cuenta antes de compartir datos sensibles.
- **Exportar.** El panel se puede guardar en PDF o enviar a otras herramientas, como Tableau Cloud, Qlik, Sigma o Hex, conectando antes tu cuenta. Power BI no aparece entre los destinos, al menos a 17 de diciembre de 2026.
- **Menos conectores, y más trabajo para conectar.** Según Microsoft, Power BI se conecta a cientos de orígenes de datos: la lista de conectores de Power Query pasa de 200. Claude Data depende de los conectores de Claude, y su documentación solo nombra cinco almacenes de datos. Conectar también exige más pasos. Con Snowflake tuve que crear con SQL un servidor MCP, una integración OAuth y un rol de solo lectura, y no funcionó hasta que la cuenta dejó de ser de prueba. Con Supabase tuve que añadir un conector personalizado para que fuera de solo lectura. En Power BI, el conector ya viene incluido en *Obtener datos*.

## Segunda prueba: Claude Data conectado a Supabase (PostgreSQL)

Como la cuenta de prueba de Snowflake no me dejó conectar Claude Data en directo, repetí la prueba con **Supabase**. Supabase no es una base de datos en sí, sino un servicio en la nube que aloja bases de datos PostgreSQL, el motor de código abierto. Tiene conector oficial en Claude y un plan gratuito sin tarjeta, con 500 MB de base de datos por proyecto: de sobra para los dos CSV, que ocupan unos 12 MB. Eso sí, los proyectos gratuitos se pausan tras una semana sin actividad.

### Paso 1. Crear la cuenta y el proyecto en Supabase

**1. Registrarse con GitHub.** En supabase.com, *Start your project* › *Continue with GitHub*. GitHub no te deja entrar directamente: la primera vez muestra una pantalla que pide permiso para que Supabase use tu cuenta. Es el mismo mecanismo OAuth que expliqué con Snowflake: Supabase solo podrá leer tu dirección de correo, y GitHub no le da tu contraseña. Para seguir, hay que pulsar *Authorize supabase*.

![GitHub pide permiso antes de dejar que Supabase use tu cuenta](https://cdn-images-1.medium.com/max/1600/1*uSoZohrhZoh1lr-I6ePGpQ.png)

*GitHub pide permiso antes de dejar que Supabase use tu cuenta*

**2. Crear la organización.** *New organization*, con un nombre, el tipo *Personal* y el plan **Free — $0/month**. No pide tarjeta.

**3. Crear el proyecto.** *New project*, con estos datos:

- *Project name*: `conservas-ardora`;
- *Database password*: la generé con *Generate a password* y la guardé en mi gestor de contraseñas. Es la del usuario administrador de la base de datos;
- *Region*: *Europe*. Supabase lo colocó en Irlanda;
- *Data access*: Supabase marca por defecto *Enable Data API*, una API web para que las aplicaciones lean las tablas. Aquí no hace falta, porque Claude entra por su propio conector, así que lo más seguro es desmarcarla. En cualquier caso, la casilla que da acceso automático a las tablas nuevas viene desmarcada, así que la API no podría leer nuestras tablas.

![El formulario del proyecto nuevo, con el plan gratuito](https://cdn-images-1.medium.com/max/1600/1*7kjCl4gTMmk0p5dE-8amrA.png)

*El formulario del proyecto nuevo, con el plan gratuito*

**4. Esperar a que arranque.** En un par de minutos, el proyecto pasa de *Coming up…* a activo.

![El proyecto recién creado, en Irlanda y con el plan gratuito. He ocultado su identificador](https://cdn-images-1.medium.com/max/1600/1*Dk9gds_AU6JqkyFoSBodoA.png)

*El proyecto recién creado, en Irlanda y con el plan gratuito. He ocultado su identificador*

### Paso 2. Crear las tablas y cargar los datos

Usé los mismos dos CSV que exporté de Snowflake, con un solo cambio: la primera línea, con los nombres de las columnas, va en minúsculas. En PostgreSQL, el motor de Supabase, es lo habitual, y así coinciden con las columnas de las tablas. Los archivos son `ventas_detalle_postgres.csv` y `clientes_postgres.csv`, en la carpeta *data* del repositorio. El resto de las líneas es idéntico, así que las cifras son las mismas que en Snowflake.

**1. Crear las tablas.** En el menú de la izquierda, *SQL Editor* › **+**. Pegué el contenido de `sql/postgres/01_crear_tablas.sql` y pulsé *Run*. El script crea dos tablas vacías, `ventas_detalle` y `clientes`, con sus columnas y sus tipos de datos. El resultado, *Success. No rows returned*, es el esperado: crear tablas no devuelve filas.

![Las tablas, creadas desde el SQL Editor de Supabase](https://cdn-images-1.medium.com/max/1600/1*J8tjrxITtb0RS4asqZfSmA.png)

*Las tablas, creadas desde el SQL Editor de Supabase*

**2. Cargar los datos.** En el *Table Editor*, elegí la tabla `ventas_detalle` › *Insert* › *Import data from CSV* y arrastré `ventas_detalle_postgres.csv`. Antes de importar, Supabase muestra una vista previa con las columnas. Después repetí lo mismo con la tabla `clientes` y el archivo `clientes_postgres.csv`.

![La tabla clientes, ya cargada, en el Table Editor de Supabase](https://cdn-images-1.medium.com/max/1600/1*nC5nNQWbfb6Wp_2U-fRh0w.png)

*La tabla clientes, ya cargada, en el Table Editor de Supabase*

**3. Comprobar la carga.** En el *SQL Editor* ejecuté `sql/postgres/02_comprobar.sql`, que cuenta las filas y suma los ingresos del trimestre, igual que hicimos en Snowflake. Salieron exactamente las mismas cifras: 54.939 pedidos, 1.525 clientes, 9.786.495 € sumando todos los pedidos y 9.040.177 € sumando solo los completados.

![La comprobación: las mismas cifras que en Snowflake](https://cdn-images-1.medium.com/max/1600/1*heLKWZ35ucC8L1iiXeypCg.png)

*La comprobación: las mismas cifras que en Snowflake*

### Paso 3. Conectar Claude Data con la base de datos

En el directorio de Claude hay un conector oficial de Supabase, pero al autorizarlo Claude recibe permiso de escritura en todos los proyectos de la organización, sin opción de limitarlo. Para un panel basta con leer, así que lo añadí como conector personalizado, igual que con Snowflake. Es el mismo servidor oficial de Supabase, con tres ajustes en la dirección.

**1. Preparar la dirección del conector.** Es esta, cambiando `TU_ID` por el identificador del proyecto: la parte que va entre `https://` y `.supabase.co` en su dirección, que también aparece en *Project Settings › General › Project ID*.

`https://mcp.supabase.com/mcp?project_ref=TU_ID&read_only=true&features=database`

- `project_ref`: Claude solo ve este proyecto;
- `read_only=true`: las consultas se hacen con un usuario de solo lectura, así que Claude no puede modificar nada;
- `features=database`: solo carga las herramientas de base de datos.

**2. Añadir el conector.** En Claude, *Plugins* › *Add* › *Add custom connector*, con el nombre `Supabase_Conservas_Ardora` y la dirección anterior. Claude detecta solo el método de acceso, *OAuth*, y el registro automático del cliente, *Automatic registration (DCR)*. A diferencia de Snowflake, no hace falta preparar nada en la base de datos ni copiar un identificador y un secreto: Claude se registra solo en Supabase.

![El formulario del conector personalizado, con TU_ID en lugar del identificador del proyecto](https://cdn-images-1.medium.com/max/1600/1*kWxziS06eJCaMlDpukijeQ.png)

*El formulario del conector personalizado, con TU_ID en lugar del identificador del proyecto*

**3. Conectar.** *Add* y después *Connect*. Se abre Supabase para autorizar el acceso a la organización y, al terminar, el conector queda como *Connected*. Claude lo reconoce como el servidor oficial: aparece dentro de la ficha verificada de Supabase en *Plugins*, marcada como *Added*, y avisa de que puede enviar datos a `mcp.supabase.com`. Con el modo de solo lectura, Claude solo tiene cuatro herramientas: `list_tables`, `list_extensions`, `list_migrations` y `execute_sql`, esta última con un usuario de solo lectura.

![El conector personalizado, conectado dentro de la ficha oficial de Supabase en Claude](https://cdn-images-1.medium.com/max/1600/1*37DFWsI_vEwu9QQy4xi_PA.png)

*El conector personalizado, conectado dentro de la ficha oficial de Supabase en Claude*

### Paso 4. Pedir el panel

**1. El prompt.** En un chat nuevo, con el conector activado y sin adjuntar nada, usé el mismo prompt que con los CSV y añadí una frase para decirle dónde están los datos:

> *Construye un panel con los ingresos de Conservas Ardora en lo que va de trimestre, hasta el último día con datos, por región, y compáralos con el mismo periodo del trimestre anterior. Los datos están en la base de datos de Supabase del conector Supabase_Conservas_Ardora.*

**2. El resultado.** Tardó **4 minutos**, uno menos que con los CSV, y las cifras son idénticas. Del 1 de octubre al 6 de diciembre, 9.040.177 €, frente a 5.999.334 € en los mismos 67 días del trimestre anterior: un +50,7 %. Internacional vuelve a ser la región que más crece (+120,1 %) y Sur, la que menos (+26,6 %).

![El panel que hizo Claude Data leyendo directamente de Supabase: resumen, indicadores e ingresos por región](https://cdn-images-1.medium.com/max/1600/1*dSgeFkjJ6rOjm02xFndiVw.png)

*El panel que hizo Claude Data leyendo directamente de Supabase: resumen, indicadores e ingresos por región*

![La segunda mitad: la curva acumulada y el detalle por región, leídos directamente de Supabase](https://cdn-images-1.medium.com/max/1600/1*_6U8zqoNHDsChHeYY0llkQ.png)

*La segunda mitad: la curva acumulada y el detalle por región, leídos directamente de Supabase*

**3. La gran diferencia: el panel está vivo.** Con los CSV, los datos iban dentro del panel. Ahora cada gráfico guarda su consulta SQL y la lanza contra Supabase cada vez que se abre. Ni siquiera las fechas están fijas: la consulta busca el último pedido completado y, a partir de ahí, calcula los dos periodos que compara. Este es el principio de la consulta del gráfico por regiones, tal como la escribió Claude; la consulta completa está en `sql/postgres/03_consulta_panel_regiones.sql`:

```sql
with b as (                       -- último día con pedidos completados
    select max(fecha_pedido) f
      from ventas_detalle
     where estado = 'Completado'
),
q as (                            -- los dos periodos que se comparan
    select date_trunc('quarter', f)::date                         as ini,
           f                                                      as fin,
           (date_trunc('quarter', f) - interval '3 months')::date as ini_ant,
           (date_trunc('quarter', f) - interval '3 months')::date
             + (f - date_trunc('quarter', f)::date)               as fin_ant
      from b
)
```

Si mañana entran pedidos nuevos en Supabase, el panel se actualiza solo, sin volver a pedírselo a Claude.

**4. Una IA no repite exactamente.** Con el mismo prompt, esta vez Claude se ciñó a la pregunta. Añadió el número de pedidos completados, pero no el desglose por producto ni el aviso de que buena parte del aumento es estacional, que sí aparecieron con los CSV. Si quieres el porqué, mejor pedirlo.

## Tercera prueba: Claude Data, otra vez con Snowflake

Con la respuesta del soporte y 397 $ de crédito gratuito hasta el 26 de diciembre, volví a Snowflake para repetir la prueba que había fallado.

### Paso 1. Poner un límite de gasto

Para no llevarme otro susto, lo primero fue poner un límite. Creé un monitor de recursos de 5 créditos para toda la cuenta: avisa al 50 % y, al llegar al 100 %, suspende todos los *warehouses* al momento, aunque haya consultas en marcha. El script es `sql/00_limite_gasto.sql`, y hay que ejecutarlo con el rol ACCOUNTADMIN. El monitor solo controla los *warehouses*; el almacenamiento y los servicios en la nube también gastan, pero en esta demo es una cantidad mínima.

![El monitor DEMO_LIMITE: 5 créditos para toda la cuenta, sin usar todavía](https://cdn-images-1.medium.com/max/1600/1*nWuA5WuoSNMnCsudlHJ4Zg.png)

*El monitor DEMO_LIMITE: 5 créditos para toda la cuenta, sin usar todavía*

### Paso 2. Volver a montar la demo con los mismos CSV

Al limpiar Snowflake había borrado los datos, así que tocaba cargarlos de nuevo. Esta vez no los generé con el script original: cargué los mismos dos CSV que usé con Claude Data y con Supabase, para que las cifras coincidan en todas las pruebas.

`sql/05_preparar_carga_csv.sql` crea, vacíos, el *warehouse* `CLAUDE_DATA_WH`, la base de datos `DEMO_CLAUDE_DATA` con el esquema `VENTAS`, las tablas `VENTAS_DETALLE` y `CLIENTES` y el rol de solo lectura `CLAUDE_DATA_LECTOR`. Uso los mismos nombres que la primera vez para que el script de conexión de Claude siga sirviendo tal cual.

![Las dos tablas, creadas y todavía vacías](https://cdn-images-1.medium.com/max/1600/1*l2iteD7BCXhwWbrqet5MFA.png)

*Las dos tablas, creadas y todavía vacías*

### Paso 3. Cargar los CSV desde Snowsight

No hace falta ninguna herramienta más: Snowsight carga archivos de hasta 250 MB en una tabla que ya existe.

**1. Cambiar el rol de la sesión.** El primer intento falló con «This role cannot create a table in DEMO_CLAUDE_DATA.VENTAS». El asistente de carga no usa el rol que eliges en la pestaña del editor, sino el de tu sesión, el que aparece abajo a la izquierda junto a tu nombre. El mío seguía siendo el de solo lectura de Claude, así que lo cambié a ACCOUNTADMIN desde ese menú, con *Switch role*.

**2. Elegir el archivo y la tabla.** En el menú de la izquierda, *Ingestion* › *Add Data* › *Load data into a Table*. Arrastré el CSV de ventas y elegí el esquema `DEMO_CLAUDE_DATA.VENTAS` y la tabla `VENTAS_DETALLE`. Sirve tanto `ventas_detalle.csv` como `ventas_detalle_postgres.csv`: los datos son idénticos, y Snowsight empareja las columnas por nombre sin distinguir mayúsculas de minúsculas. Encontró las 21.

![El asistente de carga de Snowsight, con el esquema y la tabla de destino](https://cdn-images-1.medium.com/max/1600/1*OIzlJ-6Oau4PtlUNVZjdrA.png)

*El asistente de carga de Snowsight, con el esquema y la tabla de destino*

**3. Revisar el formato.** En *View options*: la primera línea es la cabecera, los campos van separados por comas y pueden ir entre comillas dobles, que es lo que necesitan algunas filas del CSV. La pestaña *Table Preview* enseña los cinco primeros pedidos, para comprobar que cada valor cae en su columna. Después, *Load*.

![Las opciones de formato y la vista previa, antes de cargar](https://cdn-images-1.medium.com/max/1600/1*FQAjQ2PJ5DwinTTw4y4Dsw.png)

*Las opciones de formato y la vista previa, antes de cargar*

Con el rol ya cambiado, Snowsight cargó las 54.939 filas de ventas sin un solo error.

![Las 54.939 filas de ventas, cargadas en VENTAS_DETALLE](https://cdn-images-1.medium.com/max/1600/1*_QVZkzVTbZTaozBoDqTbUA.png)

*Las 54.939 filas de ventas, cargadas en VENTAS_DETALLE*

**4. Repetir con los clientes**, con su CSV y la tabla `CLIENTES`. Parecía un trámite, pero no salió hasta el tercer intento:

- **La tabla de destino.** El asistente recuerda la última tabla que usaste y seguía apuntando a `VENTAS_DETALLE`. Al cambiarla, el esquema saltó a `DEMO_CLAUDE_DATA.PUBLIC` y la tabla se quedó en blanco. Hay que volver a elegir `VENTAS` y la tabla `CLIENTES` que ya existe. Si no, Snowsight crea otra tabla `CLIENTES` en `PUBLIC` y la nuestra se queda vacía.
- **La cabecera.** Con el destino ya bien, la carga falló con «Numeric value ‘cliente_id’ is not recognized». Esta vez el asistente no había marcado que la primera línea de `clientes_postgres.csv` es la cabecera, e intentaba cargar el nombre de la columna como si fuera un número. Con las ventas lo había detectado solo. Se arregla en *View options* › *Header* › *First line contains header*.

A la tercera, la tabla `CLIENTES` quedó cargada, empezando por Supermercados Hispalis.

![La tabla CLIENTES ya cargada, en el Catalog explorer de Snowsight](https://cdn-images-1.medium.com/max/1600/1*X9_lW6QFj6oAUy216Ys17A.png)

*La tabla CLIENTES ya cargada, en el Catalog explorer de Snowsight*

Mi consejo: antes de pulsar *Load*, revisa siempre tres cosas: el esquema, la tabla y la opción de cabecera.

### Paso 4. Comprobar la carga

Antes de conectar nada, repetí en Snowflake la misma comprobación que había hecho en Supabase: contar pedidos y clientes, y sumar los ingresos del trimestre en curso, con todos los pedidos y solo con los completados. El script está en el repositorio, en `sql/06_comprobar_carga.sql`.

Las cuatro cifras coinciden al céntimo: 54.939 pedidos, 1.525 clientes, 9.786.495,30 € con todos los pedidos y 9.040.177,26 € solo con los completados. Los intentos fallidos no dejaron filas a medias, y los datos son los mismos en las tres pruebas.

![La comprobación en Snowflake da las mismas cifras que en Supabase](https://cdn-images-1.medium.com/max/1600/1*BA_NVB0MtWGruh7dMdH55w.png)

*La comprobación en Snowflake da las mismas cifras que en Supabase*

### Paso 5. Volver a conectar Claude

Volví a ejecutar `sql/03_conectar_claude.sql`, que crea el servidor MCP de Snowflake y unas credenciales OAuth nuevas. Después añadí otra vez el conector personalizado en Claude, con la URL del servidor, el *Client ID* y el *Client Secret*, e inicié sesión en Snowflake. El conector quedó en *Connected*.

![El conector de Snowflake, añadido y conectado en Claude](https://cdn-images-1.medium.com/max/1600/1*mhwXK02TyjWFKneBpqnoMA.png)

*El conector de Snowflake, añadido y conectado en Claude*

Y esta vez las consultas sí funcionaron. En una consulta de prueba, Claude entró con el rol de solo lectura `CLAUDE_DATA_LECTOR` y devolvió 54.939 pedidos, 1.525 clientes y 9.040.177,26 €, las mismas cifras de siempre. Lo que cambió fue la cuenta: ya no es de prueba, y según el soporte, el bloqueo «Access denied for trial accounts» es el que tienen por defecto las cuentas de prueba sin tarjeta.

### Paso 6. El panel, ahora desde Snowflake

Con el conector ya funcionando, repetí el prompt de la segunda prueba y solo cambié la última frase:

> *Construye un panel con los ingresos de Conservas Ardora en lo que va de trimestre, hasta el último día con datos, por región, y compáralos con el mismo periodo del trimestre anterior. Los datos están en Snowflake, en el esquema DEMO_CLAUDE_DATA.VENTAS del conector DEMO_CLAUDE_DATA.VENTAS.CLAUDE_MCP.*

En unos 3 minutos tenía el panel. Antes de cargar los datos, Claude me pidió permiso para usar el conector en el panel, porque las consultas se lanzan con el acceso de quien lo abre. Las cifras coinciden con las de las dos pruebas anteriores, porque las tres parten de los mismos CSV: 9.040.177 € frente a 5.999.334 €, un +50,7 %.

![El panel de Claude Data conectado a Snowflake: resumen y barras por región](https://cdn-images-1.medium.com/max/1600/1*vreA0bx0_TIZyc_Foy45lw.png)

*El panel de Claude Data conectado a Snowflake: resumen y barras por región*

![La curva acumulada y el detalle por región, leídos directamente de Snowflake](https://cdn-images-1.medium.com/max/1600/1*zekgfP9lkKJiruQpqA1iEw.png)

*La curva acumulada y el detalle por región, leídos directamente de Snowflake*

Un matiz, para ser justos: lo lancé en la misma conversación en la que había preparado Snowflake, así que Claude ya conocía las tablas y reutilizó el diseño del panel de la segunda prueba. Los datos, en cambio, salen solo de Snowflake. El tiempo no es del todo comparable.

Lo que sí cambia es el SQL. Para Supabase, Claude había usado `FILTER`, propio de PostgreSQL, que Snowflake no tiene; aquí escribió la misma consulta con `IFF` y `COUNT_IF`. La consulta completa está en `sql/07_consulta_panel_regiones.sql`:

```sql
round(sum(iff(v.fecha_pedido between q.ini and q.fin, v.importe_neto_eur, 0)), 2) as "ingresos_actual",
count_if(v.fecha_pedido between q.ini and q.fin) as "pedidos_actual",
```

Aquí termina mi prueba de Claude Data. Con dos CSV, conectado a Supabase o directamente a Snowflake, montó un panel correcto en cinco minutos o menos, sin escribir una sola fórmula. Pero por el camino aparecieron sus límites: Snowflake no me dejó conectarlo hasta que la cuenta dejó de ser de prueba, y para SQL Server ni siquiera encontré un conector gratuito. Justo ahí es donde Power BI juega en casa, así que empecé por ahí.

## Power BI: el mismo panel en Microsoft Fabric

### Su gran ventaja: los conectores

Antes de construir nada, Power BI ya parte con ventaja. Trae de serie los conectores de Power Query, y la lista es enorme. A 20 de diciembre de 2026, la página de conectores de Microsoft Learn recoge 221, y 220 funcionan en Power BI. Si, como yo, trabajas desde el navegador, cuentan los que funcionan en Power Query Online: 195, de los que 140 ya no están en versión preliminar. Algunos ejemplos:

- **Archivos:** Excel, Text/CSV, JSON, XML, PDF, Parquet y carpetas, también de SharePoint.
- **Bases de datos:** SQL Server, Oracle, MySQL, PostgreSQL, IBM Db2, SAP HANA, Teradata y Vertica.
- **Almacenes de datos en la nube:** Snowflake, Google BigQuery, Amazon Redshift, Amazon Athena y Databricks.
- **Microsoft Fabric y Azure:** Lakehouse, Warehouse, Azure SQL Database, Azure Synapse Analytics, Azure Data Lake Storage Gen2 y Azure Blob Storage.
- **Aplicaciones de negocio:** Dynamics 365, Dataverse, Salesforce, SharePoint Online, Exchange Online, Google Analytics y Smartsheet.
- **Genéricos:** Web, OData y ODBC, que abren la puerta a casi cualquier otro origen.

Y lo mejor: no se pagan aparte. [Power BI Desktop](https://learn.microsoft.com/power-bi/fundamentals/desktop-get-the-desktop?wt.mc_id=studentamb_637257) es una aplicación gratuita y trae todos estos conectores de serie, también los [conectores certificados](https://learn.microsoft.com/power-bi/connect-data/desktop-connector-extensibility?wt.mc_id=studentamb_637257) que desarrollan otras empresas y que Microsoft distribuye con cada versión mensual. Para orígenes que están dentro de la red de una empresa, como un SQL Server local, hace falta la [puerta de enlace de datos local](https://learn.microsoft.com/power-bi/connect-data/service-gateway-onprem?wt.mc_id=studentamb_637257), que también se descarga gratis. Lo que sí se paga es compartir los informes con otras personas en el servicio de Power BI, que exige licencias o una capacidad de Fabric, y, claro, el propio origen de datos: Snowflake, por ejemplo, cobra por el tiempo de cómputo.

Para comparar: la documentación de Claude Data nombra cinco almacenes de datos, y el resto depende de que exista un conector en Claude. PostgreSQL tiene varios, como Supabase o Neon. Para SQL Server u Oracle, en cambio, solo encontré Blaze SQL, un servicio intermedio de pago. En Power BI, los dos vienen de serie.

Elegí el servicio de Power BI, y no Power BI Desktop, por dos motivos. Desktop solo funciona en Windows y yo trabajo en Mac. Además, el servicio se usa desde el navegador, igual que Claude Data. Desde septiembre de 2025 también se pueden [crear y editar modelos semánticos en la web](https://learn.microsoft.com/power-bi/transform-model/service-edit-data-models?wt.mc_id=studentamb_637257), con más de 100 conectores. Para esta prueba trabajé sobre una capacidad F2 de Microsoft Fabric.

### Paso 1. Elegir cómo inicia sesión Power BI en Snowflake

El [conector de Snowflake](https://learn.microsoft.com/power-query/connectors/snowflake?wt.mc_id=studentamb_637257) ofrece tres formas de iniciar sesión. Usuario y contraseña, que Microsoft avisa de que quedará obsoleta, porque Snowflake está bloqueando las contraseñas sin segundo factor. La cuenta de Microsoft (Entra ID), que exige configurar antes la integración en Snowflake. Y el par de claves, una autenticación por certificado. Elegí el par de claves: es segura y solo necesita el Terminal.

### Paso 2. Crear un par de claves

En el Terminal del Mac, dos comandos crean dos archivos: `rsa_key.pub`, la clave pública, que va a Snowflake, y `rsa_key.p8`, la clave privada, que solo se sube en el formulario de Power BI. Nunca en un chat ni en GitHub.

```bash
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -out rsa_key.p8 -nocrypt
openssl rsa -in rsa_key.p8 -pubout -out rsa_key.pub
```

### Paso 3. Crear un usuario de servicio en Snowflake

Con `sql/08_usuario_powerbi.sql` creé el usuario `POWERBI_LECTOR`, de tipo `SERVICE`: no puede iniciar sesión con contraseña, solo con la clave. Le di el mismo rol de solo lectura que usa Claude, `CLAUDE_DATA_LECTOR`.

Aquí tropecé dos veces. La primera, ejecuté el script sin sustituir el texto de ejemplo por la clave, y Snowflake respondió «New public key rejected by current policy. Reason: ‘Invalid Public key’». La clave pública va en una sola línea, sin las líneas `BEGIN` y `END`, y este comando la deja así en el portapapeles: `grep -v "PUBLIC KEY" rsa_key.pub | tr -d '\n' | pbcopy`. La segunda, el botón azul de Snowsight solo ejecutó la sentencia en la que estaba el cursor, y el permiso del rol se quedó sin dar. Para lanzar el script entero hay que elegir *Run All* en la flecha de al lado.

### Paso 4. Un área de trabajo en la F2

En Power BI creé el área de trabajo *Ardora* y, en *License mode*, la asigné a mi capacidad F2. El rombo junto al nombre indica que está en una capacidad.

![El área de trabajo Ardora, asignada a la capacidad F2](https://cdn-images-1.medium.com/max/1600/1*84VYMFa_oU0Ojl0Vb6onJw.png)

*El área de trabajo Ardora, asignada a la capacidad F2*

### Paso 5. Conectar Power BI a Snowflake

Dentro del área de trabajo, *New item* › *Semantic model* abre la ventana *Get data* de Power Query. Busqué Snowflake y rellené el formulario así:

- **Server:** la dirección de la cuenta, **en minúsculas**, con el formato `tu-cuenta.snowflakecomputing.com`.
- **Warehouse:** `CLAUDE_DATA_WH`, el almacén de cómputo que ejecuta las consultas. Ojo, no es la base de datos.
- **Connectivity mode:** *Import*. El formulario también ofrece *DirectQuery*.
- **Role**, en *Advanced options*: `CLAUDE_DATA_LECTOR`. Es opcional, porque el usuario ya tiene ese rol por defecto.
- **Connection name:** `Snowflake Ardora`. Power BI propone uno con el nombre de la cuenta; cambiándolo, no aparece en las capturas.
- **Data gateway:** ninguna, porque Snowflake está en la nube.
- **Authentication kind:** *Key-pair*, con el usuario `POWERBI_LECTOR`.
- **Private key:** no se pega, sino que se sube el archivo `rsa_key.p8` con *Browse*. El formulario también permite leerla desde Azure Key Vault.

Mi primer intento tenía dos fallos: escribí el servidor sin el final `.snowflakecomputing.com` y puse la base de datos, `DEMO_CLAUDE_DATA`, donde iba el warehouse.

Y un tercero, mucho más difícil de ver. Con todo ya bien escrito, Power BI seguía respondiendo «Invalid credentials», y en el historial de inicios de sesión de Snowflake no constaba ningún intento de `POWERBI_LECTOR`. La clave no era el problema: la huella que Snowflake guardaba coincidía con la de mi clave pública. La pista me la dio un caso idéntico en la comunidad de Microsoft Fabric: el servidor tenía que ir en minúsculas. Lo había copiado en mayúsculas, como lo muestra Snowflake, y al escribirlo en minúsculas conectó a la primera.

Por fin, Power BI mostró las bases de datos que el rol de solo lectura puede ver, con `DEMO_CLAUDE_DATA` la primera.

![Power BI ya conectado a Snowflake: las bases de datos que ve el rol de solo lectura](https://cdn-images-1.medium.com/max/1600/1*2o1waT5OQulMABxsuiD_wg.png)

*Power BI ya conectado a Snowflake: las bases de datos que ve el rol de solo lectura*

### Paso 6. Elegir las tablas y crear el modelo semántico

En `DEMO_CLAUDE_DATA` › `VENTAS` marqué `VENTAS_DETALLE` y `CLIENTES` y pulsé *Transform data*. Se abrió el editor de Power Query con las dos tablas, cargadas en algo más de 5 segundos y con los tipos ya bien detectados: fechas, números y texto.

![Las dos tablas de Snowflake en el editor de Power Query, en el navegador](https://cdn-images-1.medium.com/max/1600/1*c-5p1Ee-SqGCGtRh0Gq61Q.png)

*Las dos tablas de Snowflake en el editor de Power Query, en el navegador*

Abajo, en la flecha junto a *Create a report*, elegí *Create a semantic model only* y lo llamé `Ardora_Snowflake`. Así se abre el editor de modelos en la web, donde se añaden las medidas antes de hacer el informe. Power BI detectó solo una relación entre las dos tablas, aunque para este panel no hace falta, porque todo sale de `VENTAS_DETALLE`.

![El modelo semántico Ardora_Snowflake, editado en el navegador](https://cdn-images-1.medium.com/max/1600/1*kjQaHtYCDr3Xv6xgWuoOxQ.png)

*El modelo semántico Ardora_Snowflake, editado en el navegador*

### Paso 7. Las medidas DAX

Aquí está la gran diferencia con Claude Data. Claude decidió solo cómo calcular «lo que va de trimestre» y lo escribió en SQL sin que se lo pidiera. En Power BI esa lógica la escribo yo, en DAX. Son tres medidas, todas en la tabla `VENTAS_DETALLE`, y están en `powerbi/medidas.dax`:

- **Ingresos trimestre actual:** busca el último día con pedidos completados, calcula el inicio de su trimestre y suma el importe neto de los pedidos completados entre las dos fechas. `REMOVEFILTERS` hace que ese último día sea el mismo para todas las regiones.
- **Ingresos trimestre anterior:** la misma suma, desde el inicio del trimestre anterior (`EDATE` con −3 meses) y durante el mismo número de días (`DATEDIFF`).
- **Variación %:** la diferencia entre las dos, dividida por la del trimestre anterior, con `DIVIDE` para evitar divisiones por cero.

![La medida «Ingresos trimestre actual», escrita en DAX en el editor web](https://cdn-images-1.medium.com/max/1600/1*4FCZ4ZYwN4hjDf-lu5KNcg.png)

*La medida «Ingresos trimestre actual», escrita en DAX en el editor web*

![La medida «Ingresos trimestre anterior»: el mismo número de días, tres meses antes](https://cdn-images-1.medium.com/max/1600/1*kb-n9ct1r_hMYRcQwLtylg.png)

*La medida «Ingresos trimestre anterior»: el mismo número de días, tres meses antes*

![La medida «Variación %»](https://cdn-images-1.medium.com/max/1600/1*0zujx8Z-91UvUIlQm7wWyw.png)

*La medida «Variación %»*

### Paso 8. El informe

Con las medidas listas, *New report* abre un lienzo en blanco. Monté tres tarjetas con las medidas, un gráfico de barras por región y una tabla con el detalle. Es más sencillo que el panel de Claude Data, sin resumen escrito ni curva acumulada, pero para la demo basta: las cifras salen idénticas, al euro. 9.040.177 € frente a 5.999.334 €, un +50,7 %, y Galicia, con 2.837.605 € frente a 1.973.665 €, un +43,8 %.

![El informe de Power BI sobre Snowflake: las mismas cifras que el panel de Claude Data](https://cdn-images-1.medium.com/max/1600/1*bIur-ySrB8J2LL8dw5wZxA.png)

*El informe de Power BI sobre Snowflake: las mismas cifras que el panel de Claude Data*

La diferencia está en el camino. En Claude Data escribí una frase, y Claude decidió el cálculo, el diseño y los textos. En Power BI elegí cada visual, cada campo y cada medida, y escribí el DAX. Es más trabajo, pero también más control: el modelo semántico queda listo para reutilizarlo en otros informes, programar su actualización y compartirlo.

### Cómo mejorar el informe, para practicar

Para la demo me quedé aquí, pero si quieres practicar, estas mejoras acercan el informe al panel de Claude Data. Todas se hacen desde el navegador:

**1. Un solo gráfico de barras.** Con el gráfico seleccionado, marca la segunda medida en el panel *Data*: las dos barras de cada región quedan juntas, como en Claude Data. Después, en sus *…* › *Sort axis*, ordénalo por *Ingresos trimestre actual*.

**2. Cifras completas en las tarjetas.** En *Format visual* › *Callout value* › *Display units*, elige *None*: la tarjeta mostrará 9.040.177 € en lugar de 9M €.

**3. Colorear la variación.** En la tabla, *Format visual* › *Cell elements*, elige *Variación %* y activa el color de fondo con una escala: se ve de un vistazo qué regiones crecen más.

**4. Añadir filtros.** Crea segmentadores (*Slicer*) con `SEGMENTO`, `CANAL_VENTA` y `CATEGORIA`. Las medidas ya están preparadas: el último día con datos se calcula sin filtros, así que la comparación de 67 días no cambia al filtrar.

**5. Un subtítulo que se actualiza solo.** Esta medida, en una tarjeta debajo del título, dice hasta qué día llegan los datos:

```
Datos hasta =
VAR _fin =
    CALCULATE (
        MAX ( VENTAS_DETALLE[FECHA_PEDIDO] ),
        REMOVEFILTERS ( VENTAS_DETALLE ),
        VENTAS_DETALLE[ESTADO] = "Completado"
    )
RETURN "Datos hasta el " & FORMAT ( _fin, "dd/mm/yyyy" )
```

**6. La curva acumulada.** Es el ejercicio más avanzado. Hace falta una tabla de fechas, marcada como tal y relacionada con `FECHA_PEDIDO`, y una medida que acumule los ingresos por día del trimestre. Claude Data lo resolvió en su SQL; en Power BI es un buen ejercicio de DAX.

**7. Probar Copilot.** Con una capacidad F2 o superior, Copilot en Power BI puede crear una página de informe a partir de una petición. Es lo más parecido a Claude Data dentro de Power BI, y esa comparación daría para otro artículo.

## Lo que aprendí comparando periodos

La lección más valiosa no vino de ninguna de las dos herramientas. Con datos hasta el 24 de noviembre, Sur caía un 1,5 % frente al mismo periodo del trimestre anterior. Con datos hasta el 6 de diciembre, la misma región crecía un 26,5 %.

El negocio no había cambiado: el trimestre en curso había sumado una semana de diciembre, el mes fuerte de una conservera, mientras que el periodo de comparación seguía siendo verano.

Ninguna herramienta, con IA o sin ella, decide por ti qué comparación tiene sentido. Lo que sí ayuda es una herramienta que lo avise. Claude Data lo hizo sin que se lo pidiera: atribuyó el 91,7 % del aumento a los packs de Navidad y comparó también con los mismos días de 2025, con los que la subida baja del +50,7 % a un +30 %. En un negocio estacional, la comparación correcta probablemente sea **con el mismo periodo del año anterior**.

## Frente a frente

Así quedan las dos herramientas después de las pruebas:

![Claude Data y el servicio de Power BI, frente a frente](../assets/frente-a-frente.png)

*Claude Data y el servicio de Power BI, frente a frente*

## Cuándo usaría cada una

- **Claude Data, para la primera pregunta:** explorar un tema nuevo, enseñar un prototipo a negocio en minutos o cuando necesito la explicación además de la cifra.
- **Power BI, para el informe que se queda:** el que se publica, se actualiza solo, se comparte con muchos usuarios y cruza varios orígenes de datos.
- **Las dos a la vez:** el panel de Claude Data sirve como especificación del informe de Power BI. Es lo que hice aquí: su consulta SQL me dio la lógica que luego escribí en DAX.

## Conclusión

Claude Data es rápido y, para una primera aproximación, está genial. Con una sola frase y sin escribir una fórmula montó un panel correcto en cinco minutos o menos, con las mismas cifras al euro que mi informe de Power BI. Además explicó el porqué del crecimiento y no cayó en la trampa de las devoluciones.

Pero después de este experimento, mi opinión es clara: a Claude Data todavía le queda mucho para llegar al nivel de Power BI.

- **Tiene muchos menos conectores.** Power BI trae de serie más de 200; Claude Data depende de que exista un conector, y para SQL Server ni siquiera encontré uno gratuito.
- **Conectarse en directo es complejo.** Con Snowflake tuve que crear con SQL un servidor MCP, una integración OAuth y un rol de solo lectura. En Power BI basta con elegir el conector y rellenar un formulario.
- **Los gráficos no interactúan de serie.** En Power BI, al pulsar una barra se filtra el resto del informe sin hacer nada. En Claude Data solo lo tuve porque se lo pedí.
- **Los filtros hay que pedirlos**, y para eso hay que tener claro qué quieres filtrar. En Power BI basta con añadir un segmentador.

Power BI es, hoy, una herramienta mucho más completa: modelo semántico reutilizable, actualización programada, interacción entre visuales, cientos de conectores y Copilot integrado. Claude Data es un buen compañero para empezar, no un sustituto.

Mi recomendación: **Claude Data para la primera pregunta, Power BI para el informe que se queda.**

## Para repetirlo

Todo está en el repositorio [AbenFdez/ClaudeData-VS-PowerBI](https://github.com/AbenFdez/ClaudeData-VS-PowerBI):

- **data/**: los dos CSV del experimento, también en la versión con la cabecera en minúsculas para Supabase.
- **sql/**: los scripts de Snowflake: generar los datos, conectar Claude, exportar, cargar los CSV, el límite de gasto y el usuario de Power BI.
- **sql/postgres/**: los scripts de Supabase (PostgreSQL).
- **powerbi/medidas.dax**: las medidas DAX del informe.
- **docs/guion-demo.md**: las preguntas de la demo de Claude Data.

## Fuentes

- Anthropic: [Get started with Claude Data](https://support.claude.com/en/articles/17454700-get-started-with-claude-data)
- Anthropic: [Dashboards and Motion](https://claude.com/resources/articles/dashboards-and-motion)
- Snowflake: [Trial accounts](https://docs.snowflake.com/en/user-guide/admin-trial-account)
- Snowflake: [Access payment history](https://docs.snowflake.com/user-guide/billing-payment-history)
- Supabase: [Model context protocol (MCP)](https://supabase.com/docs/guides/getting-started/mcp)
- Supabase: [Pricing](https://supabase.com/pricing)
- Microsoft Learn: [Connectors in Power Query](https://learn.microsoft.com/power-query/connectors/?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Data sources for the Power BI service](https://learn.microsoft.com/power-bi/connect-data/service-get-data?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Snowflake (Power Query connector)](https://learn.microsoft.com/power-query/connectors/snowflake?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Get Power BI Desktop](https://learn.microsoft.com/power-bi/fundamentals/desktop-get-the-desktop?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Connector extensibility in Power BI](https://learn.microsoft.com/power-bi/connect-data/desktop-connector-extensibility?wt.mc_id=studentamb_637257)
- Microsoft Learn: [What is an on-premises data gateway?](https://learn.microsoft.com/power-bi/connect-data/service-gateway-onprem?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Edit semantic models in the Power BI service](https://learn.microsoft.com/power-bi/transform-model/service-edit-data-models?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Create reports in the Power BI service with Copilot](https://learn.microsoft.com/power-bi/create-reports/copilot-create-report?wt.mc_id=studentamb_637257)
- Microsoft Learn: [Power BI service features for free users](https://learn.microsoft.com/power-bi/consumer/end-user-features?wt.mc_id=studentamb_637257)
- Microsoft: [Power BI pricing](https://www.microsoft.com/en-us/power-platform/products/power-bi/pricing)
- Microsoft Fabric Community: [Editing semantic models in the Power BI service (GA)](https://community.fabric.microsoft.com/blog/fbc_pbiupdatesblog/deep-dive-into-editing-semantic-models-in-the-power-bi-service-generally-availab/5174058)
- Microsoft Fabric Community: [Fabric Snowflake connector returns “Invalid credentials” with Key-Pair](https://community.fabric.microsoft.com/discussions/ac_dataengineering/fabric-snowflake-connector-returns-invalid-credentials-with-key-pair-despite-val/5332744)
