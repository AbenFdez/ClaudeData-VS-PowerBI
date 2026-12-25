/* =============================================================================
   Conservas Ardora en Snowflake
   99_limpieza.sql: borra todo lo que crean los scripts de la demo.

   Dónde se ejecuta: Snowsight › Workspaces › + › SQL File › pegar › Run All.
   Arriba, en el selector de rol de la pestaña, tiene que poner ACCOUNTADMIN.

   ⚠ No se puede deshacer. En cuanto lo ejecutes, dejarán de cargar:
     - el panel de Claude Data conectado a Snowflake;
     - el modelo semántico y el informe de Power BI que leen de Snowflake.

   Borra:
     - el usuario de servicio de Power BI, POWERBI_LECTOR (08);
     - la integración OAuth de Claude, CLAUDE_OAUTH (03);
     - la base de datos DEMO_CLAUDE_DATA, con las tablas y el servidor MCP (01, 03, 05);
     - el warehouse CLAUDE_DATA_WH y el rol CLAUDE_DATA_LECTOR (01, 05).
   Y devuelve tu rol por defecto a ACCOUNTADMIN (03 lo había cambiado).

   El monitor de gasto DEMO_LIMITE (00) se queda a propósito: no cuesta nada y
   sigue frenando cualquier warehouse hasta que Snowflake cierre la cuenta.

   Después:
     - En Claude, quita el conector DEMO_CLAUDE_DATA.VENTAS.CLAUDE_MCP.
     - En Power BI, borra el modelo semántico Ardora_Snowflake o desactiva su
       actualización programada, si la configuraste.
     - Borra la clave privada rsa_key.p8 de tu ordenador: ya no sirve para nada.
============================================================================= */

use role accountadmin;

-- 1. Tu rol por defecto vuelve a ser ACCOUNTADMIN
set sql_rol = (select 'alter user "' || current_user() || '" set default_role = accountadmin');
execute immediate $sql_rol;

-- 2. El usuario de Power BI
drop user if exists powerbi_lector;

-- 3. La integración OAuth de Claude
drop security integration if exists claude_oauth;

-- 4. La base de datos, con las tablas y el servidor MCP
drop database if exists demo_claude_data;

-- 5. El warehouse y el rol de solo lectura
drop warehouse if exists claude_data_wh;
drop role if exists claude_data_lector;

-- Comprobación: CLAUDE_DATA_WH ya no debe aparecer. Si queda algún otro
-- warehouse, como COMPUTE_WH, que trae la cuenta, comprueba que su STATE es
-- SUSPENDED: suspendido no gasta créditos.
show warehouses;
