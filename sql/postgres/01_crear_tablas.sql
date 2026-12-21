/* =============================================================================
   Conservas Ardora en PostgreSQL (Supabase)
   01_crear_tablas.sql: crea las dos tablas vacías.

   Dónde se ejecuta: Supabase › SQL Editor › New query › pegar › Run.
   Después se cargan los datos desde el Table Editor con los archivos
   data/ventas_detalle_postgres.csv y data/clientes_postgres.csv.
   Son los mismos CSV exportados de Snowflake, con las cabeceras en minúsculas.
============================================================================= */

-- Un pedido por fila: la misma vista V_VENTAS_DETALLE que exportamos de Snowflake
create table public.ventas_detalle (
    pedido_id          integer primary key,
    fecha_pedido       date    not null,
    mes                date,            -- primer día del mes del pedido
    trimestre_inicio   date,            -- primer día del trimestre del pedido
    region             text,
    pais               text,
    ciudad             text,
    nombre_cliente     text,
    segmento           text,
    canal_alta         text,
    producto           text,
    categoria          text,
    canal_venta        text,
    cajas              integer,
    precio_caja_eur    numeric(10,2),
    descuento_pct      numeric(5,2),
    importe_bruto_eur  numeric(12,2),
    importe_neto_eur   numeric(12,2),
    coste_eur          numeric(12,2),
    margen_eur         numeric(12,2),
    estado             text             -- Completado, Devuelto o Cancelado
);

-- Un cliente por fila, con su región y la fecha de alta
create table public.clientes (
    cliente_id      integer primary key,
    nombre_cliente  text not null,
    region          text,
    ciudad          text,
    pais            text,
    segmento        text,
    canal_alta      text,
    fecha_alta      date
);

comment on table public.ventas_detalle is 'Conservas Ardora (empresa ficticia): un pedido por fila. Los ingresos son importe_neto_eur de los pedidos con estado Completado.';
comment on table public.clientes is 'Conservas Ardora (empresa ficticia): un cliente por fila.';
