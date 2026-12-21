/* =============================================================================
   Conservas Ardora en PostgreSQL (Supabase)
   02_comprobar.sql: comprueba que la carga ha ido bien.

   Resultado esperado (los mismos datos que en Snowflake):
     pedidos                         54939
     clientes                         1525
     trimestre_todos_los_pedidos   9786495.30
     trimestre_solo_completados    9040177.26
============================================================================= */

select
    (select count(*) from public.ventas_detalle) as pedidos,
    (select count(*) from public.clientes)       as clientes,
    (select sum(importe_neto_eur)
       from public.ventas_detalle
      where trimestre_inicio = date '2026-10-01')                          as trimestre_todos_los_pedidos,
    (select sum(importe_neto_eur)
       from public.ventas_detalle
      where trimestre_inicio = date '2026-10-01' and estado = 'Completado') as trimestre_solo_completados;
