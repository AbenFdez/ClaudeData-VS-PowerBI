/* =============================================================================
   Conservas Ardora en Snowflake
   06_comprobar_carga.sql: comprueba que la carga de los CSV ha ido bien.
   Es la misma comprobación que hicimos en PostgreSQL (sql/postgres/02_comprobar.sql).

   Resultado esperado:
     PEDIDOS                         54939
     CLIENTES                         1525
     TRIMESTRE_TODOS_LOS_PEDIDOS   9786495.30
     TRIMESTRE_SOLO_COMPLETADOS    9040177.26
============================================================================= */

use role accountadmin;
use warehouse claude_data_wh;
use schema demo_claude_data.ventas;

select
    (select count(*) from ventas_detalle) as pedidos,
    (select count(*) from clientes)       as clientes,
    (select sum(importe_neto_eur)
       from ventas_detalle
      where trimestre_inicio = '2026-10-01')                          as trimestre_todos_los_pedidos,
    (select sum(importe_neto_eur)
       from ventas_detalle
      where trimestre_inicio = '2026-10-01' and estado = 'Completado') as trimestre_solo_completados;
