/* =============================================================================
   Conservas Ardora en Snowflake
   00_limite_gasto.sql: pone un límite de gasto antes de empezar la demo.

   Dónde se ejecuta: Snowsight › Workspaces › + › SQL File › pegar › Run All.
   Arriba, en el selector de rol de la pestaña, tiene que poner ACCOUNTADMIN.

   Crea un monitor de recursos de 5 créditos para toda la cuenta:
   - al 50 % avisa por correo;
   - al 100 % suspende todos los warehouses al momento, aunque haya consultas en marcha.
   Solo controla los warehouses: el almacenamiento y los servicios de la nube no,
   aunque en esta demo su gasto es mínimo.
============================================================================= */

use role accountadmin;

create or replace resource monitor demo_limite
  with credit_quota = 5
       frequency = monthly
       start_timestamp = immediately
  triggers on 50 percent do notify
           on 100 percent do suspend_immediate;

-- Lo aplica a toda la cuenta
alter account set resource_monitor = demo_limite;

-- Comprobación: debe salir DEMO_LIMITE con CREDIT_QUOTA = 5 y LEVEL = ACCOUNT
show resource monitors;
