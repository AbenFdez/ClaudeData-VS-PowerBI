/* =============================================================================
   Conservas Ardora en Snowflake
   05_preparar_carga_csv.sql: vuelve a crear la demo, esta vez para cargar los
   mismos dos CSV que usamos con Claude Data y con PostgreSQL. Así las cifras
   coinciden en todas las pruebas.

   Dónde se ejecuta: Snowsight › Workspaces › + › SQL File › pegar › Run All.
   Arriba, en el selector de rol de la pestaña, tiene que poner ACCOUNTADMIN.

   Crea, vacíos:
   - el warehouse CLAUDE_DATA_WH (el más pequeño, se apaga tras 1 minuto sin uso);
   - la base de datos DEMO_CLAUDE_DATA con el esquema VENTAS;
   - las tablas VENTAS_DETALLE y CLIENTES, con las mismas columnas que los CSV;
   - el rol de solo lectura CLAUDE_DATA_LECTOR, el que usará Claude.

   Después, los datos se cargan desde Snowsight con data/ventas_detalle.csv y
   data/clientes.csv (los originales, con las cabeceras en mayúsculas).
   ⚠ CREATE OR REPLACE DATABASE borra y recrea DEMO_CLAUDE_DATA entera.
============================================================================= */

use role accountadmin;

-- El motor de consultas: el más pequeño y que se apaga solo
create warehouse if not exists claude_data_wh
  warehouse_size = 'XSMALL'
  auto_suspend = 60
  auto_resume = true
  initially_suspended = true;
use warehouse claude_data_wh;

-- Base de datos y esquema, los mismos nombres que la primera vez
create or replace database demo_claude_data;
create schema demo_claude_data.ventas;
use schema demo_claude_data.ventas;

-- Un pedido por fila: lo mismo que la vista V_VENTAS_DETALLE que exportamos
create or replace table ventas_detalle (
    pedido_id          number(10,0) primary key,
    fecha_pedido       date not null,
    mes                date,
    trimestre_inicio   date,
    region             varchar,
    pais               varchar,
    ciudad             varchar,
    nombre_cliente     varchar,
    segmento           varchar,
    canal_alta         varchar,
    producto           varchar,
    categoria          varchar,
    canal_venta        varchar,
    cajas              number(10,0),
    precio_caja_eur    number(10,2),
    descuento_pct      number(5,2),
    importe_bruto_eur  number(12,2),
    importe_neto_eur   number(12,2),
    coste_eur          number(12,2),
    margen_eur         number(12,2),
    estado             varchar
) comment = 'Conservas Ardora (empresa ficticia): un pedido por fila. Los ingresos son IMPORTE_NETO_EUR de los pedidos con ESTADO = Completado.';

-- Un cliente por fila
create or replace table clientes (
    cliente_id      number(10,0) primary key,
    nombre_cliente  varchar not null,
    region          varchar,
    ciudad          varchar,
    pais            varchar,
    segmento        varchar,
    canal_alta      varchar,
    fecha_alta      date
) comment = 'Conservas Ardora (empresa ficticia): un cliente por fila.';

-- Rol de solo lectura para Claude, como en la primera prueba
create role if not exists claude_data_lector comment = 'Lectura de DEMO_CLAUDE_DATA para Claude Data';
grant role claude_data_lector to role sysadmin;
grant usage on warehouse claude_data_wh               to role claude_data_lector;
grant usage on database  demo_claude_data             to role claude_data_lector;
grant usage on schema    demo_claude_data.ventas      to role claude_data_lector;
grant select on all tables    in schema demo_claude_data.ventas to role claude_data_lector;
grant select on future tables in schema demo_claude_data.ventas to role claude_data_lector;

-- El rol también para tu usuario, igual que en 01_crear_demo.sql
set sql_grant = (select 'GRANT ROLE CLAUDE_DATA_LECTOR TO USER "' || current_user() || '"');
execute immediate $sql_grant;

-- Comprobación: deben salir las dos tablas, vacías (rows = 0)
show tables in schema demo_claude_data.ventas;
