USE autofactory;

-- ⚠️ Esto borra TODO lo que haya en la base de datos
DROP DATABASE autofactory;

-- Y la vuelves a crear vacía
CREATE DATABASE autofactory;
USE autofactory;


-- =========================
-- 1️⃣ TABLAS BASE
-- =========================
CREATE TABLE PROVEEDOR (
  COD_Proveedor INT PRIMARY KEY AUTO_INCREMENT,
  Razon_Social VARCHAR(20) NOT NULL,
  RUC VARCHAR(20) UNIQUE NOT NULL,
  Direccion VARCHAR(100) NOT NULL,
  Telefono VARCHAR(20) NOT NULL,
  Email VARCHAR(50) UNIQUE NOT NULL,
  Contacto_Personal VARCHAR(20) NOT NULL,
  Tiempo_Promedio_Entrega INT NOT NULL,
  Evaluacion_Calidad ENUM('Excelente','Muy_Bueno','Bueno','Regular','Deficiente') DEFAULT 'Bueno'
);

CREATE TABLE CATEGORIA_COMPONENTE (
  ID_Categoria INT PRIMARY KEY AUTO_INCREMENT,
  Nombre VARCHAR(50) NOT NULL,
  Descripcion VARCHAR(100)
);

CREATE TABLE COMPONENTES (
  COD_Componentes INT PRIMARY KEY AUTO_INCREMENT,
  COD_Proveedor INT NOT NULL,
  Descripcion VARCHAR(200) NOT NULL,
  Especificaciones_Tecnicas VARCHAR(200) NOT NULL,
  Tiempo_Entrega_Promedio INT NOT NULL,
  Costo_Unitario DECIMAL(10,2) NOT NULL,
  Stock_Minimo_Necesario TINYINT NOT NULL,
  ID_Categoria INT,
  FOREIGN KEY (COD_Proveedor) REFERENCES PROVEEDOR(COD_Proveedor) ON DELETE CASCADE,
  FOREIGN KEY (ID_Categoria) REFERENCES CATEGORIA_COMPONENTE(ID_Categoria) ON DELETE CASCADE
);

-- =========================
-- 2️⃣ TABLAS DE MODELOS
-- =========================
CREATE TABLE MODELO (
  COD_Modelo INT PRIMARY KEY AUTO_INCREMENT,
  Nombre VARCHAR(20) NOT NULL,
  Categoria ENUM('Sedan','SUV','Pickup') NOT NULL,
  Version_Disponible VARCHAR(50) NOT NULL,
  Especificaciones_Tecnicas VARCHAR(100) NOT NULL,
  Tiempo_Ensamblaje TINYINT UNSIGNED NOT NULL
);

CREATE TABLE MODELO_COMPONENTES (
  ID INT PRIMARY KEY AUTO_INCREMENT,
  COD_Componente INT NOT NULL,
  COD_Modelo INT NOT NULL,
  Cantidad_Requerida INT NOT NULL,
  FOREIGN KEY (COD_Componente) REFERENCES COMPONENTES(COD_Componentes) ON DELETE CASCADE,
  FOREIGN KEY (COD_Modelo) REFERENCES MODELO(COD_Modelo) ON DELETE CASCADE
);

-- =========================
-- 3️⃣ ORDENES DE COMPRA
-- =========================
CREATE TABLE ORDEN_COMPRA_COMPONENTES (
  COD_OrdenCompra INT PRIMARY KEY AUTO_INCREMENT,
  COD_Proveedor INT NOT NULL,
  Condiciones_Pago VARCHAR(50) NOT NULL,
  Termino_Envio VARCHAR(50) NOT NULL,
  Estado ENUM('Pendiente','En_Proceso','Entregado','Cancelado') NOT NULL,
  Fecha_Entrega_Requerido DATE NOT NULL,
  Fecha_Creacion DATE,
  Fecha_Entrega_Real DATE,
  FOREIGN KEY (COD_Proveedor) REFERENCES PROVEEDOR(COD_Proveedor) ON DELETE CASCADE
);

CREATE TABLE DETALLE_ORDEN_COMPRA (
  COD_Detalle INT PRIMARY KEY AUTO_INCREMENT,
  COD_OrdenCompra INT,
  COD_Componente INT,
  Cantidad_Solicitada INT,
  FOREIGN KEY (COD_OrdenCompra) REFERENCES ORDEN_COMPRA_COMPONENTES(COD_OrdenCompra),
  FOREIGN KEY (COD_Componente) REFERENCES COMPONENTES(COD_Componentes)
);

-- =========================
-- 4️⃣ INVENTARIO Y CONTROL DE CALIDAD
-- =========================
CREATE TABLE INVENTARIO (
  COD_Inventario INT PRIMARY KEY AUTO_INCREMENT,
  COD_Componente INT NOT NULL,
  Fecha_Entrada DATE NOT NULL,
  Cantidad_Disponible INT NOT NULL,
  Ubicacion_Almacenamiento VARCHAR(20) NOT NULL,
  FOREIGN KEY (COD_Componente) REFERENCES COMPONENTES(COD_Componentes) ON DELETE CASCADE
);

-- =========================
-- 5️⃣ EMPLEADOS Y PRODUCCIÓN
-- =========================
CREATE TABLE EMPLEADO (
  COD_Empleado INT PRIMARY KEY AUTO_INCREMENT,
  COD_Linea_Asignada INT NULL,
  Nombre VARCHAR(20) NOT NULL,
  Apellido VARCHAR(20),
  Documentos_Identidad VARCHAR(50) UNIQUE NOT NULL,
  Puesto VARCHAR(20) NOT NULL,
  Especializacion VARCHAR(50) NOT NULL,
  Habilidades_Certificadas VARCHAR(50) NOT NULL,
  Turno ENUM('Noche','Mañana','Tarde') NOT NULL,
  Evaluacion_Desempeño ENUM('Excelente','Muy_Bueno','Bueno','Regular','Deficiente') NOT NULL,
  Fecha_Contratacion DATE NOT NULL
);

CREATE TABLE LINEA_PRODUCCION (
  Numero_Linea INT PRIMARY KEY AUTO_INCREMENT,
  COD_Modelo INT NOT NULL,
  Supervisor_Responsable INT NULL,
  Capacidad_Diaria TINYINT UNSIGNED NOT NULL,
  Numero_Estaciones_Trabajo INT NOT NULL,
  Turno_Activo ENUM('Mañana','Tarde','Noche'),
  Estado_Operativo ENUM('MantenImiento','Activo','Inactivo'),
  Fecha_Ultimo_Mantenimiento DATE,
  FOREIGN KEY (COD_Modelo) REFERENCES MODELO(COD_Modelo) ON DELETE CASCADE,
  FOREIGN KEY (Supervisor_Responsable) REFERENCES EMPLEADO(COD_Empleado) ON DELETE SET NULL
);

ALTER TABLE EMPLEADO
ADD CONSTRAINT FK_Linea_Empleado
FOREIGN KEY (COD_Linea_Asignada) REFERENCES LINEA_PRODUCCION(Numero_Linea) ON DELETE SET NULL;

CREATE TABLE ESTACIONES_TRABAJO (
  COD_Estacion INT PRIMARY KEY AUTO_INCREMENT,
  COD_Linea_Perteneciente INT NOT NULL,
  Nombre VARCHAR(50) NOT NULL,
  Herramientas_Requeridas VARCHAR(100) NOT NULL,
  Descripcion_Operaciones VARCHAR(100) NOT NULL,
  Unidad_Tiempo_Estandar ENUM('Minuto','Horas','Dias') NOT NULL,
  Tiempo_Estandar_X_Operacion INT NOT NULL,
  FOREIGN KEY (COD_Linea_Perteneciente) REFERENCES LINEA_PRODUCCION(Numero_Linea) ON DELETE CASCADE
);

CREATE TABLE ESTACION_OPERARIO (
  ID INT PRIMARY KEY AUTO_INCREMENT,
  COD_Empleado INT NOT NULL,
  COD_Estacion_Trabajo INT NOT NULL,
  Turno_Asignado INT NOT NULL,
  FOREIGN KEY (COD_Empleado) REFERENCES EMPLEADO(COD_Empleado) ON DELETE CASCADE,
  FOREIGN KEY (COD_Estacion_Trabajo) REFERENCES ESTACIONES_TRABAJO(COD_Estacion) ON DELETE CASCADE
);

-- =========================
-- 6️⃣ ORDENES DE PRODUCCIÓN
-- =========================
CREATE TABLE ORDEN_PRODUCCION (
  COD_Orden_Produccion INT PRIMARY KEY AUTO_INCREMENT,
  COD_Modelo INT NOT NULL,
  Fecha_Emision DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Cantidad_A_Producir INT NOT NULL,
  Fecha_Inicio DATE NULL,
  Fecha_Finalizada DATE NULL,
  Estado_Actual ENUM('Cancelada','Finalizada','En_Proceso','Pendiente') NOT NULL,
  Prioridad ENUM('Alta','Media','Baja'),
  FOREIGN KEY (COD_Modelo) REFERENCES MODELO(COD_Modelo) ON DELETE CASCADE
);

CREATE TABLE ESTADISTICAS_PRODUCCION (
  ID_Estadistica INT PRIMARY KEY AUTO_INCREMENT,
  COD_Orden_Produccion INT,
  Total_Producido INT,
  Total_Aprobado INT,
  Total_Rechazado INT,
  Porcentaje_Aprobacion DECIMAL(5,2),
  Duracion_Produccion INT,
  Fecha_Actualizacion DATETIME,
  FOREIGN KEY (COD_Orden_Produccion) REFERENCES ORDEN_PRODUCCION(COD_Orden_Produccion)
);

CREATE TABLE ORDEN_PRODUCCION_COMPONENTES (
  ID INT PRIMARY KEY AUTO_INCREMENT,
  COD_Orden_Produccion INT NOT NULL,
  COD_Componente INT NOT NULL,
  Cantidad_Asignada INT NOT NULL,
  FOREIGN KEY (COD_Orden_Produccion) REFERENCES ORDEN_PRODUCCION(COD_Orden_Produccion) ON DELETE CASCADE,
  FOREIGN KEY (COD_Componente) REFERENCES COMPONENTES(COD_Componentes) ON DELETE CASCADE
);

CREATE TABLE OPERACION_ESTACION (
  ID INT AUTO_INCREMENT PRIMARY KEY,
  COD_Orden_Produccion INT,
  COD_Linea INT,
  COD_Estacion INT,
  COD_Empleado INT,
  Hora_Inicio DATETIME,
  Hora_Fin DATETIME,
  Estado ENUM('Inicio','Fin'),
  Tiempo_Estandar INT,
  Tiempo_Real INT,
  Desviacion FLOAT
);

-- =========================
-- 7️⃣ ENSAMBLAJE FINAL Y CONTROL DE CALIDAD
-- =========================
CREATE TABLE ENSAMBLAJE_FINAL (
  COD_Identificacion_Vehicular INT PRIMARY KEY AUTO_INCREMENT,
  COD_Linea_Produccion INT NOT NULL,
  COD_Modelo INT NOT NULL,
  Version VARCHAR(50) NOT NULL,
  Color VARCHAR(20) NOT NULL,
  Caracteristicas_Especiales VARCHAR(100) NOT NULL,
  Fecha_Inicio DATE NOT NULL,
  Resultado_Final ENUM('Aprobado','Rechazado') NOT NULL,
  Prueba_Realizada INT NULL,
  VIN VARCHAR(20),
  Tiempo_Fin DATETIME,
  FOREIGN KEY (COD_Linea_Produccion) REFERENCES LINEA_PRODUCCION(Numero_Linea) ON DELETE CASCADE,
  FOREIGN KEY (COD_Modelo) REFERENCES MODELO(COD_Modelo) ON DELETE CASCADE
);

CREATE TABLE CONTROL_CALIDAD (
  COD_Inspeccion INT PRIMARY KEY AUTO_INCREMENT,
  COD_Orden_Produccion INT NOT NULL,
  COD_Estacion_Trabajo INT NOT NULL,
  COD_Vehiculo_Inspeccion INT NOT NULL,
  COD_Inspector_Responsable INT NOT NULL,
  Fecha_Hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Parametros_Evaluados VARCHAR(100) NOT NULL,
  Resultados VARCHAR(100) NOT NULL,
  Defecto_Encontrado VARCHAR(100),
  Decision_Final ENUM('Aprobado','Rechazado','Requiere_Revision'),
  FOREIGN KEY (COD_Orden_Produccion) REFERENCES ORDEN_PRODUCCION(COD_Orden_Produccion) ON DELETE CASCADE,
  FOREIGN KEY (COD_Estacion_Trabajo) REFERENCES ESTACIONES_TRABAJO(COD_Estacion) ON DELETE CASCADE,
  FOREIGN KEY (COD_Vehiculo_Inspeccion) REFERENCES ENSAMBLAJE_FINAL(COD_Identificacion_Vehicular) ON DELETE CASCADE,
  FOREIGN KEY (COD_Inspector_Responsable) REFERENCES EMPLEADO(COD_Empleado) ON DELETE CASCADE
);

ALTER TABLE ENSAMBLAJE_FINAL
ADD CONSTRAINT FK_Prueba_ControlCalidad
FOREIGN KEY (Prueba_Realizada) REFERENCES CONTROL_CALIDAD(COD_Inspeccion) ON DELETE SET NULL;

CREATE TABLE CONTROL_CALIDAD_COMPONENTES (
  COD_Calidad_Componentes INT PRIMARY KEY AUTO_INCREMENT,
  COD_Proveedor INT NOT NULL,
  COD_Inventario INT NOT NULL,
  COD_Inspector INT NOT NULL,
  COD_Componente INT NOT NULL,
  Evaluacion ENUM('Aprobado','Revision','Rechazado'),
  Fecha_Evaluacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (COD_Proveedor) REFERENCES PROVEEDOR(COD_Proveedor) ON DELETE CASCADE,
  FOREIGN KEY (COD_Inventario) REFERENCES INVENTARIO(COD_Inventario) ON DELETE CASCADE,
  FOREIGN KEY (COD_Componente) REFERENCES COMPONENTES(COD_Componentes) ON DELETE CASCADE,
  FOREIGN KEY (COD_Inspector) REFERENCES EMPLEADO(COD_Empleado) ON DELETE CASCADE
);

USE autofactory;

-- =========================
-- PROVEEDORES (6)
-- =========================
INSERT INTO PROVEEDOR (Razon_Social, RUC, Direccion, Telefono, Email, Contacto_Personal, Tiempo_Promedio_Entrega, Evaluacion_Calidad)
VALUES
('ACME Parts S.A.', '9001002001', 'Av. Industrias 100', '3110000001', 'contacto@acmeparts.com', 'Juan Perez', 5, 'Muy_Bueno'),
('Global Components', '9001002002', 'Calle Comercio 45', '3110000002', 'ventas@globalcom.com', 'María López', 7, 'Bueno'),
('TechSupply Ltda', '9001002003', 'Zona Franca 12', '3110000003', 'info@techsupply.com', 'Carlos Ruiz', 3, 'Excelente'),
('PartsWorld S.A.S', '9001002004', 'Parque Industrial 3', '3110000004', 'ventas@partsworld.com', 'Lucía Gómez', 9, 'Regular'),
('Metales & Más', '9001002005', 'Polígono 8', '3110000005', 'contacto@metales.com', 'Andrés Díaz', 10, 'Bueno'),
('ElectroMotores', '9001002006', 'Km 5 Vía Norte', '3110000006', 'support@electromotores.com', 'Diego Rojas', 4, 'Muy_Bueno');

-- =========================
-- CATEGORIAS COMPONENTES (5)
-- =========================
INSERT INTO CATEGORIA_COMPONENTE (Nombre, Descripcion)
VALUES
('Motor & Tren Motriz', 'Componentes del tren motriz y motor'),
('Carrocería', 'Piezas estructurales y paneles'),
('Electrónica', 'ECUs, sensores, cableado'),
('Suspensión & Frenos', 'Amortiguadores, discos, pastillas'),
('Interior', 'Asientos, tapicería, tablero');

-- =========================
-- COMPONENTES (20)
-- =========================
-- COD_Proveedor distribuye entre los 6 proveedores
INSERT INTO COMPONENTES (COD_Proveedor, Descripcion, Especificaciones_Tecnicas, Tiempo_Entrega_Promedio, Costo_Unitario, Stock_Minimo_Necesario, ID_Categoria)
VALUES
(1, 'Motor 1.6L', '4 cilindros, 110hp', 7, 1250.00, 5, 1),
(1, 'Caja de cambios 5V', 'Manual, 5 velocidades', 10, 800.00, 3, 1),
(2, 'Puerta Delantera Izq', 'Acero, pre-pintada', 14, 220.00, 10, 2),
(2, 'Puerta Trasera Der', 'Acero, pre-pintada', 14, 220.00, 10, 2),
(3, 'Unidad ECU', 'Control motor', 5, 450.00, 4, 3),
(3, 'Sensor ABS', 'Sensor rueda', 3, 45.00, 20, 3),
(4, 'Amortiguador Delantero', 'Gas press', 12, 75.00, 12, 4),
(4, 'Disco Freno 280mm', 'Ventilado', 12, 60.00, 15, 4),
(5, 'Asiento Delantero', 'Tela, reclinable', 8, 180.00, 8, 5),
(5, 'Tapizado Kit', 'Juego completo interior', 10, 300.00, 5, 5),
(6, 'Alternador 12V', '90A', 6, 140.00, 6, 3),
(6, 'Bomba Gasolina', 'Eléctrica', 6, 95.00, 6, 1),
(1, 'Radiador', 'Aluminio 12 filas', 9, 120.00, 6, 2),
(2, 'Parachoques Del', 'Plástico reforzado', 11, 110.00, 8, 2),
(3, 'Cableado Principal', 'Maestro 1.8m', 7, 75.00, 10, 3),
(4, 'Pastilla Freno Del', 'Cerámica', 12, 20.00, 40, 4),
(5, 'Volante', 'Plástico/Tela', 9, 65.00, 10, 5),
(6, 'Filtro Aceite', 'Spin-on', 4, 9.50, 50, 1),
(1, 'Correa Tiempo', 'Refuerzo EPDM', 8, 25.00, 30, 1),
(2, 'Espejo Lateral', 'Con control eléctrico', 10, 48.00, 12, 2);

-- =========================
-- INVENTARIO (matching components) - cantidades suficientes para asignaciones
-- =========================
INSERT INTO INVENTARIO (COD_Componente, Fecha_Entrada, Cantidad_Disponible, Ubicacion_Almacenamiento)
VALUES
(1, '2025-10-01', 20, 'A1'),
(2, '2025-10-02', 10, 'A1'),
(3, '2025-10-03', 50, 'B2'),
(4, '2025-10-04', 45, 'B2'),
(5, '2025-10-05', 25, 'C1'),
(6, '2025-10-06', 120, 'C1'),
(7, '2025-10-07', 40, 'D1'),
(8, '2025-10-07', 60, 'D1'),
(9, '2025-10-08', 30, 'E1'),
(10, '2025-10-09', 18, 'E1'),
(11, '2025-10-10', 22, 'C2'),
(12, '2025-10-11', 24, 'A2'),
(13, '2025-10-12', 16, 'B3'),
(14, '2025-10-12', 15, 'B3'),
(15, '2025-10-13', 35, 'C3'),
(16, '2025-10-14', 200, 'D2'),
(17, '2025-10-14', 28, 'E2'),
(18, '2025-10-15', 500, 'F1'),
(19, '2025-10-16', 60, 'G1'),
(20, '2025-10-16', 20, 'G1');

-- =========================
-- MODELOS (3 modelos)
-- =========================
INSERT INTO MODELO (Nombre, Categoria, Version_Disponible, Especificaciones_Tecnicas, Tiempo_Ensamblaje)
VALUES
('Aurora', 'Sedan', 'Sport', 'Motor 1.6L, 5 plazas', 2),
('Atlas', 'SUV', 'OffRoad', 'Motor 2.0T, 7 plazas', 3),
('Ranger', 'Pickup', 'Work', 'Motor 2.2T, caja reforzada', 3);

-- =========================
-- MODELO_COMPONENTES (mapeo) - cantidades requeridas por vehículo
-- =========================
-- Modelo 1 (Aurora)
INSERT INTO MODELO_COMPONENTES (COD_Componente, COD_Modelo, Cantidad_Requerida)
VALUES
(1, 1, 1),  
(2, 1, 1),  
(13,1,1),   
(18,1,1),   
(9,1,2),    
(10,1,1)   

-- Modelo 2 (Atlas)
(1,2,1),
(2,2,1),
(5,2,1),  
(6,2,4),    
(8,2,4),    
(11,2,1),   
(15,2,1),

-- Modelo 3 (Ranger)
(1,3,1),
(2,3,1),
(7,3,4),
(16,3,4),
(12,3,1),
(19,3,1);

-- =========================
-- EMPLEADOS (12) - inicialmente sin COD_Linea_Asignada (se actualizará)
-- =========================
INSERT INTO EMPLEADO (COD_Linea_Asignada, Nombre, Apellido, Documentos_Identidad, Puesto, Especializacion, Habilidades_Certificadas, Turno, Evaluacion_Desempeño, Fecha_Contratacion)
VALUES
(NULL, 'Luis', 'Martínez', 'CC1001001', 'Supervisor', 'Gestión de Línea', 'Líder,Calidad', 'Mañana', 'Muy_Bueno', '2022-03-10'),
(NULL, 'Ana', 'Pérez', 'CC1001002', 'Ingeniero', 'Calidad', 'Inspección,Electrónica', 'Mañana', 'Excelente', '2023-01-15'),
(NULL, 'Diego', 'Santos', 'CC1001003', 'Operario', 'Montaje', 'Montaje,Motor', 'Tarde', 'Bueno', '2024-06-01'),
(NULL, 'Carolina', 'Gómez', 'CC1001004', 'Operario', 'Montaje', 'Carrocería,Montaje', 'Mañana', 'Bueno', '2024-02-20'),
(NULL, 'Jorge', 'Ramírez', 'CC1001005', 'Técnico', 'Mecánica', 'Frenos,Suspensión', 'Noche', 'Muy_Bueno', '2021-11-05'),
(NULL, 'Sofía', 'López', 'CC1001006', 'Operario', 'Electricidad', 'Electrónica,ECU', 'Tarde', 'Excelente', '2023-08-30'),
(NULL, 'Pedro', 'Vargas', 'CC1001007', 'Operario', 'Montaje', 'Montaje,Tapicería', 'Mañana', 'Bueno', '2022-12-12'),
(NULL, 'María', 'Fernández', 'CC1001008', 'Inspector', 'Control Calidad', 'Inspección,Medición', 'Mañana', 'Muy_Bueno', '2020-05-18'),
(NULL, 'Ricardo', 'Núñez', 'CC1001009', 'Operario', 'Montaje', 'Motor,Pruebas', 'Noche', 'Bueno', '2024-04-01'),
(NULL, 'Valentina', 'Quintero', 'CC1001010', 'Operario', 'Montaje', 'Carrocería,Montaje', 'Tarde', 'Bueno', '2023-09-10'),
(NULL, 'Hector', 'Blanco', 'CC1001011', 'Mecánico', 'Mantenimiento', 'Mecánica,Electricidad', 'Mañana', 'Muy_Bueno', '2019-07-22'),
(NULL, 'Laura', 'Rojas', 'CC1001012', 'Operario', 'Montaje', 'Montaje,Tapicería', 'Tarde', 'Bueno', '2024-01-17');

-- =========================
-- LINEAS DE PRODUCCIÓN (3) - Supervisor_Responsable se actualizará después
-- =========================
INSERT INTO LINEA_PRODUCCION (COD_Modelo, Supervisor_Responsable, Capacidad_Diaria, Numero_Estaciones_Trabajo, Turno_Activo, Estado_Operativo, Fecha_Ultimo_Mantenimiento)
VALUES
(1, NULL, 8, 6, 'Mañana', 'Activo', '2025-09-01'),
(2, NULL, 6, 5, 'Mañana', 'Activo', '2025-09-10'),
(3, NULL, 5, 4, 'Tarde', 'Activo', '2025-08-20');

-- Actualizamos empleados para asignarles la línea (COD_Linea_Asignada)
UPDATE EMPLEADO SET COD_Linea_Asignada = 1 WHERE Nombre IN ('Luis','Carolina','Pedro','Laura');
UPDATE EMPLEADO SET COD_Linea_Asignada = 2 WHERE Nombre IN ('Ana','Sofía','Valentina');
UPDATE EMPLEADO SET COD_Linea_Asignada = 3 WHERE Nombre IN ('Jorge','Ricardo','Hector');

-- Asignamos supervisores (usando empleados ya insertados)
UPDATE LINEA_PRODUCCION SET Supervisor_Responsable = (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Luis' LIMIT 1) WHERE COD_Modelo = 1;
UPDATE LINEA_PRODUCCION SET Supervisor_Responsable = (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Ana' LIMIT 1) WHERE COD_Modelo = 2;
UPDATE LINEA_PRODUCCION SET Supervisor_Responsable = (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Jorge' LIMIT 1) WHERE COD_Modelo = 3;

-- =========================
-- ESTACIONES_DE_TRABAJO (por línea)
-- =========================
INSERT INTO ESTACIONES_TRABAJO (COD_Linea_Perteneciente, Nombre, Herramientas_Requeridas, Descripcion_Operaciones, Unidad_Tiempo_Estandar, Tiempo_Estandar_X_Operacion)
VALUES
(1, 'Chasis Prep', 'Soldadora,Elevador', 'Montaje chasis', 'Horas', 2),
(1, 'Motor Fit', 'Grúa,Herramientas torque', 'Instalación motor y caja', 'Horas', 3),
(1, 'Interiores', 'Remachadora,Adhesivos', 'Montaje interiores', 'Horas', 2),
(1, 'Control Calidad Final', 'Equipos medición', 'Inspección final', 'Horas', 1),
(2, 'Carrocería', 'Cabina pinta', 'Pintura y ensamblaje', 'Horas', 4),
(2, 'Electrónica', 'Estación electrónica', 'Instalación ECU y cableado', 'Minuto', 120),
(2, 'Pruebas Dinámicas', 'Rampas,Banco pruebas', 'Pruebas', 'Horas', 2),
(3, 'Montaje Caja', 'Herramientas torque', 'Montaje caja y accesorios', 'Horas', 3),
(3, 'Alineación', 'Equipo alineación', 'Alineación y ajustes', 'Minuto', 90);

-- =========================
-- ESTACION_OPERARIO (asignaciones iniciales)
-- =========================
-- Vinculamos algunos empleados a estaciones
INSERT INTO ESTACION_OPERARIO (COD_Empleado, COD_Estacion_Trabajo, Turno_Asignado)
VALUES
((SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Pedro' LIMIT 1), (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Chasis Prep' LIMIT 1), 1),
((SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Diego' LIMIT 1), (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Motor Fit' LIMIT 1), 2),
((SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Sofía' LIMIT 1), (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Electrónica' LIMIT 1), 2),
((SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Control Calidad Final' LIMIT 1), 1);

-- =========================
-- ORDEN_PRODUCCION (varias órdenes, estados mixtos)
-- =========================
INSERT INTO ORDEN_PRODUCCION (COD_Modelo, Fecha_Emision, Cantidad_A_Producir, Fecha_Inicio, Fecha_Finalizada, Estado_Actual, Prioridad)
VALUES
(1, '2025-10-01 08:00:00', 10, '2025-10-02', '2025-10-12', 'Finalizada', 'Alta'),
(1, '2025-10-15 09:00:00', 8, '2025-10-16', NULL, 'En_Proceso', 'Media'),
(2, '2025-10-20 10:00:00', 6, '2025-10-22', NULL, 'En_Proceso', 'Alta'),
(3, '2025-10-25 11:00:00', 5, NULL, NULL, 'Pendiente', 'Baja'),
(2, '2025-09-20 08:30:00', 4, '2025-09-21', '2025-10-02', 'Finalizada', 'Media');

-- =========================
-- ENSAMBLAJE_FINAL (vehículos ensamblados) - some finished with Tiempo_Fin
-- TR_AsignarVIN will auto-populate VIN on insert
-- =========================
INSERT INTO ENSAMBLAJE_FINAL (COD_Linea_Produccion, COD_Modelo, Version, Color, Caracteristicas_Especiales, Fecha_Inicio, Resultado_Final, Prueba_Realizada, Tiempo_Fin)
VALUES
(1, 1, 'Sport', 'Rojo', 'Asientos cuero', '2025-10-02', 'Aprobado', NULL, '2025-10-04 14:00:00'),
(1, 1, 'Sport', 'Azul', 'Asientos tela', '2025-10-03', 'Rechazado', NULL, '2025-10-05 12:00:00'),
(1, 1, 'Sport', 'Gris', 'Tapizado premium', '2025-10-16', 'Aprobado', NULL, '2025-10-18 16:00:00'),
(2, 2, 'OffRoad', 'Negro', 'Kit 4x4', '2025-09-21', 'Aprobado', NULL, '2025-09-24 10:00:00'),
(3, 3, 'Work', 'Blanco', 'Batea reforzada', '2025-10-26', 'Aprobado', NULL, '2025-10-28 09:00:00');

-- =========================
-- ORDEN_PRODUCCION_COMPONENTES (asignaciones) - trigger TR_ActualizarInventarioComponentes will run
-- Ensure inventory > Cantidad_Asignada (trigger requires >)
-- =========================
-- Assign for order 1 (Finalizada) and order 2 (En_Proceso)
INSERT INTO ORDEN_PRODUCCION_COMPONENTES (COD_Orden_Produccion, COD_Componente, Cantidad_Asignada)
VALUES
(1, 1, 1),
(1, 2, 1),
(1, 13,1),
(1, 18,1),
(2, 1, 1),
(2, 6, 4),
(3, 6, 4),
(3, 8, 4),
(4, 7, 4);

-- =========================
-- CONTROL_CALIDAD (inspecciones de vehículos) - vinculadas a ENSAMBLAJE_FINAL
-- =========================
INSERT INTO CONTROL_CALIDAD (COD_Orden_Produccion, COD_Estacion_Trabajo, COD_Vehiculo_Inspeccion, COD_Inspector_Responsable, Parametros_Evaluados, Resultados, Defecto_Encontrado, Decision_Final)
VALUES
(1, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Control Calidad Final' LIMIT 1), (SELECT COD_Identificacion_Vehicular FROM ENSAMBLAJE_FINAL WHERE Color='Rojo' LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), 'Frenos,Motor', 'Todo OK', 'Ninguno', 'Aprobado'),
(1, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Control Calidad Final' LIMIT 1), (SELECT COD_Identificacion_Vehicular FROM ENSAMBLAJE_FINAL WHERE Color='Azul' LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), 'Motor', 'Vibración detectada', 'Soporte motor flojo', 'Rechazado'),
(2, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Control Calidad Final' LIMIT 1), (SELECT COD_Identificacion_Vehicular FROM ENSAMBLAJE_FINAL WHERE Color='Gris' LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Ana' LIMIT 1), 'Electrónica', 'OK', 'Ninguno', 'Aprobado'),
(5, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Pruebas Dinámicas' LIMIT 1), (SELECT COD_Identificacion_Vehicular FROM ENSAMBLAJE_FINAL WHERE COD_Modelo=2 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), 'Dinámica', 'OK', 'Ninguno', 'Aprobado');

-- =========================
-- CONTROL_CALIDAD_COMPONENTES (calidad por proveedor) - para alimentar vistas y trigger de proveedores
-- =========================
INSERT INTO CONTROL_CALIDAD_COMPONENTES (COD_Proveedor, COD_Inventario, COD_Inspector, COD_Componente, Evaluacion)
VALUES
(1, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=1 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), 1, 'Aprobado'),
(1, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=2 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='María' LIMIT 1), 2, 'Aprobado'),
(3, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=5 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Ana' LIMIT 1), 5, 'Aprobado'),
(3, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=11 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Ana' LIMIT 1), 11, 'Revision'),
(4, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=7 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Jorge' LIMIT 1), 7, 'Aprobado'),
(5, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=9 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Pedro' LIMIT 1), 9, 'Aprobado'),
(6, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=11 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Sofía' LIMIT 1), 11, 'Aprobado'),
(2, (SELECT COD_Inventario FROM INVENTARIO WHERE COD_Componente=3 LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Valentina' LIMIT 1), 3, 'Aprobado');

-- =========================
-- ORDEN_COMPRA_COMPONENTES (algunas órdenes de compra históricas)
-- =========================
INSERT INTO ORDEN_COMPRA_COMPONENTES (COD_Proveedor, Condiciones_Pago, Termino_Envio, Estado, Fecha_Entrega_Requerido, Fecha_Creacion, Fecha_Entrega_Real)
VALUES
(1, 'Contado', '3 días', 'Entregado', '2025-10-05', '2025-10-01', '2025-10-05'),
(3, '30 días', '5 días', 'Entregado', '2025-09-25', '2025-09-20', '2025-09-24'),
(4, 'Contado', '7 días', 'Pendiente', '2025-11-05', CURDATE(), NULL);

-- =========================
-- DETALLE_ORDEN_COMPRA (detalles)
-- =========================
INSERT INTO DETALLE_ORDEN_COMPRA (COD_OrdenCompra, COD_Componente, Cantidad_Solicitada)
VALUES
((SELECT COD_OrdenCompra FROM ORDEN_COMPRA_COMPONENTES WHERE COD_Proveedor=1 LIMIT 1), 1, 5),
((SELECT COD_OrdenCompra FROM ORDEN_COMPRA_COMPONENTES WHERE COD_Proveedor=3 LIMIT 1), 5, 3);

-- =========================
-- OPERACION_ESTACION (registro de tiempos) - un par de filas
-- =========================
INSERT INTO OPERACION_ESTACION (COD_Orden_Produccion, COD_Linea, COD_Estacion, COD_Empleado, Hora_Inicio, Estado, Tiempo_Estandar)
VALUES
(2, 1, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Motor Fit' LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Diego' LIMIT 1), '2025-10-16 08:30:00', 'Inicio', 3),
(2, 1, (SELECT COD_Estacion FROM ESTACIONES_TRABAJO WHERE Nombre='Motor Fit' LIMIT 1), (SELECT COD_Empleado FROM EMPLEADO WHERE Nombre='Diego' LIMIT 1), '2025-10-16 08:30:00', 'Fin', 3);

-- =========================
-- ESTADISTICAS_PRODUCCION (vacío por triggers normalmente) - inserción de ejemplo (si quieres precargar)
-- =========================
-- (normalmente se genera por trigger TR_ActualizarEstadisticasProduccion)
-- No se inserta explícitamente para no romper lógica del trigger

-- =========================
-- Ajustes finales: algunos updates para coherencia
-- =========================
-- Asegurar que al menos una orden En_Proceso existe y está vinculada a vehículos
UPDATE ORDEN_PRODUCCION SET Estado_Actual='En_Proceso' WHERE COD_Orden_Produccion = 2;
-- Vincular Prueba_Realizada en ENSAMBLAJE_FINAL a alguna inspección (si control_calidad ya creó IDs)
UPDATE ENSAMBLAJE_FINAL ef
SET Prueba_Realizada = (SELECT COD_Inspeccion FROM CONTROL_CALIDAD WHERE CONTROL_CALIDAD.COD_Vehiculo_Inspeccion = ef.COD_Identificacion_Vehicular LIMIT 1)
WHERE ef.Prueba_Realizada IS NULL;



