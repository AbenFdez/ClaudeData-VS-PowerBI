/* =============================================================================
   Conservas Ardora en Snowflake
   07_consulta_panel_regiones.sql: la consulta del gráfico «Ingresos por región»
   del panel de Claude Data conectado a Snowflake.

   No hay que ejecutarla: el panel la guarda y la lanza contra Snowflake, a través
   del conector DEMO_CLAUDE_DATA.VENTAS.CLAUDE_MCP, cada vez que se abre.
   Es la misma lógica que sql/postgres/03_consulta_panel_regiones.sql, pero
   Snowflake no tiene FILTER: los importes se suman con IFF y los pedidos se
   cuentan con COUNT_IF.

   Resultado a 20 de diciembre de 2026: del 1 de octubre al 6 de diciembre,
   9.040.177,26 €, frente a 5.999.333,85 € del 1 de julio al 5 de septiembre (+50,7 %).
============================================================================= */

with b as (
  select max(fecha_pedido) as f from demo_claude_data.ventas.ventas_detalle where estado = 'Completado'
), q as (
  select date_trunc('quarter', f) as ini, f as fin,
         dateadd(month, -3, date_trunc('quarter', f)) as ini_ant,
         dateadd(day, datediff(day, date_trunc('quarter', f), f), dateadd(month, -3, date_trunc('quarter', f))) as fin_ant,
         datediff(day, date_trunc('quarter', f), f) + 1 as dias
  from b
)
select v.region as "region",
       round(sum(iff(v.fecha_pedido between q.ini and q.fin, v.importe_neto_eur, 0)), 2) as "ingresos_actual",
       round(sum(iff(v.fecha_pedido between q.ini_ant and q.fin_ant, v.importe_neto_eur, 0)), 2) as "ingresos_anterior",
       count_if(v.fecha_pedido between q.ini and q.fin) as "pedidos_actual",
       count_if(v.fecha_pedido between q.ini_ant and q.fin_ant) as "pedidos_anterior",
       to_varchar(q.ini) as "inicio_actual", to_varchar(q.fin) as "fin_actual",
       to_varchar(q.ini_ant) as "inicio_anterior", to_varchar(q.fin_ant) as "fin_anterior", q.dias as "dias"
from demo_claude_data.ventas.ventas_detalle v
cross join q
where v.estado = 'Completado'
  and (v.fecha_pedido between q.ini and q.fin or v.fecha_pedido between q.ini_ant and q.fin_ant)
group by v.region, q.ini, q.fin, q.ini_ant, q.fin_ant, q.dias
order by "ingresos_actual" desc;
