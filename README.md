# Evaluación Final Transversal: Control de acceso y consultas en Oracle

![Oracle](https://img.shields.io/badge/Oracle-F80000?style=for-the-badge&logo=oracle&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-4479A1?style=for-the-badge&logo=postgresql&logoColor=white)
![VS Code](https://img.shields.io/badge/VS_Code-007ACC?style=for-the-badge&logo=visual-studio-code&logoColor=white)

Este proyecto corresponde a la **Evaluación Final Transversal** de la asignatura Consulta de Bases de Datos. Se trabaja en **Oracle XE** con **Oracle SQL Developer**, usando usuarios, roles, privilegios, sinónimos públicos y privados, vistas e índices, junto con joins, subconsultas, funciones de una fila y de grupo, y planes de ejecución.

## 📋 Descripción

Se trabaja sobre la base de datos de **PANGOPLIN**, una empresa de retail que entrega tarjetas PANGO-CARD a sus clientes para compras, avances en efectivo y súper avances. Con el crecimiento de la cartera de clientes se necesita un informe mensual de cobros y una estrategia de seguridad que limite lo que cada usuario puede hacer en la base de datos. A partir del modelo se resuelven tres casos:

- **Caso 1 – Estrategia de seguridad:** creación de 3 usuarios, 2 roles, privilegios y sinónimos, siguiendo el principio de menor privilegio.
  - **`PRY2205_EFT`:** dueño (owner) de las tablas del modelo. Construye la vista y los índices. Puede crear tablas, vistas, secuencias y sinónimos.
  - **`PRY2205_EFT_DES`:** usuario del desarrollador, para generar el informe de cobros. Recibe el rol `PRY2205_ROL_D` y accede solo a las tablas estrictamente necesarias.
  - **`PRY2205_EFT_CON`:** usuario de consulta, para ver los informes. Recibe el rol `PRY2205_ROL_C`.
  - **Sinónimos:** 5 públicos para las tablas que usan otros usuarios y 4 privados para las que solo usa el owner, de modo que nadie use los nombres reales de las tablas.
- **Caso 2 – Creación de informe:** carga de la tabla `COBRO_MENSUAL_TARJETA` con lo que debe pagar cada tarjeta en el mes de proceso. Muestra los datos del cliente, los cupos, la cuota del mes, el saldo del mes anterior y la fecha del último pago. El mes de proceso se obtiene con una subconsulta sobre los pagos, sin fechas fijas. Se ejecuta con `PRY2205_EFT_DES` y accede a las tablas solo mediante sinónimos públicos.
- **Caso 3 – Optimización de sentencias SQL:**
  - **Parte 1 (vista):** `VW_INFO_CLIENTE_COMPLETA`, con la información de cada cliente: RUN, nombre, tipo de cliente, profesión, comuna, región, nivel de ingreso y una de sus tarjetas. Lleva un correlativo con `ROW_NUMBER()`.
  - **Parte 2 (índices):** análisis del plan de ejecución de la vista antes y después de crear un índice.

## 🧩 Tablas del modelo

`CLIENTE`, `TARJETA_CLIENTE`, `TRANSACCION_TARJETA_CLIENTE`, `CUOTA_TRANSAC_TARJETA_CLIENTE`, `PAGO_MENSUAL_TARJETA_CLIENTE`, `COBRO_MENSUAL_TARJETA`, `TIPO_CLIENTE`, `TIPO_TRANSACCION_TARJETA`, `PRODUCTO`, `FORMA_PAGO`, `PROFESION_OFICIO`, `COMUNA`, `PROVINCIA`, `REGION` y `ERROR_COBRO_MENSUAL_TARJETA`.

## 🖼️ Modelo Relacional

<img width="1720" height="767" alt="imagen" src="https://github.com/user-attachments/assets/5b6d7f8e-e86c-4aee-a4df-6503a3ee2898" />


## 📂 Estructura del proyecto

```
Proyecto-educacional-CBD/
├── README.md
├── Documentos/
│   ├── Instrucciones_específicas_Evaluación_Final_Transversal.docx
│   └── Pauta_de_evaluación_sumativa.docx
├── Scripts-SQL/
│   ├── PRY2205_EFT_S9_CreaEsquemaPoblado.sql
│   └── PRY2205_EFT_S9_Resolucion_Casos.sql
└── Imagenes/
    └── PRY2205_EFT_S9_Modelo_Relacional.png
```

## ▶️ Cómo ejecutar

El script de resolución está organizado **por usuario**, y cada bloque indica con qué usuario se ejecuta. Se ejecuta en este orden:

1. Con `SYSTEM` (Oracle XE), ejecutar la limpieza y la creación de los usuarios `PRY2205_EFT`, `PRY2205_EFT_DES` y `PRY2205_EFT_CON`, de los roles `PRY2205_ROL_D` y `PRY2205_ROL_C`, y la asignación de privilegios y roles.
2. Crear una conexión en **Oracle SQL Developer** para cada usuario.
3. Con `PRY2205_EFT`, ejecutar `PRY2205_EFT_S9_CreaEsquemaPoblado.sql` para crear y poblar las tablas.
4. Con `SYSTEM`, ejecutar los sinónimos públicos y los permisos de objeto para los roles y para `PRY2205_EFT_DES`.
5. Con `PRY2205_EFT`, ejecutar los sinónimos privados.
6. Con `PRY2205_EFT_DES`, ejecutar el Caso 2: inserta el informe en `COBRO_MENSUAL_TARJETA` mediante el sinónimo público y da permiso a `PRY2205_EFT_CON`.
7. Con `PRY2205_EFT_CON`, consultar el informe.
8. Con `PRY2205_EFT`, ejecutar el Caso 3: crea la vista, da permiso a `PRY2205_EFT_CON`, muestra el plan de ejecución **antes** del índice, crea el índice y muestra el plan **después**.
9. Con `PRY2205_EFT_CON`, consultar la vista.
10. Las consultas son paramétricas: el mes de proceso sale de los datos con `MAX`, `TRUNC` y `ADD_MONTHS`, sin fechas fijas. Por eso los resultados pueden diferir de los ejemplos de las figuras del enunciado.
11. La tabla `COBRO_MENSUAL_TARJETA` tiene como clave primaria `(FECHA_PROCESO, NRO_TARJETA)`. Si se vuelve a ejecutar el informe, hay que limpiar antes la tabla para no duplicar datos.
12. Las contraseñas de los usuarios están definidas en el script.

## 🛠️ Scripts por caso

### Caso 1 — Estrategia de seguridad

Con `SYSTEM` se crean los usuarios con su tablespace y cuota, y los roles. Cada usuario recibe sus privilegios de sistema, y los roles se asignan a los usuarios de desarrollo y consulta.

```sql
-- SYSTEM: usuarios (tablespace USERS, cuota de 10 MB)
CREATE USER PRY2205_EFT IDENTIFIED BY "<contraseña>"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

CREATE USER PRY2205_EFT_DES IDENTIFIED BY "<contraseña>"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

CREATE USER PRY2205_EFT_CON IDENTIFIED BY "<contraseña>"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

-- SYSTEM: roles
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_C;

-- SYSTEM: privilegios de sistema de cada usuario
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE SYNONYM, CREATE PUBLIC SYNONYM TO PRY2205_EFT;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE,
      CREATE TRIGGER TO PRY2205_EFT_DES;
GRANT CREATE SESSION TO PRY2205_EFT_CON;

-- SYSTEM: asignación de roles
GRANT PRY2205_ROL_D TO PRY2205_EFT_DES;
GRANT PRY2205_ROL_C TO PRY2205_EFT_CON;
```

Luego se crean los sinónimos y se entregan los permisos de objeto. Los sinónimos **públicos** son para las tablas que usan otros usuarios, y los **privados** para las que solo usa el owner.

```sql
-- SYSTEM: sinónimos públicos
CREATE PUBLIC SYNONYM syn_cliente FOR PRY2205_EFT.CLIENTE;
CREATE PUBLIC SYNONYM syn_tarjeta FOR PRY2205_EFT.TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_cuota   FOR PRY2205_EFT.CUOTA_TRANSAC_TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_pago    FOR PRY2205_EFT.PAGO_MENSUAL_TARJETA_CLIENTE;
CREATE PUBLIC SYNONYM syn_cobro   FOR PRY2205_EFT.COBRO_MENSUAL_TARJETA;

-- SYSTEM: permisos de objeto (menor privilegio)
GRANT SELECT ON syn_cliente TO PRY2205_ROL_D;
GRANT SELECT ON syn_tarjeta TO PRY2205_ROL_D;
GRANT SELECT ON syn_cuota   TO PRY2205_ROL_D;
GRANT SELECT ON syn_pago    TO PRY2205_ROL_D;
GRANT SELECT ON syn_cobro   TO PRY2205_ROL_C;
GRANT INSERT ON syn_cobro   TO PRY2205_EFT_DES;
GRANT SELECT ON syn_cobro   TO PRY2205_EFT_DES WITH GRANT OPTION;

-- PRY2205_EFT: sinónimos privados
CREATE SYNONYM psyn_tipo_cliente FOR TIPO_CLIENTE;
CREATE SYNONYM psyn_profesion    FOR PROFESION_OFICIO;
CREATE SYNONYM psyn_comuna       FOR COMUNA;
CREATE SYNONYM psyn_region       FOR REGION;
```

### Caso 2 — Creación de informe

Con `PRY2205_EFT_DES` se inserta el informe. Las tablas se acceden solo por sinónimos públicos. El mes de proceso se obtiene con una subconsulta sobre los pagos. La cuota del mes es la suma de las cuotas que vencen en ese mes, y el saldo anterior se busca en el mes previo.

```sql
-- PRY2205_EFT_DES: informe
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
             -- Fecha del último pago realizado por la tarjeta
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

COMMIT;

-- PRY2205_EFT_DES: permiso para que el usuario de consulta vea el informe
GRANT SELECT ON syn_cobro TO PRY2205_EFT_CON;

-- PRY2205_EFT_CON: consulta del informe
SELECT * FROM syn_cobro ORDER BY fecha_proceso, nro_tarjeta;
```

### Caso 3.1 — Vista de información de clientes

Con `PRY2205_EFT` se crea la vista. Usa `JOIN` con los sinónimos, una subconsulta con función de grupo (`MIN`) para mostrar una sola tarjeta por cliente, un `CASE` para el nivel de ingreso y `ROW_NUMBER()` como correlativo.

```sql
-- PRY2205_EFT: vista con la información completa de cada cliente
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

-- PRY2205_EFT: permiso para que el usuario de consulta vea la vista
GRANT SELECT ON VW_INFO_CLIENTE_COMPLETA TO PRY2205_EFT_CON;

-- PRY2205_EFT_CON: consulta de la vista
SELECT * FROM PRY2205_EFT.VW_INFO_CLIENTE_COMPLETA ORDER BY nro;
```

### Caso 3.2 — Índice y planes de ejecución

Primero se genera el plan de ejecución de la vista **antes** de crear el índice. Después se crea el índice y se vuelve a generar el plan **después**, para comparar los accesos (`FULL SCAN`, `INDEX FAST FULL SCAN`, etc.).

```sql
-- PRY2205_EFT: plan de ejecución ANTES del índice
EXPLAIN PLAN FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- PRY2205_EFT: índice por cliente y número de tarjeta (subconsulta de la vista)
CREATE INDEX idx_tarjeta_numrun
ON TARJETA_CLIENTE (numrun, nro_tarjeta);

-- PRY2205_EFT: plan de ejecución DESPUÉS del índice
EXPLAIN PLAN FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
```

## 🧰 Herramientas utilizadas

- **Oracle SQL Developer**: escritura y ejecución de los scripts.
- **Oracle XE**: motor de base de datos.
- **GitHub**: repositorio de entrega.
