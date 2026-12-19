



-- Limpiesa de datos: usar como depurador
-- limpieza para poder ejecutar el script nuevamente
-- La primera vez dara errores porque los objetos aun no existen



-- Elimina los sinonimos publicos
DROP PUBLIC SYNONYM syn_cliente;
DROP PUBLIC SYNONYM syn_tarjeta;
DROP PUBLIC SYNONYM syn_cuota;
DROP PUBLIC SYNONYM syn_pago;
DROP PUBLIC SYNONYM syn_cobro;

-- Elimina los usuarios junto con sus objetos
DROP USER PRY2205_EFT_CON CASCADE;
DROP USER PRY2205_EFT_DES CASCADE;
DROP USER PRY2205_EFT CASCADE;

-- Elimina los roles
DROP ROLE PRY2205_ROL_D;
DROP ROLE PRY2205_ROL_C;



-- Usuario SYSTEM
-- usuarios - roles - privilegios
SHOW USER;



-- Usuario dueño de las tablas, vista, indices y sinonimos
CREATE USER PRY2205_EFT IDENTIFIED BY "ClaveSegura123"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

-- Usuario desarrollador, construye el informe de cobros
CREATE USER PRY2205_EFT_DES IDENTIFIED BY "ClaveSegura123"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

-- Usuario de consulta, ejecuta los informes
CREATE USER PRY2205_EFT_CON IDENTIFIED BY "ClaveSegura123"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

-- Roles para agrupar los accesos de consulta
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_C;

-- El dueño puede conectarse, crear sus objetos y sinonimos
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE SYNONYM, CREATE PUBLIC SYNONYM TO PRY2205_EFT;

-- El desarrollador puede conectarse y crear tablas, secuencias y disparadores
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE,
      CREATE TRIGGER TO PRY2205_EFT_DES;

-- El usuario de consulta solo puede conectarse
GRANT CREATE SESSION TO PRY2205_EFT_CON;

-- Asigna cada rol a su usuario
GRANT PRY2205_ROL_D TO PRY2205_EFT_DES;
GRANT PRY2205_ROL_C TO PRY2205_EFT_CON;



-- Nota: ejecutar antes el script de Poblamiento de Datos.



-- Sinonimos publicos para las tablas que usan otros usuarios
CREATE PUBLIC SYNONYM syn_cliente FOR PRY2205_EFT.CLIENTE;
CREATE PUBLIC SYNONYM syn_tarjeta FOR PRY2205_EFT.TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_cuota FOR PRY2205_EFT.CUOTA_TRANSAC_TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_pago FOR PRY2205_EFT.PAGO_MENSUAL_TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_cobro FOR PRY2205_EFT.COBRO_MENSUAL_TARJETA;

-- Sinonimos privados para las tablas que solo usa el dueño
CREATE SYNONYM psyn_tipo_cliente FOR TIPO_CLIENTE;
CREATE SYNONYM psyn_profesion FOR PROFESION_OFICIO;
CREATE SYNONYM psyn_comuna FOR COMUNA;
CREATE SYNONYM psyn_region FOR REGION;

-- El rol D consulta solo las tablas necesarias para el informe
GRANT SELECT ON syn_cliente TO PRY2205_ROL_D;
GRANT SELECT ON syn_tarjeta TO PRY2205_ROL_D;
GRANT SELECT ON syn_cuota TO PRY2205_ROL_D;
GRANT SELECT ON syn_pago TO PRY2205_ROL_D;

-- El rol C consulta el informe de cobros
GRANT SELECT ON syn_cobro TO PRY2205_ROL_C;

-- El desarrollador carga el informe
GRANT INSERT ON syn_cobro TO PRY2205_EFT_DES;

-- Permiso directo para que el desarrollador pueda compartir el informe
GRANT SELECT ON syn_cobro TO PRY2205_EFT_DES WITH GRANT OPTION;



-- Resolucion de Casos



-- Caso 2: informe cobro Mensual
-- Usuario: PRY2205_EFT_DES
-- Ver cuanto debe pagar cada tarjeta en el mes
-- datos del cliente, cupos, cuota del mes, saldo anterior y fecha del ultimo pago.
-- El informe se guarda en la tabla COBRO_MENSUAL_TARJETA.

-- Construye el informe del mes en la tabla de cobros
INSERT INTO syn_cobro
       (fecha_proceso, nro_tarjeta, run_cliente, nombre_cliente,
        cupo_total_asignado, cupo_disponible_antes_pago, valor_pago_mes,
        saldo_pago_mes_ant, valor_total_pagar_mes,
        cupo_disponible_dp_pago, fecha_ultimo_pago)
SELECT periodo,
       nro_tarjeta,
       run_cliente,
       nombre_cliente,
       cupo_total_asignado,
       cupo_disp_antes,
       valor_pago_mes,
       saldo_mes_ant,
       valor_pago_mes + saldo_mes_ant AS valor_total_pagar_mes,
       cupo_disp_antes + valor_pago_mes AS cupo_disp_dp_pago,
       fecha_ultimo_pago
FROM (
      SELECT TO_NUMBER(TO_CHAR(p.mes_proceso, 'YYYYMM')) AS periodo,
             t.nro_tarjeta,
             c.numrun || '-' || c.dvrun AS run_cliente,
             UPPER(c.pnombre || ' ' || c.appaterno) AS nombre_cliente,
             t.cupo_compra + t.cupo_super_avance AS cupo_total_asignado,
             t.cupo_disp_compra + t.cupo_disp_sp_avance AS cupo_disp_antes,
             ROUND(SUM(cu.valor_cuota)) AS valor_pago_mes,
             -- Saldo pendiente del mes anterior (0 si no tiene pago registrado)
             NVL((SELECT SUM(pa.saldo_por_pagar)
                  FROM   syn_pago pa
                  WHERE  pa.nro_tarjeta = t.nro_tarjeta
                  AND    TRUNC(pa.fecha_vencimiento, 'MM') = ADD_MONTHS(p.mes_proceso, -1)), 0) AS saldo_mes_ant,
             -- Fecha del ultimo pago realizado por la tarjeta
             (SELECT MAX(pa.fecha_pago)
              FROM   syn_pago pa
              WHERE  pa.nro_tarjeta = t.nro_tarjeta) AS fecha_ultimo_pago
      FROM   syn_tarjeta t
             JOIN syn_cliente c ON c.numrun = t.numrun
             JOIN syn_cuota cu  ON cu.nro_tarjeta = t.nro_tarjeta
             CROSS JOIN (SELECT TRUNC(MAX(fecha_pago), 'MM') AS mes_proceso
                         FROM   syn_pago) p
      WHERE  TRUNC(cu.fecha_venc_cuota, 'MM') = p.mes_proceso
      GROUP BY p.mes_proceso, t.nro_tarjeta, c.numrun, c.dvrun,
               c.pnombre, c.appaterno, t.cupo_compra, t.cupo_super_avance,
               t.cupo_disp_compra, t.cupo_disp_sp_avance
     )
ORDER BY periodo;

-- Confirma los cambios o procesos efectuados.
COMMIT;

-- Da permiso a PRY2205_EFT_CON para consultar el informe
GRANT SELECT ON syn_cobro TO PRY2205_EFT_CON;

-- USUARIO: PRY2205_EFT_CON
SHOW USER;

SELECT * FROM syn_cobro ORDER BY fecha_proceso, nro_tarjeta;



-- CASO 3: Optimizacion de sentencias SQL
-- Usuario: PRY2205_EFT_DES

-- CASO 3.1: Creacion de Vista
-- Ver toda la informacion del cliente en una sola consulta:
-- RUN, nombre, tipo, profesion, comuna, region, nivel de ingreso y una tarjeta.

SHOW USER;

CREATE OR REPLACE VIEW VW_INFO_CLIENTE_COMPLETA AS
SELECT ROW_NUMBER() OVER (ORDER BY c.numrun) AS nro,
       TO_CHAR(c.numrun, 'FM99G999G999', 'NLS_NUMERIC_CHARACTERS=''.,''')
         || '-' || c.dvrun AS run_cliente,
       INITCAP(c.pnombre || ' ' || c.appaterno) AS nombre_cliente,
       tc.nombre_tipo_cliente,
       pr.nombre_prof_ofic AS profesion,
       co.nombre_comuna,
       re.nombre_region,
       CASE
         WHEN c.cod_tipo_cliente BETWEEN 10 AND 20 THEN 'ALTO INGRESO'
         WHEN c.cod_tipo_cliente = 30               THEN 'MEDIO INGRESO'
         ELSE 'BAJO INGRESO'
       END AS segmento_ingreso,
       t.nro_tarjeta AS numero_tarjeta
FROM   syn_cliente c
       JOIN psyn_tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
       JOIN psyn_profesion pr    ON pr.cod_prof_ofic    = c.cod_prof_ofic
       JOIN psyn_comuna co       ON co.cod_region    = c.cod_region
                                AND co.cod_provincia = c.cod_provincia
                                AND co.cod_comuna    = c.cod_comuna
       JOIN psyn_region re       ON re.cod_region = co.cod_region
       -- Una sola tarjeta por cliente: la de menor número
       LEFT JOIN (SELECT numrun, MIN(nro_tarjeta) AS nro_tarjeta
                  FROM   syn_tarjeta
                  GROUP BY numrun) t ON t.numrun = c.numrun
ORDER BY nro;


-- PRY2205_EFT le da permiso a PRY2205_EFT_CON
GRANT SELECT ON VW_INFO_CLIENTE_COMPLETA TO PRY2205_EFT_CON;


-- Ahora entra Usuario PRY2205_EFT_CON y comprueba que ve la vista
-- USUARIO: PRY2205_EFT_CON

SHOW USER;
SELECT * FROM PRY2205_EFT.VW_INFO_CLIENTE_COMPLETA ORDER BY nro;

-- CASO 3.2: Creacion de Indices
-- Hacer mas rapida la consulta de la vista VW_INFO_CLIENTE_COMPLETA.
-- Se compara el plan de ejecucion antes y despues de crear el indice.
-- Usuario: PRY2205_EFT

SHOW USER;

-- Plan de ejecucion ANTES del indice
EXPLAIN PLAN FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);


-- Indice para encontrar rapido la tarjeta de cada cliente (numrun y nro_tarjeta)
CREATE INDEX idx_tarjeta_numrun
ON TARJETA_CLIENTE (numrun, nro_tarjeta);


-- Plan de ejecucion DESPUES del indice
EXPLAIN PLAN FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
