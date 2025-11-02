USE autofactory;

/*-------------------------------------------------------------------------------------------------------------------------------------------------------*/
/*---------------------------------------------VISTAS------------------------------------------------------------------------------------------------------*/

/* 1) V_EstadoLineasProduccion: Muestra el estado actual de las líneas de producción.*/
CREATE VIEW v_EstadoLineasProduccion AS
SELECT Estado_Operativo
FROM `LINEA_PRODUCCION`;

SELECT * FROM `v_EstadoLineasProduccion`;

/*2) V_InventarioComponentes: Detalla el inventario de componentes con stock y proveedores.*/
CREATE VIEW V_InventarioComponentes AS
SELECT `INVENTARIO`.COD_Componente, `COMPONENTES`.Descripcion, `INVENTARIO`.Cantidad_Disponible, `PROVEEDOR`.COD_Proveedor, `PROVEEDOR`.Razon_Social
FROM
    `INVENTARIO`,
    `COMPONENTES`,
    `PROVEEDOR`
WHERE
    `INVENTARIO`.COD_Componente = `COMPONENTES`.COD_Componentes
    AND `COMPONENTES`.`COD_Proveedor` = `PROVEEDOR`.`COD_Proveedor`;

SELECT * FROM `V_InventarioComponentes`;

/*3) V_OrdenesProduccionActivas: Lista de órdenes de producción en proceso.*/

CREATE VIEW V_OrdenesProduccionActivas AS
SELECT `ORDEN_PRODUCCION`.`COD_Orden_Produccion`, `ORDEN_PRODUCCION`.`Cantidad_A_Producir`, `ORDEN_PRODUCCION`.Estado_Actual
FROM `ORDEN_PRODUCCION`
WHERE
    `ORDEN_PRODUCCION`.`Estado_Actual` = 'En_Proceso';

SELECT * FROM `V_OrdenesProduccionActivas`;

/*4) V_EstadisticasCalidad: Estadísticas de defectos por modelo, estación y tipo.*/
/* REVISAR PQ TODOS LOS PORMEDIOS DAN IGUAL */
CREATE VIEW V_EstadisticasCalidad AS
SELECT
    `MODELO`.Nombre AS Nombre_Modelo,
    `ESTACIONES_TRABAJO`.Nombre AS Estacion_Trabajo,
    `CONTROL_CALIDAD`.Defecto_Encontrado,
    COUNT(*) AS Total_Inspeccion,
    SUM(
        CASE
            WHEN CONTROL_CALIDAD.Decision_Final = 'Rechazado' THEN 1
            ELSE 0
        END
    ) AS Total_Rechazado,
    SUM(
        CASE
            WHEN CONTROL_CALIDAD.Decision_Final = 'Aprobado' THEN 1
            ELSE 0
        END
    ) AS Total_Aprobado,
    ROUND(
        (
            SUM(
                CASE
                    WHEN CONTROL_CALIDAD.Decision_Final = 'Rechazado' THEN 1
                    ELSE 0
                END
            ) / COUNT(*)
        ) * 100
    ) AS Porcentaje_Defectos
FROM
    `ESTACIONES_TRABAJO`,
    `MODELO`,
    `ENSAMBLAJE_FINAL`,
    `CONTROL_CALIDAD`
WHERE
    `ENSAMBLAJE_FINAL`.COD_Modelo = `MODELO`.`COD_Modelo`
    AND `CONTROL_CALIDAD`.COD_Estacion_Trabajo = `ESTACIONES_TRABAJO`.`COD_Estacion`
GROUP BY
    `MODELO`.Nombre,
    `ESTACIONES_TRABAJO`.Nombre,
    `CONTROL_CALIDAD`.Defecto_Encontrado
ORDER BY Porcentaje_Defectos DESC;

SELECT * FROM `V_EstadisticasCalidad`;

/*5) V_RendimientoProveedores: Análisis de rendimiento de proveedores por tiempo, calidad y precio.*/
/* REVISAR PQ TODOS LOS PORMEDIOS DAN IGUAL */
CREATE VIEW V_RendimientoProveedores AS
SELECT `PROVEEDOR`.Razon_Social, `PROVEEDOR`.Tiempo_Promedio_Entrega, `COMPONENTES`.Descripcion, `COMPONENTES`.Costo_Unitario, ROUND(
        (
            SUM(
                CASE
                    WHEN `CONTROL_CALIDAD_COMPONENTES`.Evaluacion = 'Aprobado' THEN 1
                    ELSE 0
                END
            ) / COUNT(*)
        ) * 100
    ) as Promedio_Aprobado
FROM
    `PROVEEDOR`,
    `CONTROL_CALIDAD_COMPONENTES`,
    `COMPONENTES`
WHERE
    `COMPONENTES`.`COD_Proveedor` = `PROVEEDOR`.`COD_Proveedor`
    AND `CONTROL_CALIDAD_COMPONENTES`.COD_Componente = `COMPONENTES`.COD_Componentes
GROUP BY
    `PROVEEDOR`.`Razon_Social`,
    `PROVEEDOR`.`Tiempo_Promedio_Entrega`,
    `COMPONENTES`.`Descripcion`,
    `COMPONENTES`.`Costo_Unitario`
ORDER BY `PROVEEDOR`.`Tiempo_Promedio_Entrega` DESC, Promedio_Aprobado ASC, `COMPONENTES`.`Costo_Unitario` DESC;

SELECT * FROM `V_RendimientoProveedores`;
/*---------------------------------------------------------------------------------------------------------------------------------------------------*/
/*-------------------------------------------------------------FUNCIONES-------------------------------------------------------------------------------*/

/*1) FN_CalcularEficienciaLinea: Calcula la eficiencia de una línea de producción.*/

CREATE FUNCTION FN_CalcularEficienciaLinea(Numero_Linea INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE Total INT;
    DECLARE Aprobado INT;

    SELECT COUNT(*) INTO Total
    FROM `ENSAMBLAJE_FINAL`
    WHERE COD_Linea_Produccion = Numero_Linea ;

    SELECT COUNT(*) INTO Aprobado
    FROM `ENSAMBLAJE_FINAL`
    WHERE COD_Linea_Produccion = Numero_Linea AND 
        Resultado_Final = 'Aprobado';
    
    RETURN (Aprobado/Total)*100;
END;

SELECT
    `LINEA_PRODUCCION`.`Numero_Linea`,
    `FN_CalcularEficienciaLinea` (Numero_Linea)
FROM `LINEA_PRODUCCION`;

/*2) FN_EstimarTiempoProduccion: Estima el tiempo total para completar una orden de producción.*/
DELIMITER //
CREATE FUNCTION FN_EstimarTiempoProduccion(COD_Orden_Produccion INT)
RETURNS DECIMAL
READS SQL DATA
BEGIN
    DECLARE Tiempo_Estimado DECIMAL(5,2);

    SELECT AVG(TIMESTAMPDIFF(DAY,op.Fecha_Emision,ef.Tiempo_Fin)) INTO Tiempo_Estimado
    FROM `ENSAMBLAJE_FINAL` ef
    INNER JOIN `CONTROL_CALIDAD` cc ON  cc.COD_Vehiculo_Inspeccion = ef.`COD_Identificacion_Vehicular`
    INNER JOIN `ORDEN_PRODUCCION` op ON cc.`COD_Vehiculo_Inspeccion` = ef.`COD_Identificacion_Vehicular`
    WHERE op.COD_Orden_Produccion = COD_Orden_Produccion;

    RETURN Tiempo_Estimado;
END //
DELIMITER ;

SELECT
    op.COD_Orden_Produccion,
    `FN_EstimarTiempoProduccion` (COD_Orden_Produccion)
FROM `ORDEN_PRODUCCION` op;

/*3) FN_ObtenerDisponibilidadComponentes: Verifica la disponibilidad de componentes para un modelo*/
DELIMITER //

CREATE FUNCTION FN_ObtenerDisponibilidadComponentes(COD_Modelo INT)
RETURNS VARCHAR(20)
READS SQL DATA
BEGIN
    DECLARE Estado_Final VARCHAR(20);

    SELECT 
    CASE WHEN COUNT(*)= SUM(CASE WHEN mp.Cantidad_Requerida <= iv.Cantidad_Disponible  THEN 1 ELSE 0 END)THEN 'Disponible' ELSE 'Agotado' END AS Estado
     INTO Estado_Final
     FROM `MODELO_COMPONENTES` mp
     INNER JOIN `INVENTARIO` iv ON  iv.`COD_Componente` = mp.`COD_Componente`
     WHERE mp.`COD_Modelo`=COD_Modelo;

    RETURN Estado_Final;
END
//
DELIMITER;

SELECT
    c.Descripcion,
    FN_ObtenerDisponibilidadComponentes (mp.COD_Modelo) AS Estado
FROM
    `MODELO_COMPONENTES` mp
    INNER JOIN `COMPONENTES` c ON c.COD_Componentes = mp.COD_Componente;

/* 4) FN_CalcularCostoProduccionVehiculo: Calcula el costo total de producción de un vehículo.*/
DELIMITER //

CREATE FUNCTION FN_CalcularCostoProduccionVehiculo(COD_Modelo INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE Costo DECIMAL(10,2);
    SELECT SUM(c.Costo_Unitario * mc.Cantidad_Requerida) AS Costo_Total
    INTO Costo
    FROM `COMPONENTES` c
    INNER JOIN `MODELO_COMPONENTES` mc ON mc.COD_Componente = c.COD_Componentes
    WHERE mc.COD_Modelo = COD_Modelo;
    RETURN Costo;
END //
DELIMITER;

SELECT
    m.Nombre,
    FN_CalcularCostoProduccionVehiculo (mc.COD_Modelo) AS Costo_Produccion
FROM
    `MODELO_COMPONENTES` mc
    INNER JOIN MODELO m ON m.COD_Modelo = mc.COD_Modelo;

/*5) FN_ObtenerIndicadoresCalidad: Genera indicadores de calidad por modelo y periodo.*/
DELIMITER //

CREATE FUNCTION FN_ObtenerIndicadoresCalidad(v_Fecha DATE)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE Porcentaje DECIMAL(5,2);

    SELECT 
        (SUM(CASE WHEN cc.Decision_Final = 'Aprobado' THEN 1 ELSE 0 END) / COUNT(*)) * 100
    INTO Porcentaje
    FROM CONTROL_CALIDAD cc
    INNER JOIN ENSAMBLAJE_FINAL ef ON cc.COD_Vehiculo_Inspeccion = ef.COD_Identificacion_Vehicular
    WHERE DATE(cc.Fecha_Hora) = v_Fecha;

    RETURN Porcentaje;
END //

DELIMITER;

SELECT
    m.Nombre,
    cc.Fecha_Hora,
    `FN_ObtenerIndicadoresCalidad` (cc.Fecha_Hora)
FROM
    `CONTROL_CALIDAD` cc
    INNER JOIN `ENSAMBLAJE_FINAL` fn ON fn.`COD_Identificacion_Vehicular` = cc.`COD_Vehiculo_Inspeccion`
    INNER JOIN `MODELO` m ON m.`COD_Modelo` = fn.`COD_Modelo`;
/*----------------------------------------------------------------------------------------------------------------------------------------------------------*/
-------------------------------------------------------------------Procedimientos Almacenados----------------------------------------------------------------------

/* 1)CrearOrdenProduccion: Crea una orden de producción para un modelo específico.*/
DELIMITER //
CREATE PROCEDURE SP_CrearOrdenProduccion(IN P_COD_Modelo INT,IN P_Cantidad_A_Producir INT,
 IN P_Fecha_Inicio DATE, IN P_Fecha_Finalizada DATE,
 IN P_Estado_Actual enum('Cancelada','Finalizada','En_Proceso','Pendiente')
,P_Prioridad enum('Alta','Media','Baja'))
BEGIN
    INSERT INTO `ORDEN_PRODUCCION`(COD_Modelo,Cantidad_A_Producir,Fecha_Inicio,Fecha_Finalizada,Estado_Actual,Prioridad)
    VALUES(P_COD_Modelo, P_Cantidad_A_Producir, P_Fecha_Inicio, P_Fecha_Finalizada, P_Estado_Actual, P_Prioridad);
END //

DELIMITER;

CALL `SP_CrearOrdenProduccion` (
    2,
    10,
    '2025-11-10 ',
    '2026-01-10',
    'Pendiente',
    'Media'
)

/*2)AsignarComponentesProduccion: Asigna componentes del inventario a una orden de producción.*/

DELIMITER //

CREATE PROCEDURE SP_AsignarComponentesProduccion(IN P_COD_Orden_Produccion INT)
BEGIN
     DECLARE V_COD_Modelo INT;

     SELECT COD_Modelo INTO V_COD_Modelo
     FROM `ORDEN_PRODUCCION`     
     WHERE COD_Orden_Produccion = P_COD_Orden_Produccion;

     INSERT INTO `ORDEN_PRODUCCION_COMPONENTES`(COD_Orden_Produccion , COD_Componente , Cantidad_Asignada )
     SELECT P_COD_Orden_Produccion, COD_Componente, Cantidad_Requerida
     FROM `MODELO_COMPONENTES`
     WHERE COD_Modelo = V_COD_Modelo;
END //
DELIMITER;
CALL SP_AsignarComponentesProduccion (2);

/*3) RegistrarControlCalidad: Registra una inspección de calidad para un vehículo.*/
DELIMITER //

CREATE PROCEDURE SP_RegistrarControlCalidad(IN P_COD_Identificacion_Vehicular INT,IN P_Parametros_Evaluados VARCHAR(100),IN P_Resultados varchar(100),
                                            IN P_Defecto_Encontrado varchar(100),IN P_Decision_Final enum('Aprobado','Rechazado','Requiere_Revision'))
BEGIN 
    DECLARE V_COD_Orden_Produccion INT;
    DECLARE V_COD_Estacion_Trabajo INT;
    DECLARE V_COD_Inspector_Responsable INT;
                                
    SELECT COD_Orden_Produccion INTO V_COD_Orden_Produccion
    FROM `ORDEN_PRODUCCION`
    WHERE `COD_Modelo`=( SELECT COD_Modelo
                            FROM `ENSAMBLAJE_FINAL` 
                            WHERE COD_Identificacion_Vehicular = P_COD_Identificacion_Vehicular LIMIT 1)
                            AND Estado_Actual = 'En_Proceso' LIMIT 1;
    IF V_COD_Orden_Produccion IS NULL THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'No se encontró una orden de producción en proceso para este vehículo.'; 
END IF;

    SELECT et.COD_Estacion INTO V_COD_Estacion_Trabajo
    FROM ESTACIONES_TRABAJO et
    JOIN LINEA_PRODUCCION lp ON lp.Numero_Linea = et.COD_Linea_Perteneciente
    JOIN ENSAMBLAJE_FINAL ef ON ef.COD_Linea_Produccion = lp.Numero_Linea
    WHERE ef.COD_Identificacion_Vehicular = P_COD_Identificacion_Vehicular
    LIMIT 1;

    SELECT e.COD_Empleado INTO V_COD_Inspector_Responsable
    FROM EMPLEADO e 
    JOIN ESTACION_OPERARIO eo ON eo.COD_Empleado = e.COD_Empleado
    JOIN ESTACIONES_TRABAJO et ON et.COD_Estacion = eo.COD_Estacion_Trabajo
    JOIN ENSAMBLAJE_FINAL ef ON ef.COD_Linea_Produccion = et.COD_Linea_Perteneciente
    WHERE ef.COD_Identificacion_Vehicular = P_COD_Identificacion_Vehicular
    LIMIT 1;
    
    INSERT INTO `CONTROL_CALIDAD`(COD_Orden_Produccion,COD_Estacion_Trabajo,COD_Vehiculo_Inspeccion,COD_Inspector_Responsable,
                                    Parametros_Evaluados,Resultados,Defecto_Encontrado,Decision_Final)
                                    VALUES(V_COD_Orden_Produccion,
                                    V_COD_Estacion_Trabajo,
                                    P_COD_Identificacion_Vehicular,
                                    V_COD_Inspector_Responsable,
                                    P_Parametros_Evaluados, P_Resultados,
                                    P_Defecto_Encontrado,P_Decision_Final);
END //

DELIMITER;

CALL `SP_RegistrarControlCalidad` (
    4,
    'Motor',
    'Normal',
    'Es Chino',
    'Aprobado'
);

/*4) GestionarCompraComponentes: Genera órdenes de compra para componentes con bajo stock.*/
DELIMITER //

CREATE PROCEDURE SP_GestionarCompraComponentes()
BEGIN
    DECLARE V_COD_Proveedor INT;
    DECLARE V_Condiciones_Pago varchar(50);
    DECLARE V_Termino_Envio varchar(50);
    DECLARE V_Estado enum('Pendiente','En_Proceso','Entregado','Cancelado');

    SELECT DISTINCT c.COD_Proveedor
    INTO V_COD_Proveedor
    FROM `COMPONENTES` c
    INNER JOIN `INVENTARIO` iv  ON  c.`COD_Componentes` = iv.COD_Componente
    WHERE iv.Cantidad_Disponible <= c.Stock_Minimo_Necesario
    LIMIT 1;

    SELECT ocp.Condiciones_Pago, ocp.Termino_Envio, ocp.Estado
    INTO V_Condiciones_Pago, V_Termino_Envio, V_Estado
    FROM `ORDEN_COMPRA_COMPONENTES` ocp  
    WHERE ocp.COD_Proveedor = V_COD_Proveedor
    LIMIT 1;

    INSERT INTO `ORDEN_COMPRA_COMPONENTES`(COD_Proveedor,Condiciones_Pago,Termino_Envio,Estado,Fecha_Entrega_Requerido)
    VALUES
    (V_COD_Proveedor, 'Mañana', 'caminando', 'Pendiente', DATE_ADD(CURDATE(), INTERVAL 7 DAY));
END //

DELIMITER;
CALL `SP_GestionarCompraComponentes` ();

/*5) AsignarPersonalLinea: Asigna operarios a estaciones de trabajo verificando habilidades.*/

DELIMITER //

CREATE PROCEDURE SP_AsignarPersonalLinea(IN P_COD_EstacionTrabajo INT)
BEGIN
    DECLARE V_CantidadOperativa INT;
    DECLARE V_CantidadRequerida INT;
    DECLARE V_Habilidad VARCHAR(20);
    DECLARE V_COD_Empleado INT;
    DECLARE V_Turno Varchar(20);

    SELECT COUNT(*) INTO V_CantidadOperativa
    FROM `ESTACION_OPERARIO`
    WHERE COD_Estacion_Trabajo = P_COD_EstacionTrabajo;

    SELECT Cantidad_Empleados INTO V_CantidadRequerida
    from `ESTACIONES_TRABAJO`
    WHERE COD_Estacion = P_COD_EstacionTrabajo;

    SELECT e.Habilidades_Certificadas, e.`Turno`
    INTO V_Habilidad , V_Turno
    FROM `EMPLEADO` e 
    INNER JOIN `ESTACION_OPERARIO` eo ON eo.COD_Empleado = e.`COD_Empleado`
    WHERE eo.COD_Estacion_Trabajo =  P_COD_EstacionTrabajo
    LIMIT 1;
    
    SELECT e.COD_Empleado iNTO V_COD_Empleado
    FROM EMPLEADO e
    WHERE e.Habilidades_Certificadas LIKE CONCAT('%', V_Habilidad, '%')
    AND e.COD_Empleado NOT IN (SELECT COD_Empleado FROM ESTACION_OPERARIO)
    LIMIT 1;

    IF V_CantidadOperativa < V_CantidadRequerida THEN
        IF V_COD_Empleado IS NOT NULL THEN
            INSERT INTO `ESTACION_OPERARIO`(COD_Empleado,COD_Estacion_Trabajo,Turno_Asignado)
            VALUES(V_COD_Empleado, P_COD_EstacionTrabajo,V_Turno);
        ELSE
            SELECT 'No hay empleados disponibles para asignar.' AS Mensaje;
        END IF;
    ELSE
        CALL `SP_AsignarPersonalLinea` (7);
        SELECT 'La estación ya tiene el personal completo.' AS Mensaje;
    END IF;
END
//
DELIMITER ;

SELECT eo.COD_Empleado, e.Nombre, e.Apellido, eo.Turno_Asignado
FROM
    ESTACION_OPERARIO eo
    JOIN EMPLEADO e ON eo.COD_Empleado = e.COD_Empleado
WHERE
    eo.COD_Estacion_Trabajo = 6;
/*--------------------------------------------------------------------------------------------------------------------------------------------------------*/
/*----------------------------------------------------------------------Triggers------------------------------------------------------------------------------------------*/
/*1) TR_ActualizarInventarioComponentes: Actualiza el inventario tras asignar componentes a producción.*/

DELIMITER $$
CREATE TRIGGER TR_ActualizarInventarioComponentes
BEFORE INSERT ON `ORDEN_PRODUCCION_COMPONENTES`
FOR EACH ROW
BEGIN
    DECLARE V_CANTIDAD_DISPONEBLE INT;

    SELECT Cantidad_Disponible INTO V_CANTIDAD_DISPONEBLE
    FROM INVENTARIO
    WHERE COD_Componente = NEW.COD_Componente;
    

    IF V_CANTIDAD_DISPONEBLE > NEW.Cantidad_Asignada THEN
        UPDATE `INVENTARIO`
        SET Cantidad_Disponible = Cantidad_Disponible - NEW.Cantidad_Asignada 
        WHERE COD_Componente = NEW.COD_Componente;
    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No hay suficiente stock para asignar este componente';
    END IF;
END $$

END;

INSERT INTO
    ORDEN_PRODUCCION_COMPONENTES (
        COD_Orden_Produccion,
        COD_Componente,
        Cantidad_Asignada
    )
VALUES (1, 23, 5);

SELECT * FROM `INVENTARIO`;

/*2) TR_VerificarCalidadProveedores: Actualiza la evaluación de proveedores según calidad de componentes.*/
DELIMITER $$
CREATE TRIGGER  TR_VerificarCalidadProveedores
AFTER UPDATE ON CONTROL_CALIDAD_COMPONENTES
FOR EACH ROW
BEGIN
    DECLARE V_Aprobado INT;
    DECLARE V_Revision INT;
    DECLARE V_Rechazado INT;
    DECLARE V_CalificacionProveedor VARCHAR(20);

    SELECT 
        SUM(CASE WHEN Evaluacion = 'Aprobado' THEN 1 ELSE 0 END ),
        SUM(CASE WHEN Evaluacion = 'Revision' THEN 1 ELSE 0 END ),
        SUM(CASE WHEN Evaluacion = 'Rechazado' THEN 1 ELSE 0 END )
    INTO V_Aprobado,V_Revision , V_Rechazado
    FROM CONTROL_CALIDAD_COMPONENTES
    WHERE COD_Proveedor = NEW.COD_Proveedor;

    IF V_Aprobado >= 10 THEN
            SET V_CalificacionProveedor = 'Excelente';
        ELSEIF V_Rechazado = 0 AND V_Revision = 0 THEN
            SET V_CalificacionProveedor = 'Muy_Bueno';
        ELSEIF V_Revision < 3 AND V_Rechazado <= 2 THEN
            SET V_CalificacionProveedor = 'Bueno';
        ELSEIF V_Revision < 6 AND V_Rechazado <= 3 THEN
            SET V_CalificacionProveedor = 'Regular';
        ELSE   
            SET V_CalificacionProveedor = 'Deficiente';
    END IF;
    UPDATE PROVEEDOR
    SET Evaluacion_Calidad = V_CalificacionProveedor
    WHERE COD_Proveedor = NEW.COD_Proveedor;
END $$

DELIMITER;
UPDATE CONTROL_CALIDAD_COMPONENTES
SET Evaluacion = 'Aprobado'
WHERE COD_Calidad_Componentes = 65;
-- Cambia al ID que quieras actualizar

SELECT
    COD_Proveedor,
    Evaluacion_Calidad
FROM PROVEEDOR
WHERE
    COD_Proveedor = 12;
----Utilice el COD_Proveedor relacionado con el ID de arriba .

/*3)TR_ActualizarEstadisticasProduccion: Actualiza estadísticas de producción tras completar una orden.*/
DELIMITER $$

CREATE TRIGGER TR_ActualizarEstadisticasProduccion
AFTER UPDATE ON ORDEN_PRODUCCION
FOR EACH ROW
BEGIN
    DECLARE V_Total_Producido DECIMAL(10,2);
    DECLARE V_Total_Aprobado DECIMAL(10,2);
    DECLARE V_Total_Rechasado DECIMAL(10,2);
    DECLARE V_Porcentaje_Aprobado DECIMAL(10,2);
    DECLARE V_Duracion_Produccion DECIMAL(10,2);
    
    IF NEW.Estado_Actual = 'Finalizada' THEN
    SELECT COUNT(*) COD_Modelo INTO V_Total_Producido
    FROM `ENSAMBLAJE_FINAL`
    WHERE `COD_Modelo` = NEW.`COD_Modelo`;

    SELECT COUNT(*)
    INTO V_Total_Aprobado
    FROM ENSAMBLAJE_FINAL 
    WHERE `COD_Modelo`= NEW.`COD_Modelo`
    AND Resultado_Final = 'Aprobado'; 

       SELECT COUNT(*)
    INTO V_Total_Aprobado
    FROM ENSAMBLAJE_FINAL 
    WHERE `COD_Modelo`= NEW.`COD_Modelo`
    AND Resultado_Final = 'Rechazado';

    SET V_Porcentaje_Aprobado = ( V_Total_Aprobado / V_Total_Producido ) * 100;

    SET V_Duracion_Produccion = DATEDIFF(NEW.Fecha_Finalizada,NEW.Fecha_Inicio);

    INSERT INTO ESTADISTICAS_PRODUCCION (COD_Orden_Produccion,
    Total_Producido, Total_Aprobado, Total_Rechazado, Porcentaje_Aprobacion, Duracion_Produccion)
    VALUES(NEW.`COD_Orden_Produccion`,
    V_Total_Producido, V_Total_Aprobado, V_Total_Rechasado, V_Porcentaje_Aprobado, V_Duracion_Produccion);
    END IF;
    END;

DELIMITER;

UPDATE ORDEN_PRODUCCION
SET
    Estado_Actual = 'Finalizada'
WHERE
    COD_Orden_Produccion = 1;

/*4) TR_ControlarTiemposEstaciones: Registra desviaciones en tiempos de operación por estación.*/

DELIMITER //
CREATE TRIGGER TR_ControlarTiemposEstaciones
BEFORE UPDATE ON OPERACION_ESTACION
FOR EACH ROW
BEGIN
    DECLARE V_TimpoReal float ;
    DECLARE V_Desviacion_Horas float ;

    IF NEW.Estado = 'Fin' AND OLD.Estado <> 'Fin' THEN
    SET V_TimpoReal = TIMESTAMPDIFF(MINUTE, NEW.Hora_Inicio, NOW())/60.0;
    SET V_Desviacion_Horas = V_TimpoReal - NEW.Tiempo_Estandar;
    SET NEW.Hora_Fin=NOW();
    SET NEW.Desviacion=V_Desviacion_Horas;
    SET NEW.Tiempo_Real=V_TimpoReal;
END IF;
END //
DELIMITER;

UPDATE OPERACION_ESTACION
SET Estado = 'Fin'
WHERE ID = 1;

/*5) TR_AsignarVIN: Asigna automáticamente un VIN a cada vehículo al iniciar ensamblaje.*/
DELIMITER //
CREATE TRIGGER TR_AsignarVIN
BEFORE INSERT ON ENSAMBLAJE_FINAL
FOR  EACH ROW
BEGIN
    DECLARE V_Prefijo VARCHAR(5);
    DECLARE V_Fecha VARCHAR(6);
    DECLARE V_consecutivo INT;

    SET V_Prefijo = CONCAT('VIN',LPAD(NEW.COD_Modelo, 2,'0'));
    SET V_fecha = DATE_FORMAT(NOW(), '%y%m');

    SELECT COUNT(*) + 1 INTO V_consecutivo
    FROM ENSAMBLAJE_FINAL
    WHERE COD_Modelo= NEW.COD_Modelo;

    SET NEW.VIN = CONCAT( V_Prefijo,V_Fecha,LPAD(V_consecutivo,4,'0'));
END //
DELIMITER;

-- Probar el trigger TR_AsignarVIN
INSERT INTO ENSAMBLAJE_FINAL
(COD_Linea_Produccion, COD_Modelo, Version, Color, Caracteristicas_Especiales, Fecha_Inicio, Resultado_Final)
VALUES
(1, 1, 'Sport', 'Rojo', 'Asientos cuero', NOW(), 'Aprobado');
/*------------------------------------------------------------------------------------------------------------------------------------------------------*/
/*-------------------------------------------------------------EVT_Eventos------------------------------------------------------------------------------*/

/*1) EVT_VerificarStockComponentes: Verifica periódicamente niveles de stock de componentes.*/

CREATE EVENT EVT_VerificarStockComponentes
ON SCHEDULE  EVERY 1 DAY  STARTS '2025-11-02 06:00:00'
DO
    UPDATE `INVENTARIO` 
    SET alerta_stock = CASE WHEN Cantidad_Disponible < 30 THEN 'ALERTA' ELSE 'OPTIMO'
END ;
SELECT * FROM `INVENTARIO`;

/*2) EVT_GenerarReporteProduccion: Genera reportes diarios de producción.*/
DELIMITER //
CREATE EVENT EVT_GenerarReporteProduccion
ON SCHEDULE  EVERY 1 DAY  STARTS '2025-11-02 07:00:00'
DO
BEGIN
    CREATE OR REPLACE VIEW DAY_REPORTE_PRODUCCION AS
    SELECT op.COD_Modelo,
    op.Cantidad_A_Producir,
    op.Fecha_Finalizada
    FROM `ORDEN_PRODUCCION` op 
    INNER JOIN ENSAMBLAJE_FINAL ef ON op.COD_Modelo = ef.COD_Modelo
    WHERE op.Estado_Actual = 'Finalizada'
    AND ef.Resultado_Final = 'Aprobado'
    AND DATE(ef.Tiempo_Fin) = CURDATE();

END //
DELIMITER ;

/*3) EVT_ActualizarPlanesProduccion: Actualiza planes de producción según demanda y capacidad.*/
 
 DELIMITER $$

CREATE EVENT EVT_ActualizarPlanesProduccion
ON SCHEDULE EVERY 1 DAY STARTS '2025-11-02 12:10:00'
DO
BEGIN
    DECLARE V_COP_Modelo INT;
    DECLARE V_Pendiente INT DEFAULT 0;
    DECLARE V_En_Proceso INT DEFAULT 0;
    DECLARE V_Capacidad_Diaria INT DEFAULT 0;
    DECLARE V_DemandaTotal INT DEFAULT 0;
    DECLARE V_Cantidad_A_Producir INT DEFAULT 0;

   
    SELECT COD_Modelo 
    INTO V_COP_Modelo
    FROM ORDEN_PRODUCCION
    WHERE Estado_Actual = 'Finalizada'
    LIMIT 1;

 
    SELECT IFNULL(SUM(Cantidad_A_Producir),0) INTO V_Pendiente
    FROM ORDEN_PRODUCCION
    WHERE COD_Modelo = V_COP_Modelo AND Estado_Actual='Pendiente';

       SELECT IFNULL(SUM(Cantidad_A_Producir),0) INTO V_En_Proceso
    FROM ORDEN_PRODUCCION
    WHERE COD_Modelo = V_COP_Modelo AND Estado_Actual='En_Proceso';

   
    SELECT IFNULL(Capacidad_Diaria,0) INTO V_Capacidad_Diaria
    FROM LINEA_PRODUCCION
    WHERE COD_Modelo = V_COP_Modelo;

    
    SET V_DemandaTotal = V_Pendiente + V_En_Proceso;

    
    IF V_DemandaTotal > V_Capacidad_Diaria THEN
        SET V_Cantidad_A_Producir = V_Capacidad_Diaria;
    ELSE 
        SET V_Cantidad_A_Producir = V_DemandaTotal;
    END IF;
    INSERT INTO ORDEN_PRODUCCION(COD_Modelo, Cantidad_A_Producir, Estado_Actual, Prioridad)
    VALUES(V_COP_Modelo, V_Cantidad_A_Producir, 'Pendiente', 'Media');
END$$

DELIMITER ;

/*4)EVT_ProgramarMantenimientoPreventivo: Programa mantenimiento preventivo para maquinaria.*/

DELIMITER //

CREATE EVENT EVT_VerificarMantenimiento
ON SCHEDULE EVERY 1 DAY STARTS '2025-11-02 12:34:00'
DO
BEGIN

    UPDATE LINEA_PRODUCCION
    SET Estado_Operativo = 'Mantenimiento'
    WHERE Fecha_Ultimo_Mantenimiento IS NOT NULL
    AND DATEDIFF(CURDATE(), Fecha_Ultimo_Mantenimiento) >= 30;  -- por ejemplo 30 días
END;
//
DELIMITER ;

-- Supongamos que la línea 1 es la que queremos probar
UPDATE LINEA_PRODUCCION
SET Fecha_Ultimo_Mantenimiento = DATE_SUB(CURDATE(), INTERVAL 31 DAY)
WHERE Numero_Linea = 1;


/*5) EVT_ControlarTiemposEntregaProveedores: Monitorea tiempos de entrega de proveedores.*/

DELIMITER //
CREATE EVENT EVT_ControlarTiemposEntregaProveedores
ON SCHEDULE EVERY 1 DAY STARTS '2025-11-03 08:00:00'
DO
BEGIN
    -- Calcula el promedio de días de entrega por proveedor
    UPDATE PROVEEDOR p
    JOIN (
        SELECT 
            COD_Proveedor,
            AVG(DATEDIFF(Fecha_Entrega_Real, Fecha_Entrega_Requerido)) AS Promedio_Desviacion
        FROM ORDEN_COMPRA_COMPONENTES
        WHERE Fecha_Entrega_Real IS NOT NULL
        GROUP BY COD_Proveedor
    ) t ON p.COD_Proveedor = t.COD_Proveedor
    SET 
        p.Tiempo_Promedio_Entrega = t.Promedio_Desviacion,
        p.Tiempo_Cumple = CASE 
                             WHEN t.Promedio_Desviacion <= 0 THEN 'Si'   -- cumple si no se pasó de la fecha
                             ELSE 'No'                                   -- incumple si entregó tarde
                          END;
END;
//
DELIMITER ;

/*1¿Cuáles son todas las estaciones de una línea de producción específica?*/
SELECT * 
FROM ESTACIONES_TRABAJO 
WHERE COD_Linea_Perteneciente = 1;

/*2¿Qué componentes tienen stock menor al mínimo requerido?*/
SELECT c.COD_Componentes, c.Descripcion, i.Cantidad_Disponible, c.Stock_Minimo_Necesario
FROM COMPONENTES c
INNER JOIN INVENTARIO i ON c.COD_Componentes = i.COD_Componente
WHERE i.Cantidad_Disponible < c.Stock_Minimo_Necesario;

/*3¿Cuáles son los vehículos fabricados en cierta línea y de determinado modelo?*/
SELECT *
FROM ENSAMBLAJE_FINAL
WHERE COD_Linea_Produccion = 2 
AND COD_Modelo = 1;

/*4¿Qué empleados no pertenecen a las líneas de producción 3 o 4?*/
SELECT *
FROM EMPLEADO
WHERE COD_Linea_Asignada NOT IN (3,4) OR COD_Linea_Asignada IS NULL;

/*5¿Cuáles son las órdenes de producción programadas en marzo de 2024?*/
SELECT *
FROM ORDEN_PRODUCCION
WHERE MONTH(Fecha_Emision) = 3 
AND YEAR(Fecha_Emision) = 2024;

/*6¿Qué componentes son de los proveedores 1, 3 o 7?*/
SELECT *
FROM COMPONENTES
WHERE COD_Proveedor IN (1,3);

/*7¿Cuáles son los modelos de vehículos con características "híbrido" o "eléctrico" en su descripción?*/
SELECT *
FROM MODELO
WHERE Especificaciones_Tecnicas LIKE '%híbrido%' 
   OR Especificaciones_Tecnicas LIKE '%eléctrico%';

/*8¿Qué controles de calidad ya tienen resultado final registrado?*/
SELECT *
FROM CONTROL_CALIDAD
WHERE Decision_Final IS NOT NULL;

/*9¿Cuáles son los proveedores ordenados por tiempo de entrega promedio ascendente?*/
SELECT *
FROM PROVEEDOR
ORDER BY Tiempo_Promedio_Entrega ASC;

/*10¿Cuál es el tiempo promedio de ensamblaje por modelo de vehículo?*/
SELECT COD_Modelo, AVG(Tiempo_Ensamblaje) AS Promedio_Ensamblaje
FROM MODELO
GROUP BY COD_Modelo;











