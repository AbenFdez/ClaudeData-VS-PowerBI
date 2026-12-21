/* =============================================================================
   Conservas Ardora en Snowflake
   08_usuario_powerbi.sql: crea el usuario con el que Power BI (Microsoft Fabric)
   lee la demo, con autenticación por par de claves (key pair) y sin contraseña.

   Antes, en el Terminal del Mac, genera las claves (no se suben a ningún sitio):
     mkdir -p ~/claves-snowflake && cd ~/claves-snowflake
     openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -out rsa_key.p8 -nocrypt
     openssl rsa -in rsa_key.p8 -pubout -out rsa_key.pub
     grep -v "PUBLIC KEY" rsa_key.pub | tr -d '\n' | pbcopy

   La última línea copia la clave PÚBLICA, en una sola línea, al portapapeles.
   Pégala abajo, en lugar de PEGA_AQUI_LA_CLAVE_PUBLICA.
   ⚠ La clave PRIVADA (rsa_key.p8) solo se usa en el formulario de Power BI.
     No la pegues en chats, diapositivas ni en GitHub.

   Dónde se ejecuta: Snowsight › Workspaces › Add new › SQL File › Run All.
============================================================================= */

use role accountadmin;

-- Usuario de servicio: no puede iniciar sesión con contraseña
create or replace user powerbi_lector
  type = service
  default_role = claude_data_lector
  default_warehouse = claude_data_wh
  rsa_public_key = 'PEGA_AQUI_LA_CLAVE_PUBLICA'
  comment = 'Power BI (Microsoft Fabric): solo lectura de DEMO_CLAUDE_DATA.VENTAS';

-- El mismo rol de solo lectura que usa Claude
grant role claude_data_lector to user powerbi_lector;

-- Comprobación: debe salir una fila con TYPE = SERVICE y HAS_RSA_PUBLIC_KEY = true
show users like 'POWERBI_LECTOR';
