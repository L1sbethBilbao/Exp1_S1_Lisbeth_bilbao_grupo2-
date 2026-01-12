
--lisbeth bilbao
/* =======================================================================
   PRY2206 - EXP1 - SEMANA 1
   CASO 1: CLIENTE_TODOSUMA (Bloque PL/SQL anónimo simple)

   REQUISITOS CUMPLIDOS:
   - Bloque anónimo PL/SQL
   - Uso de VARIABLES BIND (RUN, tramos, pesos)
   - Cálculos en PL/SQL (NO en el SELECT)
   - Uso de IF / ELSIF
   - Uso de DBMS_OUTPUT
   - Año anterior dinámico (sin fechas fijas)
   - Inserta en CLIENTE_TODOSUMA con formato del ejemplo
   ======================================================================= */

-- Para ver mensajes DBMS_OUTPUT en SQL Developer:
SET SERVEROUTPUT ON

/* =========================
   1) VARIABLES BIND (PARAMÉTRICAS)
   ========================= */

-- RUN del cliente a procesar (ej: 21.242.003-4)
VAR b_run_cliente         VARCHAR2(15)

-- Límite superior tramo 1 (monto total año)
VAR b_tramo1_hasta        NUMBER
-- Límite superior tramo 2 (monto total año)
VAR b_tramo2_hasta        NUMBER

-- Pesos normales por cada $100.000
VAR b_peso_normal         NUMBER
-- Extra tramo 1 (independientes) por cada $100.000
VAR b_peso_extra_1        NUMBER
-- Extra tramo 2 (independientes) por cada $100.000
VAR b_peso_extra_2        NUMBER
-- Extra tramo 3 (independientes) por cada $100.000
VAR b_peso_extra_3        NUMBER

/* =========================
   2) VALORES DE PRUEBA (AJUSTABLES)
   =========================
   Tabla de tramos según instrucciones:
   - Menor a $1.000.000  => extra 100 por cada $100.000
   - $1.000.001 - $3.000.000  => extra 300 por cada $100.000
   - Más de $3.000.000  => extra 550 por cada $100.000
*/

-- Tramo 1 hasta 1.000.000
EXEC :b_tramo1_hasta := 1000000
-- Tramo 2 hasta 3.000.000 (corregido)
EXEC :b_tramo2_hasta := 3000000

-- Pesos normales por cada 100.000
EXEC :b_peso_normal  := 1200
-- Extra tramo 1 (independientes) por cada 100.000
EXEC :b_peso_extra_1 := 100
-- Extra tramo 2 (independientes) por cada 100.000
EXEC :b_peso_extra_2 := 300
-- Extra tramo 3 (independientes) por cada 100.000
EXEC :b_peso_extra_3 := 550

/* =========================
   3) EJECUTA 5 VECES (UNO POR CLIENTE)
   =========================
   se cambia el RUN y ejecuta el bloque.
   RUNs según tu imagen:
   1- KAREN SOFIA PRADENAS MANDIOLA        => 21.242.003-4
   2- SILVANA MARTINA VALENZUELA DUARTE    => 22.176.845-2
   3- DENISSE ALICIA DIAZ MIRANDA          => 18.858.542-6
   4- LUIS CLAUDIO LUNA JORQUERA           => 21.300.628-2
   5- AMANDA ROMINA LIZANA MARAMBIO        => 22.558.061-8
*/

-- EJEMPLO 1:
-- KAREN SOFIA PRADENAS MANDIOLA 
-- EXEC :b_run_cliente := '21.242.003-4';              
-- /

-- EJEMPLO 2:
-- SILVANA MARTINA VALENZUELA DUARTE
-- EXEC :b_run_cliente := '22.176.845-2';              
-- /

-- EJEMPLO 3:
-- DENISSE ALICIA DIAZ MIRANDA
-- EXEC :b_run_cliente := '18.858.542-6';
--/

-- EJEMPLO 4:
-- LUIS CLAUDIO LUNA JORQUERA
-- EXEC :b_run_cliente := '21.300.628-2';
--/

-- EJEMPLO 5:
-- AMANDA ROMINA LIZANA MARAMBIO
-- EXEC :b_run_cliente := '22.558.061-8';
-- /

/* =======================================================================
   4) BLOQUE PL/SQL ANÓNIMO
   ======================================================================= */
DECLARE
  v_nro_cliente         CLIENTE.NRO_CLIENTE%TYPE;      -- Guarda el número interno del cliente
  v_run_formateado      VARCHAR2(15);                  -- Guarda el RUN formateado con puntos y guion
  v_nombre_cliente      VARCHAR2(50);                  -- Guarda nombre completo (formato salida)
  v_tipo_cliente        VARCHAR2(30);                  -- Guarda tipo (Dependiente / Independiente / etc)
  v_monto_total_credito NUMBER(10);                    -- Suma de monto_solicitado del año anterior
  v_pesos_normales      NUMBER;                        -- Pesos normales calculados
  v_pesos_extras        NUMBER;                        -- Pesos extras calculados (solo independientes)
  v_pesos_total         NUMBER;                        -- Pesos totales (normales + extras)

  v_inicio_anio_ant     DATE;                          -- 01-01 del año anterior
  v_inicio_anio_act     DATE;                          -- 01-01 del año actual

  v_factor_100k         NUMBER;                        -- Cantidad de "bloques" de 100.000 (TRUNC)
BEGIN

  /* ---------- (A) CALCULAR RANGO DE FECHAS DINÁMICO: AÑO ANTERIOR ---------- */
  v_inicio_anio_act := TRUNC(SYSDATE, 'YYYY');         -- Primer día del año actual (00:00)
  v_inicio_anio_ant := TRUNC(ADD_MONTHS(SYSDATE, -12), 'YYYY'); -- Primer día del año anterior (resta 12 meses y trunca al año)

  DBMS_OUTPUT.PUT_LINE('================================================'); -- Línea separadora
  DBMS_OUTPUT.PUT_LINE('Procesando año anterior entre: '                    -- Mensaje informativo
                       || TO_CHAR(v_inicio_anio_ant,'DD-MM-YYYY')
                       || ' y ' || TO_CHAR(v_inicio_anio_act,'DD-MM-YYYY'));

  /* ---------- (B) OBTENER DATOS DEL CLIENTE SEGÚN RUN (BIND) ---------- */
  SELECT
    c.nro_cliente,                                      -- Número interno del cliente
    -- RUN con puntos y guion (ej: 21.242.003-4)
    TO_CHAR(c.numrun, 'FM999G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') || '-' || c.dvrun,
    -- Nombre completo en MAYÚSCULA, controlando nulos
    RTRIM(                                               -- Quita espacios al final
      UPPER(                                              -- Deja en mayúscula para parecerse al ejemplo
        c.pnombre || ' ' ||                               -- Primer nombre
        NVL(c.snombre,'') || ' ' ||                       -- Segundo nombre (puede ser NULL)
        c.appaterno || ' ' ||                             -- Apellido paterno
        NVL(c.apmaterno,'')                               -- Apellido materno (puede ser NULL)
      )
    ),
    tc.nombre_tipo_cliente                               -- Tipo de cliente (texto)
  INTO
    v_nro_cliente,                                       -- Variable destino nro cliente
    v_run_formateado,                                    -- Variable destino RUN
    v_nombre_cliente,                                    -- Variable destino nombre completo
    v_tipo_cliente                                       -- Variable destino tipo cliente
  FROM cliente c                                         -- Tabla cliente
  JOIN tipo_cliente tc                                   -- Tabla tipo_cliente
    ON tc.cod_tipo_cliente = c.cod_tipo_cliente          -- Relación por código de tipo
  WHERE (TO_CHAR(c.numrun, 'FM999G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') || '-' || c.dvrun)
        = :b_run_cliente;                                -- Filtro por RUN paramétrico (BIND)

  DBMS_OUTPUT.PUT_LINE('Cliente: ' || v_nombre_cliente); -- Muestra cliente encontrado
  DBMS_OUTPUT.PUT_LINE('RUN    : ' || v_run_formateado); -- Muestra RUN encontrado
  DBMS_OUTPUT.PUT_LINE('Tipo   : ' || v_tipo_cliente);   -- Muestra tipo cliente

  /* ---------- (C) SUMA MONTOS SOLICITADOS EN CRÉDITOS DEL AÑO ANTERIOR ---------- */
  SELECT NVL(SUM(cc.monto_solicitado), 0)               -- Suma montos solicitados (si no hay, 0)
  INTO v_monto_total_credito                             -- Variable destino suma total
  FROM credito_cliente cc                                -- Tabla créditos por cliente
  WHERE cc.nro_cliente = v_nro_cliente                   -- Créditos del cliente encontrado
    AND cc.fecha_otorga_cred >= v_inicio_anio_ant        -- Desde 01-01 año anterior
    AND cc.fecha_otorga_cred <  v_inicio_anio_act;       -- Hasta antes de 01-01 año actual

  DBMS_OUTPUT.PUT_LINE('Monto total créditos (año anterior): ' || v_monto_total_credito); -- Muestra suma

  IF v_monto_total_credito = 0 THEN                      -- Si no tiene créditos en el año anterior
    DBMS_OUTPUT.PUT_LINE('No existen créditos otorgados en el año anterior para este cliente.'); -- Aviso
    RETURN;                                              -- Termina el bloque (no inserta)
  END IF;

  /* ---------- (D) CALCULA PESOS NORMALES (EN PL/SQL) ---------- */
  v_factor_100k := TRUNC(v_monto_total_credito / 100000); -- Cantidad de bloques de 100.000 (entero)
  v_pesos_normales := v_factor_100k * :b_peso_normal;     -- Pesos normales = bloques * 1200 (param)

  /* ---------- (E) CALCULA PESOS EXTRAS SOLO PARA INDEPENDIENTES (EN PL/SQL) ---------- */
  v_pesos_extras := 0;                                    -- Por defecto, sin extras

  IF UPPER(v_tipo_cliente) = UPPER('Trabajadores independientes') THEN -- Solo aplica a independientes

    IF v_monto_total_credito <= :b_tramo1_hasta THEN      -- Tramo 1 (hasta límite 1)
      v_pesos_extras := v_factor_100k * :b_peso_extra_1;  -- Extra = bloques * extra1 (param)
    ELSIF v_monto_total_credito <= :b_tramo2_hasta THEN   -- Tramo 2 (hasta límite 2)
      v_pesos_extras := v_factor_100k * :b_peso_extra_2;  -- Extra = bloques * extra2 (param)
    ELSE                                                  -- Tramo 3 (sobre límite 2)
      v_pesos_extras := v_factor_100k * :b_peso_extra_3;  -- Extra = bloques * extra3 (param)
    END IF;

  END IF;

  /* ---------- (F) PESOS TOTALES ---------- */
  v_pesos_total := v_pesos_normales + v_pesos_extras;     -- Suma final

  DBMS_OUTPUT.PUT_LINE('Bloques 100k: ' || v_factor_100k); -- Muestra bloques
  DBMS_OUTPUT.PUT_LINE('Pesos normales: ' || v_pesos_normales); -- Muestra normales
  DBMS_OUTPUT.PUT_LINE('Pesos extras  : ' || v_pesos_extras);   -- Muestra extras
  DBMS_OUTPUT.PUT_LINE('Pesos TOTAL   : ' || v_pesos_total);    -- Muestra total

  /* ---------- (G) SI YA EXISTE, BORRAR PARA PODER RE-EJECUTAR ---------- */
  DELETE FROM cliente_todosuma                            -- Borra fila previa (si existe)
  WHERE nro_cliente = v_nro_cliente;                      -- Identifica por nro_cliente (PK)

  /* ---------- (H) INSERTAR RESULTADO EN CLIENTE_TODOSUMA ---------- */
  INSERT INTO cliente_todosuma
    (nro_cliente,                                         -- Columna PK
     run_cliente,                                         -- RUN formateado
     nombre_cliente,                                      -- Nombre completo
     tipo_cliente,                                        -- Tipo de cliente
     monto_solic_creditos,                                -- Monto total solicitado en créditos (año anterior)
     monto_pesos_todosuma)                                -- Pesos calculados
  VALUES
    (v_nro_cliente,                                       -- Valor nro_cliente
     v_run_formateado,                                    -- Valor run_cliente
     v_nombre_cliente,                                    -- Valor nombre_cliente
     v_tipo_cliente,                                      -- Valor tipo_cliente
     v_monto_total_credito,                               -- Valor monto_solic_creditos
     v_pesos_total);                                      -- Valor monto_pesos_todosuma

  COMMIT;                                                 -- Confirma cambios

  DBMS_OUTPUT.PUT_LINE('INSERT OK en CLIENTE_TODOSUMA para NRO_CLIENTE=' || v_nro_cliente); -- Confirmación
  DBMS_OUTPUT.PUT_LINE('================================================'); -- Línea separadora

EXCEPTION
  WHEN NO_DATA_FOUND THEN                                 -- Si el RUN no existe
    DBMS_OUTPUT.PUT_LINE('ERROR: No existe cliente con RUN ' || :b_run_cliente); -- Mensaje
  WHEN TOO_MANY_ROWS THEN                                 -- Si el RUN está duplicado (no debería)
    DBMS_OUTPUT.PUT_LINE('ERROR: RUN duplicado, revise datos para RUN ' || :b_run_cliente); -- Mensaje
  WHEN OTHERS THEN                                        -- Cualquier otro error
    DBMS_OUTPUT.PUT_LINE('ERROR GENERAL: ' || SQLERRM);   -- Imprime error Oracle
END;
/

¿
/* =======================================================================
   PRY2206 - EXP1 - SEMANA 1
   CASO 2: POSTERGACIÓN DE CUOTAS DE CRÉDITOS (Bloque PL/SQL con CASE y FOR LOOP)

   REQUISITOS CUMPLIDOS:
   - Bloque anónimo PL/SQL
   - Variables BIND (nro_cliente, nro_solic_credito, cantidad_cuotas)
   - Uso de CASE para determinar tasa de interés según tipo de crédito
   - Uso de FOR LOOP para generar nuevas cuotas
   - Uso de IF para verificar si cliente tiene más de un crédito año anterior
   - Modifica tabla CUOTA_CREDITO_CLIENTE
   - Cálculos en PL/SQL (NO en SELECT)
   ======================================================================= */

-- Activar salida de mensajes de depuración
SET SERVEROUTPUT ON;

/* =========================
   1) VARIABLES BIND (PARAMÉTRICAS)
   ========================= */

-- Número del cliente
VAR b_nro_cliente         NUMBER
-- Número de solicitud del crédito
VAR b_nro_solic_credito   NUMBER
-- Cantidad de cuotas a postergar
VAR b_cantidad_cuotas     NUMBER

/* =========================
   2) VALORES DE PRUEBA (EJECUTAR 3 VECES)
   =========================
   Casos de prueba según instrucciones:
   - SEBASTIAN PATRICIO QUINTANA BERRIOS, crédito 2001, 2 cuotas
   - KAREN SOFIA PRADENAS MANDIOLA, crédito 3004, 1 cuota
   - JULIAN PAUL ARRIAGADA LUJAN, crédito 2004, 1 cuota
   
   EJEMPLO 1:
   -- SEBASTIAN (ajustar según datos)
   EXEC :b_nro_cliente := 5;                               
   EXEC :b_nro_solic_credito := 2001;
   EXEC :b_cantidad_cuotas := 2;
   /
   
   EJEMPLO 2:
   -- KAREN (ajustar según datos)
   EXEC :b_nro_cliente := 67;                              
   EXEC :b_nro_solic_credito := 3004;
   EXEC :b_cantidad_cuotas := 1;
   /
   
   EJEMPLO 3:
   -- JULIAN PAUL ARRIAGADA LUJAN, crédito 2004, 1 cuota
   EXEC :b_nro_cliente := 13;
   EXEC :b_nro_solic_credito := 2004;
   EXEC :b_cantidad_cuotas := 1;
   /
*/
/* =======================================================================
   3) BLOQUE PL/SQL ANÓNIMO
   ======================================================================= */
DECLARE
  v_cod_credito           CREDITO.COD_CREDITO%TYPE;        -- Código del tipo de crédito
  v_nombre_credito        CREDITO.NOMBRE_CREDITO%TYPE;     -- Nombre del tipo de crédito
  v_ultima_cuota          NUMBER(2);                       -- Número de la última cuota del crédito
  v_fecha_venc_ultima     DATE;                            -- Fecha de vencimiento de la última cuota
  v_valor_ultima_cuota    NUMBER(10);                      -- Valor de la última cuota
  v_tasa_interes          NUMBER(4,2);                     -- Tasa de interés a aplicar (0, 0.5, 1, 2)
  v_nueva_cuota_num       NUMBER(2);                       -- Número de la nueva cuota a crear
  v_nueva_fecha_venc      DATE;                            -- Fecha de vencimiento de la nueva cuota
  v_nuevo_valor_cuota     NUMBER(10);                      -- Valor de la nueva cuota
  v_cant_creditos_anio    NUMBER;                          -- Cantidad de créditos del cliente el año anterior
  v_inicio_anio_ant       DATE;                            -- Inicio del año anterior
  v_inicio_anio_act       DATE;                            -- Inicio del año actual
  
BEGIN
  /* ---------- VALIDAR VARIABLES BIND ---------- */
  IF :b_nro_cliente IS NULL THEN
    RAISE_APPLICATION_ERROR(-20002, 'ERROR: Variable b_nro_cliente no está establecida. Ejecute: EXEC :b_nro_cliente := <valor>;');
  END IF;
  IF :b_nro_solic_credito IS NULL THEN
    RAISE_APPLICATION_ERROR(-20003, 'ERROR: Variable b_nro_solic_credito no está establecida. Ejecute: EXEC :b_nro_solic_credito := <valor>;');
  END IF;
  IF :b_cantidad_cuotas IS NULL OR :b_cantidad_cuotas <= 0 THEN
    RAISE_APPLICATION_ERROR(-20004, 'ERROR: Variable b_cantidad_cuotas no está establecida o es inválida. Ejecute: EXEC :b_cantidad_cuotas := <valor>;');
  END IF;
  
  /* ---------- (A) CALCULAR RANGO DE FECHAS: AÑO ANTERIOR ---------- */
  v_inicio_anio_act := TRUNC(SYSDATE, 'YYYY');             -- Primer día del año actual
  v_inicio_anio_ant := ADD_MONTHS(v_inicio_anio_act, -12); -- Primer día del año anterior (12 meses antes del inicio del año actual)
  
  DBMS_OUTPUT.PUT_LINE('================================================');
  DBMS_OUTPUT.PUT_LINE('CASO 2: POSTERGACIÓN DE CUOTAS DE CRÉDITOS');
  DBMS_OUTPUT.PUT_LINE('Cliente: ' || :b_nro_cliente);
  DBMS_OUTPUT.PUT_LINE('Crédito: ' || :b_nro_solic_credito);
  DBMS_OUTPUT.PUT_LINE('Cuotas a postergar: ' || :b_cantidad_cuotas);
  DBMS_OUTPUT.PUT_LINE('================================================');
  
  /* ---------- (B) OBTENER TIPO DE CRÉDITO ---------- */
  SELECT cc.cod_credito, c.nombre_credito                    -- Selecciona código y nombre del tipo de crédito
  INTO v_cod_credito, v_nombre_credito                       -- Asigna a variables PL/SQL
  FROM credito_cliente cc                                    -- Tabla créditos del cliente
  JOIN credito c ON c.cod_credito = cc.cod_credito          -- JOIN con tabla de tipos de crédito
  WHERE cc.nro_solic_credito = :b_nro_solic_credito         -- Filtro por número de solicitud (BIND)
    AND cc.nro_cliente = :b_nro_cliente;                     -- Filtro por número de cliente (BIND)
  
  DBMS_OUTPUT.PUT_LINE('Tipo de crédito: ' || v_nombre_credito);
  
  /* ---------- (C) OBTENER ÚLTIMA CUOTA DEL CRÉDITO ---------- */
  SELECT nro_cuota, fecha_venc_cuota, valor_cuota            -- Selecciona número, fecha y valor de la última cuota
  INTO v_ultima_cuota, v_fecha_venc_ultima, v_valor_ultima_cuota -- Asigna a variables PL/SQL
  FROM cuota_credito_cliente                                 -- Tabla de cuotas del crédito
  WHERE nro_solic_credito = :b_nro_solic_credito            -- Filtro por número de solicitud (BIND)
    AND nro_cuota = (SELECT MAX(nro_cuota)                   -- Subconsulta: obtiene el número máximo de cuota
                     FROM cuota_credito_cliente 
                     WHERE nro_solic_credito = :b_nro_solic_credito); -- Mismo filtro por número de solicitud
  
  DBMS_OUTPUT.PUT_LINE('Última cuota encontrada: ' || v_ultima_cuota);
  DBMS_OUTPUT.PUT_LINE('Fecha vencimiento última cuota: ' || TO_CHAR(v_fecha_venc_ultima, 'DD/MM/YYYY'));
  DBMS_OUTPUT.PUT_LINE('Valor última cuota: ' || v_valor_ultima_cuota);
  
  -- Validar que se encontró una cuota válida
  IF v_ultima_cuota IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'No se encontró ninguna cuota para el crédito ' || :b_nro_solic_credito);
  END IF;
  
  /* ---------- (D) CASE: DETERMINAR TASA DE INTERÉS SEGÚN TIPO DE CRÉDITO ---------- */
  v_tasa_interes := CASE UPPER(v_nombre_credito)
    WHEN 'CRÉDITO HIPOTECARIO' THEN 
      CASE :b_cantidad_cuotas
        WHEN 1 THEN 0      -- 1 cuota sin interés
        WHEN 2 THEN 0.5    -- 2 cuotas con 0.5%
        ELSE 0.5           -- Por defecto 0.5% si es más de 1 cuota
      END
    WHEN 'CRÉDITO DE CONSUMO' THEN 1.0    -- 1 cuota con 1%
    WHEN 'CRÉDITO AUTOMOTRIZ' THEN 2.0    -- 1 cuota con 2%
    ELSE 0                                -- Por defecto 0
  END;
  
  DBMS_OUTPUT.PUT_LINE('Tasa de interés aplicada: ' || v_tasa_interes || '%');
  
  /* ---------- (E) VERIFICAR SI CLIENTE TIENE MÁS DE UN CRÉDITO EL AÑO ANTERIOR ---------- */
  SELECT COUNT(*)                                             -- Cuenta total de créditos
  INTO v_cant_creditos_anio                                   -- Asigna a variable PL/SQL
  FROM credito_cliente                                        -- Tabla de créditos del cliente
  WHERE nro_cliente = :b_nro_cliente                         -- Filtro por número de cliente (BIND)
    AND fecha_otorga_cred >= v_inicio_anio_ant               -- Desde inicio del año anterior
    AND fecha_otorga_cred < v_inicio_anio_act;               -- Hasta antes del inicio del año actual
  
  DBMS_OUTPUT.PUT_LINE('Créditos del año anterior: ' || v_cant_creditos_anio);
  
  /* ---------- (F) SI TIENE MÁS DE UN CRÉDITO, MARCAR ÚLTIMA CUOTA COMO PAGADA ---------- */
  IF v_cant_creditos_anio > 1 THEN                           -- Si tiene más de un crédito el año anterior
    UPDATE cuota_credito_cliente                             -- Actualiza tabla de cuotas
    SET fecha_pago_cuota = fecha_venc_cuota,                 -- Fecha de pago = fecha de vencimiento
        monto_pagado = valor_cuota                           -- Monto pagado = valor de la cuota
    WHERE nro_solic_credito = :b_nro_solic_credito          -- Filtro por número de solicitud (BIND)
      AND nro_cuota = v_ultima_cuota;                        -- Filtro por número de última cuota
    
    DBMS_OUTPUT.PUT_LINE('Última cuota marcada como pagada (cliente con más de un crédito año anterior)');
  END IF;
  
  /* ---------- (G) FOR LOOP: GENERAR NUEVAS CUOTAS ---------- */
  DBMS_OUTPUT.PUT_LINE('Iniciando generación de ' || :b_cantidad_cuotas || ' cuota(s) nueva(s)...');
  FOR i IN 1..:b_cantidad_cuotas LOOP
    DBMS_OUTPUT.PUT_LINE('Iteración ' || i || ' de ' || :b_cantidad_cuotas);
    v_nueva_cuota_num := v_ultima_cuota + i;              -- Número correlativo desde última cuota
    v_nueva_fecha_venc := ADD_MONTHS(v_fecha_venc_ultima, i); -- Mes(es) siguiente(s)
    
    /* ---------- CALCULAR VALOR DE LA NUEVA CUOTA (EN PL/SQL) ---------- */
    IF v_tasa_interes = 0 THEN
      v_nuevo_valor_cuota := v_valor_ultima_cuota;        -- Sin interés
    ELSE
      v_nuevo_valor_cuota := ROUND(v_valor_ultima_cuota * (1 + v_tasa_interes / 100)); -- Con interés
    END IF;
    
    DBMS_OUTPUT.PUT_LINE('--- Generando cuota ' || v_nueva_cuota_num || ' ---');
    DBMS_OUTPUT.PUT_LINE('Valor base: ' || v_valor_ultima_cuota || ', Tasa: ' || v_tasa_interes || '%, Valor calculado: ' || v_nuevo_valor_cuota);
    
    /* ---------- INSERTAR NUEVA CUOTA ---------- */
    BEGIN
      INSERT INTO cuota_credito_cliente                       -- Inserta nueva cuota en la tabla
        (nro_solic_credito,                                    -- Número de solicitud del crédito
         nro_cuota,                                            -- Número de la nueva cuota (correlativo)
         fecha_venc_cuota,                                     -- Fecha de vencimiento de la nueva cuota
         valor_cuota,                                          -- Valor de la nueva cuota (con interés aplicado)
         fecha_pago_cuota,                                     -- Fecha de pago (NULL = no pagada)
         monto_pagado,                                         -- Monto pagado (NULL = no pagada)
         saldo_por_pagar,                                      -- Saldo por pagar (NULL = no pagada)
         cod_forma_pago)                                       -- Código de forma de pago (NULL = no pagada)
      VALUES
        (:b_nro_solic_credito,                                 -- Valor: número de solicitud (BIND)
         v_nueva_cuota_num,                                    -- Valor: número de nueva cuota
         v_nueva_fecha_venc,                                   -- Valor: fecha de vencimiento calculada
         v_nuevo_valor_cuota,                                  -- Valor: valor de cuota calculado
         NULL,                                                 -- Fecha pago NULL (cuota no pagada)
         NULL,                                                 -- Monto pagado NULL (cuota no pagada)
         NULL,                                                 -- Saldo por pagar NULL (cuota no pagada)
         NULL);                                                -- Forma de pago NULL (cuota no pagada)
      
      DBMS_OUTPUT.PUT_LINE('Cuota ' || v_nueva_cuota_num || ' creada exitosamente: ' || 
                          TO_CHAR(v_nueva_fecha_venc, 'DD/MM/YYYY') || 
                          ' - Valor: $' || TO_CHAR(v_nuevo_valor_cuota, 'FM999G999G999'));
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ADVERTENCIA: La cuota ' || v_nueva_cuota_num || ' ya existe. Se omite la creación.');
      WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR al crear cuota ' || v_nueva_cuota_num || ': ' || SQLERRM);
        RAISE;  -- Re-lanza la excepción para que sea capturada por el bloque principal
    END;
  END LOOP;
  
  COMMIT;                                                  -- Confirma cambios
  
  DBMS_OUTPUT.PUT_LINE('================================================');
  DBMS_OUTPUT.PUT_LINE('Proceso completado exitosamente');
  DBMS_OUTPUT.PUT_LINE('================================================');
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('ERROR: No se encontró el crédito ' || :b_nro_solic_credito || 
                        ' para el cliente ' || :b_nro_cliente);
    ROLLBACK;
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('ERROR GENERAL: ' || SQLERRM);
    ROLLBACK;
END;
/

/* =======================================================================
   4) CONSULTA PARA LISTAR LOS RESULTADOS ESPERADOS
   =======================================================================
   Después de ejecutar el bloque PL/SQL para los tres casos, 
   usa esta consulta para verificar los resultados esperados.
   ======================================================================= */



-- Consulta específica: Crédito 2004 (JULIAN - debe mostrar cuotas 17, 18, 19)
SELECT 
    nro_solic_credito,
    nro_cuota,
    TO_CHAR(fecha_venc_cuota, 'DD/MM/YYYY') AS fecha_venc_cuota,
    valor_cuota,
    TO_CHAR(fecha_pago_cuota, 'DD/MM/YYYY') AS fecha_pago_cuota,
    monto_pagado,
    saldo_por_pagar,
    cod_forma_pago
FROM cuota_credito_cliente
WHERE nro_solic_credito = 2004
  AND nro_cuota >= 18  -- Últimas cuotas del crédito
ORDER BY nro_cuota;

-- Consulta específica: Crédito 2004 (KAREN - debe mostrar cuotas 35,36,37)
SELECT 
    nro_solic_credito,
    nro_cuota,
    TO_CHAR(fecha_venc_cuota, 'DD/MM/YYYY') AS fecha_venc_cuota,
    valor_cuota,
    TO_CHAR(fecha_pago_cuota, 'DD/MM/YYYY') AS fecha_pago_cuota,
    monto_pagado,
    saldo_por_pagar,
    cod_forma_pago
FROM cuota_credito_cliente
WHERE nro_solic_credito = 3004
  AND nro_cuota >= 35  -- Últimas cuotas del crédito
ORDER BY nro_cuota;


-- Consulta específica: Crédito 2001 (SEBASTIAN - debe mostrar cuotas 48,49,50)
SELECT 
    nro_solic_credito,
    nro_cuota,
    TO_CHAR(fecha_venc_cuota, 'DD/MM/YYYY') AS fecha_venc_cuota,
    valor_cuota,
    TO_CHAR(fecha_pago_cuota, 'DD/MM/YYYY') AS fecha_pago_cuota,
    monto_pagado,
    saldo_por_pagar,
    cod_forma_pago
FROM cuota_credito_cliente
WHERE nro_solic_credito = 2001
  AND nro_cuota >= 48  -- Últimas cuotas del crédito
ORDER BY nro_cuota;
