/* =============================================================================
   Conservas Ardora en PostgreSQL (Supabase)
   03_consulta_panel_regiones.sql: la consulta que escribió Claude Data para el
   gráfico «Ingresos por región» del panel conectado a Supabase.

   No hay que ejecutarla: el panel la guarda y la lanza contra Supabase, a través
   del conector Supabase_Conservas_Ardora, cada vez que se abre.
   Solo he cambiado el formato (saltos de línea y comentarios) para leerla mejor.

   Resultado a 20 de diciembre de 2026: del 1 de octubre al 6 de diciembre,
   9.040.177,26 €, frente a 5.999.333,85 € del 1 de julio al 5 de septiembre (+50,7 %).
============================================================================= */

with b as (                                  -- último día con pedidos completados
    select max(fecha_pedido) f
      from ventas_detalle
     where estado = 'Completado'
),
q as (                                       -- los dos periodos que se comparan
    select date_trunc('quarter', f)::date                              as ini,      -- inicio del trimestre en curso
           f                                                           as fin,
           (date_trunc('quarter', f) - interval '3 months')::date      as ini_ant,  -- inicio del trimestre anterior
           (date_trunc('quarter', f) - interval '3 months')::date
             + (f - date_trunc('quarter', f)::date)                    as fin_ant,  -- mismo número de días
           f - date_trunc('quarter', f)::date + 1                      as dias
      from b
)
select v.region,
       round(sum(v.importe_neto_eur) filter (where v.fecha_pedido between q.ini and q.fin), 2)         as ingresos_actual,
       round(sum(v.importe_neto_eur) filter (where v.fecha_pedido between q.ini_ant and q.fin_ant), 2) as ingresos_anterior,
       count(*) filter (where v.fecha_pedido between q.ini and q.fin)                                  as pedidos_actual,
       count(*) filter (where v.fecha_pedido between q.ini_ant and q.fin_ant)                          as pedidos_anterior,
       q.ini::text as inicio_actual, q.fin::text as fin_actual,
       q.ini_ant::text as inicio_anterior, q.fin_ant::text as fin_anterior, q.dias
  from ventas_detalle v
 cross join q
 where v.estado = 'Completado'
   and (v.fecha_pedido between q.ini and q.fin
        or v.fecha_pedido between q.ini_ant and q.fin_ant)
 group by v.region, q.ini, q.fin, q.ini_ant, q.fin_ant, q.dias
 order by ingresos_actual desc;
