

DROP DATABASE IF EXISTS licencias_db;
CREATE DATABASE licencias_db CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci;
USE licencias_db;

SET FOREIGN_KEY_CHECKS = 0;

-- ========================================================================================
-- PARTE 1: TABLAS
-- ========================================================================================
CREATE TABLE usuario (
  id_usuario        INT AUTO_INCREMENT PRIMARY KEY,
  dni               CHAR(8)      NOT NULL UNIQUE,
  nombres           VARCHAR(100) NOT NULL,
  apellidos         VARCHAR(100) NOT NULL,
  correo            VARCHAR(100) NOT NULL UNIQUE,
  password          VARCHAR(100) NOT NULL,
  telefono          VARCHAR(15)  NULL,
  rol               VARCHAR(20)  NOT NULL,
  disponible        BOOLEAN      NOT NULL DEFAULT TRUE,
  ultima_asignacion DATETIME     NULL,
  activo            BOOLEAN      NOT NULL DEFAULT TRUE,
  CONSTRAINT chk_usuario_rol
    CHECK (rol IN ('SOLICITANTE','REVISOR','TECNICO','SUBGERENTE','ADMIN'))
);

CREATE TABLE giro (
  id_giro       INT AUTO_INCREMENT PRIMARY KEY,
  codigo_ciiu   VARCHAR(10)  NOT NULL UNIQUE,
  nombre        VARCHAR(150) NOT NULL,
  nivel_riesgo  VARCHAR(10)  NOT NULL,
  activo        BOOLEAN      NOT NULL DEFAULT TRUE,
  CONSTRAINT chk_giro_riesgo
    CHECK (nivel_riesgo IN ('BAJO','MEDIO','ALTO','MUY_ALTO'))
);

CREATE TABLE zona (
  id_zona      INT AUTO_INCREMENT PRIMARY KEY,
  codigo       VARCHAR(10)  NOT NULL UNIQUE,
  nombre       VARCHAR(100) NOT NULL,
  descripcion  VARCHAR(255) NULL,
  activo       BOOLEAN      NOT NULL DEFAULT TRUE,
  poligono     POLYGON SRID 4326 NULL
);

CREATE TABLE giro_zona (
  id_giro INT NOT NULL,
  id_zona INT NOT NULL,
  PRIMARY KEY (id_giro, id_zona),
  FOREIGN KEY (id_giro) REFERENCES giro(id_giro),
  FOREIGN KEY (id_zona) REFERENCES zona(id_zona)
);

CREATE TABLE feriado (
  fecha        DATE         PRIMARY KEY,
  descripcion  VARCHAR(100) NOT NULL
);

CREATE TABLE persona_reniec (
  dni               CHAR(8)      PRIMARY KEY,
  nombres           VARCHAR(100) NOT NULL,
  apellidos         VARCHAR(100) NOT NULL,
  fecha_nacimiento  DATE         NOT NULL
);

CREATE TABLE establecimiento (
  id_establecimiento INT AUTO_INCREMENT PRIMARY KEY,
  via_tipo    VARCHAR(10)   NOT NULL,
  via_nombre  VARCHAR(100)  NOT NULL,
  numero      VARCHAR(10)   NOT NULL,
  interior    VARCHAR(20)   NOT NULL DEFAULT '',
  referencia  VARCHAR(255)  NULL,
  area_m2     DECIMAL(8,2)  NOT NULL,
  latitud     DECIMAL(10,7) NULL,
  longitud    DECIMAL(10,7) NULL,
  id_zona     INT           NOT NULL,
  FOREIGN KEY (id_zona) REFERENCES zona(id_zona),
  CONSTRAINT uk_establecimiento_direccion
    UNIQUE (via_tipo, via_nombre, numero, interior),
  CONSTRAINT chk_via_tipo
    CHECK (via_tipo IN ('AV','JR','CALLE','PSJE')),
  CONSTRAINT chk_area_maxima
    CHECK (area_m2 > 0 AND area_m2 <= 100)
);

CREATE TABLE expediente (
  id_expediente          INT AUTO_INCREMENT PRIMARY KEY,
  numero                 VARCHAR(15)  NULL UNIQUE,
  id_solicitante         INT          NOT NULL,
  id_establecimiento     INT          NOT NULL,
  id_giro                INT          NOT NULL,
  modalidad              VARCHAR(15)  NOT NULL DEFAULT 'INDETERMINADA',
  fecha_fin_vigencia     DATE         NULL,
  tipo_persona           VARCHAR(10)  NOT NULL DEFAULT 'NATURAL',
  nombre_comercial       VARCHAR(150) NOT NULL,
  actividad              VARCHAR(255) NULL,
  autorizacion_sectorial VARCHAR(30)  NULL,
  ruc                    CHAR(11)     NULL,
  razon_social           VARCHAR(150) NULL,
  estado                 VARCHAR(25)  NOT NULL DEFAULT 'BORRADOR',
  fecha_registro         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  fecha_envio            DATETIME     NULL,
  fecha_limite           DATE         NULL,
  id_revisor             INT          NULL,
  id_tecnico_asignado    INT          NULL,
  fecha_asignacion       DATETIME     NULL,
  establecimiento_activo INT GENERATED ALWAYS AS (
    CASE WHEN estado IN ('BORRADOR','PAGADO_SIN_ENVIO','PENDIENTE_REVISION',
                         'VERIFICADO','OBSERVADO','EN_EVALUACION')
         THEN id_establecimiento END) STORED,
  FOREIGN KEY (id_solicitante)      REFERENCES usuario(id_usuario),
  FOREIGN KEY (id_establecimiento)  REFERENCES establecimiento(id_establecimiento),
  FOREIGN KEY (id_giro)             REFERENCES giro(id_giro),
  FOREIGN KEY (id_revisor)          REFERENCES usuario(id_usuario),
  FOREIGN KEY (id_tecnico_asignado) REFERENCES usuario(id_usuario),
  CONSTRAINT uk_un_expediente_activo UNIQUE (establecimiento_activo),
  CONSTRAINT chk_modalidad    CHECK (modalidad IN ('INDETERMINADA','TEMPORAL')),
  CONSTRAINT chk_tipo_persona CHECK (tipo_persona IN ('NATURAL','JURIDICA')),
  CONSTRAINT chk_expediente_estado CHECK (estado IN
    ('BORRADOR','PAGADO_SIN_ENVIO','PENDIENTE_REVISION','VERIFICADO','OBSERVADO',
     'EN_EVALUACION','APROBADO','DENEGADO','IMPROCEDENTE'))
);

CREATE TABLE representante (
  id_representante INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente    INT          NOT NULL UNIQUE,
  dni              CHAR(8)      NOT NULL,
  nombres          VARCHAR(100) NOT NULL,
  apellidos        VARCHAR(100) NOT NULL,
  tipo_poder       VARCHAR(25)  NOT NULL,
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente),
  CONSTRAINT chk_tipo_poder CHECK (tipo_poder IN ('CARTA_PODER_LEGALIZADA','VIGENCIA_PODER'))
);

CREATE TABLE documento_adjunto (
  id_documento    INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente   INT          NOT NULL,
  tipo            VARCHAR(30)  NOT NULL,
  nombre_archivo  VARCHAR(255) NOT NULL,
  ruta            VARCHAR(500) NOT NULL,
  fecha_subida    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente),
  CONSTRAINT chk_documento_tipo CHECK (tipo IN
    ('COPIA_DNI_CE','CARTA_PODER_LEGALIZADA','VIGENCIA_PODER','PLANO','OTRO'))
);

CREATE TABLE condicion_seguridad (
  id_condicion  INT AUTO_INCREMENT PRIMARY KEY,
  grupo         VARCHAR(60)  NOT NULL,
  descripcion   VARCHAR(255) NOT NULL,
  activo        BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE declaracion_jurada (
  id_declaracion   INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente    INT          NOT NULL UNIQUE,
  aforo            INT          NULL,
  antiguedad_anios INT          NULL,
  area_techada_m2  DECIMAL(8,2) NULL,
  acepta_dj        BOOLEAN      NOT NULL DEFAULT FALSE,
  fecha            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente)
);

CREATE TABLE respuesta_condicion (
  id_declaracion INT     NOT NULL,
  id_condicion   INT     NOT NULL,
  cumple         BOOLEAN NOT NULL,
  PRIMARY KEY (id_declaracion, id_condicion),
  FOREIGN KEY (id_declaracion) REFERENCES declaracion_jurada(id_declaracion),
  FOREIGN KEY (id_condicion)   REFERENCES condicion_seguridad(id_condicion)
);

CREATE TABLE pago (
  id_pago              INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente        INT           NOT NULL,
  codigo_orden         VARCHAR(20)   NULL UNIQUE,
  monto                DECIMAL(10,2) NOT NULL,
  medio                VARCHAR(15)   NOT NULL DEFAULT 'TARJETA',
  estado               VARCHAR(15)   NOT NULL DEFAULT 'PENDIENTE',
  referencia_pasarela  VARCHAR(100)  NULL,
  fecha                DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  numero_recibo        VARCHAR(20)   NULL UNIQUE,
  fecha_confirmacion   DATETIME      NULL,
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente),
  CONSTRAINT chk_pago_medio  CHECK (medio IN ('TARJETA','BILLETERA','CAJA')),
  CONSTRAINT chk_pago_estado CHECK (estado IN ('PENDIENTE','APROBADO','RECHAZADO'))
);

CREATE TABLE observacion (
  id_observacion  INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente   INT          NOT NULL,
  id_usuario      INT          NOT NULL,
  etapa           VARCHAR(15)  NOT NULL,
  numero_oficio   VARCHAR(20)  NOT NULL UNIQUE,
  descripcion     TEXT         NOT NULL,
  fecha           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  subsanada       BOOLEAN      NOT NULL DEFAULT FALSE,
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente),
  FOREIGN KEY (id_usuario)    REFERENCES usuario(id_usuario),
  CONSTRAINT chk_observacion_etapa CHECK (etapa IN ('REVISION','EVALUACION'))
);

CREATE TABLE historial_asignacion (
  id_historial     INT AUTO_INCREMENT PRIMARY KEY,
  id_expediente    INT          NOT NULL,
  id_tecnico       INT          NOT NULL,
  id_asignado_por  INT          NOT NULL,
  tipo             VARCHAR(10)  NOT NULL,
  motivo           VARCHAR(255) NULL,
  fecha            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_expediente)   REFERENCES expediente(id_expediente),
  FOREIGN KEY (id_tecnico)      REFERENCES usuario(id_usuario),
  FOREIGN KEY (id_asignado_por) REFERENCES usuario(id_usuario),
  CONSTRAINT chk_asignacion_tipo CHECK (tipo IN ('AUTOMATICA','MANUAL'))
);

CREATE TABLE licencia (
  id_licencia    INT AUTO_INCREMENT PRIMARY KEY,
  numero         VARCHAR(15) NOT NULL UNIQUE,
  id_expediente  INT         NOT NULL UNIQUE,
  id_firmante    INT         NOT NULL,
  fecha_emision  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado         VARCHAR(10) NOT NULL DEFAULT 'VIGENTE',
  FOREIGN KEY (id_expediente) REFERENCES expediente(id_expediente),
  FOREIGN KEY (id_firmante)   REFERENCES usuario(id_usuario),
  CONSTRAINT chk_licencia_estado CHECK (estado IN ('VIGENTE','REVOCADA'))
);

-- ========================================================================================
-- PARTE 2: CATALOGOS
-- ========================================================================================
-- Usuarios de prueba (clave 123456):
--  1 admin@muni.pe ADMIN | 2 revisor@muni.pe REVISOR | 3 tecnico1@muni.pe TECNICO
--  4 tecnico2@muni.pe TECNICO | 5 subgerente@muni.pe SUBGERENTE
--  6 juan.perez@correo.com SOLICITANTE | 7 maria.lopez@correo.com SOLICITANTE
--  8 pedro.salas@correo.com SOLICITANTE (clave propia)

INSERT INTO usuario (id_usuario, dni, nombres, apellidos, correo, password, telefono, rol, disponible, ultima_asignacion, activo) VALUES
(1,'10000001','Admin','Sistema','admin@muni.pe','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'ADMIN',1,NULL,1),
(2,'10000002','Rosa','Quispe','revisor@muni.pe','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'REVISOR',1,NULL,1),
(3,'10000003','Carlos','Ruiz','tecnico1@muni.pe','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'TECNICO',1,NULL,1),
(4,'10000004','Lucia','Torres','tecnico2@muni.pe','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'TECNICO',1,NULL,1),
(5,'10000005','Jorge','Mendoza','subgerente@muni.pe','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'SUBGERENTE',1,NULL,1),
(6,'10000006','Juan','Perez','juan.perez@correo.com','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'SOLICITANTE',1,NULL,1),
(7,'20000001','Maria','Lopez','maria.lopez@correo.com','$2a$10$3XJU4U/vAiF1lg0hUbSTHeocBOch0Nik4XvqpDSquei4VFj/ERjXO',NULL,'SOLICITANTE',1,NULL,1),
(8,'20000002','Pedro','Salas Rios','pedro.salas@correo.com','$2a$10$UMAMihYmBUNRAvKWIoD47OT9pb3L5SE17nN2dhY1DzUsRV/RbUi3y','991804547','SOLICITANTE',1,NULL,1);

INSERT INTO zona (id_zona, codigo, nombre, descripcion, activo) VALUES
(1,'RDM','Residencial de Densidad Media','Vivienda con comercio local permitido',1),
(2,'CV','Comercio Vecinal','Comercio diario de pequena escala',1),
(3,'CZ','Comercio Zonal','Comercio de mayor escala',1),
(4,'I1','Industria Elemental','Talleres y actividades complementarias',1),
(5,'ZRP','Zona de Recreacion Publica','Parques y areas verdes',1),
(6,'E1','Educacion Basica','Colegios',1);

INSERT INTO giro (id_giro, codigo_ciiu, nombre, nivel_riesgo, activo) VALUES
(1,'4711','Bodega','BAJO',1),
(2,'5610','Restaurante','MEDIO',1),
(3,'9602','Peluqueria','BAJO',1),
(4,'4520','Taller mecanico','ALTO',1);

-- Indice de Usos: bodega en RDM, CV, CZ; restaurante en CV, CZ; peluqueria en RDM, CV, CZ; taller en CZ, I1
INSERT INTO giro_zona (id_giro, id_zona) VALUES
(1,1),(3,1),(1,2),(2,2),(3,2),(1,3),(2,3),(3,3),(4,3),(4,4);

INSERT INTO feriado (fecha, descripcion) VALUES
('2026-10-08','Combate de Angamos'),
('2026-11-01','Todos los Santos'),
('2026-12-08','Inmaculada Concepcion'),
('2026-12-09','Batalla de Ayacucho'),
('2026-12-25','Navidad');

INSERT INTO persona_reniec (dni, nombres, apellidos, fecha_nacimiento) VALUES
('10000006','Juan','Perez Gomez','1990-05-14'),
('20000001','Maria','Lopez Diaz','1985-11-02'),
('20000002','Pedro','Salas Rios','1978-03-27'),
('30000001','Ana','Torres Vega','1992-04-10'),
('30000002','Luis','Ramos Cruz','1988-09-23'),
('30000003','Rosa','Diaz Paredes','1995-01-15'),
('30000004','Mario','Vega Soto','1990-07-30'),
('30000005','Elena','Rojas Pino','1985-12-05');

-- Condiciones 1 a 8: version anterior (inactivas). 9 a 24: Formulario 2 vigente.
INSERT INTO condicion_seguridad (id_condicion, grupo, descripcion, activo) VALUES
(1,'Condiciones basicas','El establecimiento no se encuentra en proceso de construccion',0),
(2,'Condiciones basicas','Cuenta con servicios de agua, electricidad y servicios esenciales instalados',0),
(3,'Condiciones basicas','Cuenta con mobiliario basico e instalado para la actividad',0),
(4,'Condiciones basicas','Los equipos o artefactos estan instalados en sus lugares de uso habitual',0),
(5,'Medios de evacuacion','Los medios de evacuacion tienen ancho adecuado',0),
(6,'Medios de evacuacion','Pasadizos, escaleras, accesos y salidas libres de obstaculos',0),
(7,'Medios de evacuacion','Cuenta con senalizacion de seguridad y luces de emergencia operativas',0),
(8,'Medios de evacuacion','Las puertas de evacuacion abren en el sentido del flujo',0),
(9,'1.0 Arquitectura','El ingreso/salida del local tiene un ancho libre minimo de 0.90 m, la puerta no abre directamente sobre un desnivel y las vias de evacuacion estan libres de obstaculos, vidrios o espejos.',1),
(10,'2.0 Estructuras','El local no presenta severo deterioro en paredes, columnas, techos y vigas.',1),
(11,'2.0 Estructuras','El falso techo esta fijo y no es de material inflamable.',1),
(12,'3.0 Instalaciones electricas','El tablero electrico es de material no combustible (metal o resina), tiene interruptores termomagneticos identificados y no utiliza llaves de cuchilla.',1),
(13,'3.0 Instalaciones electricas','El tablero electrico tiene interruptores diferenciales (para instalaciones nuevas a partir del 1 de julio del 2006).',1),
(14,'3.0 Instalaciones electricas','No se utiliza cable mellizo en instalaciones fijas. El cableado esta protegido con canaletas o tubos de PVC y las cajas de paso tienen tapa.',1),
(15,'3.0 Instalaciones electricas','Los tomacorrientes tienen conexion a tierra en banos, cocina y para equipos con enchufe de tres espigas, estan en buen estado y no se utilizan adaptadores multiples.',1),
(16,'3.0 Instalaciones electricas','Los equipos de alumbrado no presentan conexiones expuestas. Si cuenta con luces de emergencia, estas estan operativas.',1),
(17,'3.0 Instalaciones electricas','Tiene pozo de puesta a tierra y certificado de medicion de la resistencia (menor o igual a 25 ohm).',1),
(18,'3.0 Instalaciones electricas','Los anuncios publicitarios con energia electrica tienen cableado adecuado y conexion a tierra.',1),
(19,'4.0 Seguridad y proteccion contra incendio','El local cuenta con senales de seguridad (salidas, riesgo electrico y extintores).',1),
(20,'4.0 Seguridad y proteccion contra incendio','Cuenta con al menos un extintor de polvo quimico seco de 6 Kg o uno por cada 25 m2 de area, operativos y con carga vigente.',1),
(21,'4.0 Seguridad y proteccion contra incendio','Los materiales o productos estan almacenados de forma segura (sin riesgo de caida) y sin obstruir las vias de evacuacion.',1),
(22,'4.0 Seguridad y proteccion contra incendio','Las instalaciones de gas (GLP) con balones mayores a 25 Kg tienen tuberias de cobre y estan alejadas de interruptores y tomacorrientes; los balones estan en lugares ventilados y lejos de fuentes de calor.',1),
(23,'4.0 Seguridad y proteccion contra incendio','Las campanas y ductos de extraccion de humo (chimeneas) estan libres de grasa.',1),
(24,'5.0 Almacenamiento (MAPRO)','La capacidad de almacenamiento no es mayor al 30 % del area total del local.',1);

-- ========================================================================================
-- PARTE 3: EXPEDIENTES DE PRUEBA
-- ========================================================================================
INSERT INTO establecimiento (id_establecimiento, via_tipo, via_nombre, numero, interior, referencia, area_m2, latitud, longitud, id_zona) VALUES
(1,'AV','Tupac Amaru','1250','','Frente al mercado',45.50,NULL,NULL,3),
(2,'AV','Los Alisos','310','',NULL,80.00,NULL,NULL,3),
(3,'JR','Las Anonas','145','','Cerca al parque',30.00,NULL,NULL,1),
(4,'CALLE','Las Tunas','220','A',NULL,60.00,NULL,NULL,2),
(5,'AV','Las Almendras','505','',NULL,95.00,NULL,NULL,3),
(6,'PSJE','Los Membrillos','12','',NULL,25.00,NULL,NULL,1),
(7,'AV','Carlos Izaguirre','890','2','Segundo piso',70.00,NULL,NULL,2),
(8,'AV','Prueba','100','','',40.00,-11.9856100,-77.0617800,3),
(9,'AV','Prueba','200','','',40.00,-11.9853510,-77.0609920,3),
(10,'AV','Prueba','300','','',40.00,-11.9845960,-77.0603050,1),
(11,'AV','Prueba','210','','',40.00,-11.9844740,-77.0603690,1),
(12,'AV','Prueba','400','','',40.00,-11.9857750,-77.0623860,3),
(13,'AV','Prueba 4','120','','',40.00,-11.9857860,-77.0621290,3),
(14,'AV','Prueba','500','','',40.00,-11.9856710,-77.0618930,3),
(15,'AV','Prueba','600','','',40.00,-11.9856230,-77.0614530,3),
(16,'AV','Prueba D','124','','',40.00,-11.9857120,-77.0621820,3),
(17,'AV','Prueba','1254','','',40.00,-11.9857960,-77.0619360,3),
(18,'AV','Tupac Amaru','100','','',40.00,-11.9858490,-77.0623860,3),
(19,'AV','Pruebados','300','','',40.00,-11.9856540,-77.0621290,3),
(20,'JR','Prueba 4','145','','',40.00,-11.9855180,-77.0618820,3),
(21,'JR','Prueba2','78','','',40.00,-11.9854810,-77.0610450,3);

INSERT INTO expediente
 (id_expediente, numero, id_solicitante, id_establecimiento, id_giro, modalidad, fecha_fin_vigencia, tipo_persona,
  nombre_comercial, actividad, autorizacion_sectorial, ruc, razon_social, estado, fecha_registro, fecha_envio,
  fecha_limite, id_revisor, id_tecnico_asignado, fecha_asignacion) VALUES
(1,NULL,6,1,2,'INDETERMINADA',NULL,'NATURAL','Sabor Norteno','Venta de comida',NULL,NULL,NULL,'BORRADOR','2026-10-15 10:00:00',NULL,NULL,NULL,NULL,NULL),
(2,'2026-000101',6,2,1,'INDETERMINADA',NULL,'NATURAL','Bodega Don Juan','Venta de abarrotes',NULL,NULL,NULL,'PENDIENTE_REVISION','2026-10-14 09:00:00','2026-10-14 09:30:00','2026-11-04',NULL,NULL,NULL),
(3,'2026-000098',7,3,3,'INDETERMINADA',NULL,'NATURAL','Peluqueria Maria','Corte y peinado',NULL,NULL,NULL,'PENDIENTE_REVISION','2026-10-05 11:00:00','2026-10-05 11:20:00','2026-10-26',NULL,NULL,NULL),
(4,'2026-000090',7,4,1,'INDETERMINADA',NULL,'NATURAL','Minimarket Lopez','Venta de abarrotes',NULL,NULL,NULL,'PENDIENTE_REVISION','2026-09-29 08:00:00','2026-09-29 08:15:00','2026-10-20',NULL,NULL,NULL),
(5,'2026-000095',6,5,2,'INDETERMINADA',NULL,'NATURAL','Cevicheria El Puerto','Venta de comida',NULL,NULL,NULL,'OBSERVADO','2026-10-01 10:00:00','2026-10-01 10:10:00','2026-10-22',2,NULL,NULL),
(6,'2026-000093',7,6,3,'INDETERMINADA',NULL,'NATURAL','Estilos Pasaje','Corte y peinado',NULL,NULL,NULL,'EN_EVALUACION','2026-09-30 15:00:00','2026-09-30 15:05:00','2026-10-21',2,3,'2026-10-06 09:00:00'),
(7,'2026-000080',6,7,1,'INDETERMINADA',NULL,'NATURAL','Bodega Izaguirre','Venta de abarrotes',NULL,NULL,NULL,'APROBADO','2026-09-15 09:00:00','2026-09-15 09:10:00','2026-10-06',2,4,'2026-09-18 10:00:00'),
(8,'2026-000102',6,8,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 01:54:26','2026-10-19 01:55:49','2026-11-09',NULL,NULL,NULL),
(9,'2026-000103',6,9,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba 2','','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 02:51:50','2026-10-19 02:53:21','2026-11-09',NULL,NULL,NULL),
(10,NULL,6,10,3,'INDETERMINADA',NULL,'NATURAL','Prueba Zonificacion','','',NULL,NULL,'BORRADOR','2026-10-19 03:23:57',NULL,NULL,NULL,NULL,NULL),
(11,NULL,6,11,1,'INDETERMINADA',NULL,'NATURAL','Prueba Zonificacion','','',NULL,NULL,'BORRADOR','2026-10-19 03:27:15',NULL,NULL,NULL,NULL,NULL),
(12,NULL,6,12,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba 3','','',NULL,NULL,'BORRADOR','2026-10-19 04:00:40',NULL,NULL,NULL,NULL,NULL),
(13,'2026-000104',6,13,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 04:08:37','2026-10-19 04:09:29','2026-11-09',NULL,NULL,NULL),
(14,'2026-000105',6,14,1,'INDETERMINADA',NULL,'NATURAL','Bodega Representante','Venta de abarrotes','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 04:19:17','2026-10-19 04:20:44','2026-11-09',NULL,NULL,NULL),
(15,'2026-000106',6,15,3,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 04:23:15','2026-10-19 04:23:39','2026-11-09',NULL,NULL,NULL),
(16,'2026-000107',6,16,1,'INDETERMINADA',NULL,'NATURAL','Bodega','','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 05:44:43','2026-10-19 05:44:58','2026-11-09',NULL,NULL,NULL),
(17,NULL,6,17,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','','',NULL,NULL,'BORRADOR','2026-10-19 20:36:53',NULL,NULL,NULL,NULL,NULL),
(18,'2026-000108',6,18,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','Venta de abarrotes','',NULL,NULL,'PENDIENTE_REVISION','2026-10-19 23:40:41','2026-10-19 23:41:29','2026-11-09',NULL,NULL,NULL),
(19,'2026-000109',8,19,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','Venta de abarrotes','',NULL,NULL,'PENDIENTE_REVISION','2026-10-20 00:26:47','2026-10-20 00:27:04','2026-11-10',NULL,NULL,NULL),
(20,'2026-000110',6,20,1,'INDETERMINADA',NULL,'NATURAL','Bodega Prueba','Venta de abarrotes','',NULL,NULL,'PENDIENTE_REVISION','2026-10-20 12:52:44','2026-10-20 12:54:48','2026-11-10',NULL,NULL,NULL),
(21,'2026-000111',6,21,1,'INDETERMINADA',NULL,'NATURAL','Bodega a','Venta de abarrotes','',NULL,NULL,'PENDIENTE_REVISION','2026-10-20 18:11:36','2026-10-20 18:12:00','2026-11-10',NULL,NULL,NULL);

INSERT INTO representante (id_representante, id_expediente, dni, nombres, apellidos, tipo_poder) VALUES
(1,3,'20000002','Pedro','Salas Rios','CARTA_PODER_LEGALIZADA'),
(2,14,'12345678','Carlos','Ramos','CARTA_PODER_LEGALIZADA');

INSERT INTO documento_adjunto (id_documento, id_expediente, tipo, nombre_archivo, ruta, fecha_subida) VALUES
(1,3,'CARTA_PODER_LEGALIZADA','carta_poder.pdf','uploads/2026-000098/carta_poder.pdf','2026-10-05 11:10:00'),
(2,13,'COPIA_DNI_CE','WhatsApp Image 2026-10-17 at 5.08.33 PM.jpeg','expediente-13/COPIA_DNI_CE-067c5c68-1dd3-4ad8-bb03-5ca1df1069df.jpeg','2026-10-19 04:08:47'),
(3,14,'COPIA_DNI_CE','WhatsApp Image 2026-10-17 at 5.08.33 PM.jpeg','expediente-14/COPIA_DNI_CE-45ec9ca5-baf4-443e-a82d-8c4508bedd62.jpeg','2026-10-19 04:19:38'),
(4,14,'CARTA_PODER_LEGALIZADA','WhatsApp Image 2026-10-17 at 5.08.33.jpeg','expediente-14/CARTA_PODER_LEGALIZADA-cf10f69f-96e7-45a0-82a2-307372a7fe06.jpeg','2026-10-19 04:20:40'),
(5,15,'COPIA_DNI_CE','WhatsApp Image 2026-10-17 at 5.08.33 PM.jpeg','expediente-15/COPIA_DNI_CE-16633795-df67-4abd-92df-4314f61446bf.jpeg','2026-10-19 04:23:35'),
(6,16,'COPIA_DNI_CE','WhatsApp Image 2026-10-17 at 5.08.33 PM.jpeg','expediente-16/COPIA_DNI_CE-787a53b3-5815-4608-9974-b8b10dc70a09.jpeg','2026-10-19 05:44:54'),
(7,18,'COPIA_DNI_CE','logo_dni.png','expediente-18/COPIA_DNI_CE-e203a5b1-25d5-4c15-8ca6-012d4549f916.png','2026-10-19 23:41:23'),
(8,19,'COPIA_DNI_CE','logo_dni.png','expediente-19/COPIA_DNI_CE-61dda024-9af9-4a5f-ab0b-d5f3765c96fe.png','2026-10-20 00:26:57'),
(9,20,'CARTA_PODER_LEGALIZADA','logo_dni.png','expediente-20/CARTA_PODER_LEGALIZADA-40e1a7c6-91a8-48af-b540-3f4569fa13b7.png','2026-10-20 12:53:26'),
(10,20,'COPIA_DNI_CE','logo_dni.png','expediente-20/COPIA_DNI_CE-5c61d828-7fbc-4804-ae65-6521894fc9aa.png','2026-10-20 12:54:44'),
(11,21,'COPIA_DNI_CE','logo_dni.png','expediente-21/COPIA_DNI_CE-e767785e-6505-4e6e-9beb-f8da7169d0bc.png','2026-10-20 18:11:53');

INSERT INTO declaracion_jurada (id_declaracion, id_expediente, aforo, antiguedad_anios, area_techada_m2, acepta_dj, fecha) VALUES
(1,2,15,10,80.00,1,'2026-10-14 09:20:00'),
(2,8,15,10,39.94,1,'2026-10-19 01:54:26'),
(3,9,15,10,40.00,1,'2026-10-19 02:51:50'),
(4,10,15,10,40.00,1,'2026-10-19 03:23:57'),
(5,11,15,10,40.00,1,'2026-10-19 03:27:15'),
(6,12,15,10,40.00,1,'2026-10-19 04:00:40'),
(7,13,15,10,40.00,1,'2026-10-19 04:08:37'),
(8,14,15,10,40.00,1,'2026-10-19 04:19:17'),
(9,15,15,10,40.00,1,'2026-10-19 04:23:15'),
(10,16,15,10,40.00,1,'2026-10-19 05:44:43'),
(11,17,15,10,40.00,1,'2026-10-19 20:36:53'),
(12,18,15,10,40.00,1,'2026-10-19 23:40:41'),
(13,19,15,10,40.00,1,'2026-10-20 00:26:47'),
(14,20,15,10,40.00,1,'2026-10-20 12:52:44'),
(15,21,15,10,40.00,1,'2026-10-20 18:11:36');

INSERT INTO respuesta_condicion (id_declaracion, id_condicion, cumple) VALUES
(1,1,1),(1,2,1),(1,3,1),(1,4,1),(1,5,1),(1,6,1),(1,7,1),(1,8,0),
(2,1,1),(2,2,1),(2,3,1),(2,4,1),(2,5,1),(2,6,1),(2,7,1),(2,8,0),
(3,1,1),(3,2,1),(3,3,1),(3,4,1),(3,5,1),(3,6,1),(3,7,1),(3,8,0),
(4,1,1),(4,2,1),(4,3,1),(4,4,1),(4,5,1),(4,6,1),(4,7,1),(4,8,0),
(5,1,1),(5,2,1),(5,3,1),(5,4,1),(5,5,1),(5,6,1),(5,7,1),(5,8,0),
(6,1,1),(6,2,1),(6,3,1),(6,4,1),(6,5,1),(6,6,1),(6,7,1),(6,8,0),
(7,1,1),(7,2,1),(7,3,1),(7,4,1),(7,5,1),(7,6,1),(7,7,1),(7,8,0),
(8,1,1),(8,2,1),(8,3,1),(8,4,1),(8,5,1),(8,6,1),(8,7,1),(8,8,0),
(9,1,1),(9,2,1),(9,3,1),(9,4,1),(9,5,1),(9,6,1),(9,7,1),(9,8,0),
(10,9,1),(10,10,1),(10,11,1),(10,12,1),(10,13,1),(10,14,1),(10,15,1),(10,16,1),
(10,17,1),(10,18,1),(10,19,1),(10,20,1),(10,21,1),(10,22,1),(10,23,1),(10,24,1),
(11,9,1),(11,10,1),(11,11,1),(11,12,1),(11,13,1),(11,14,1),(11,15,1),(11,16,1),
(11,17,1),(11,18,1),(11,19,1),(11,20,1),(11,21,1),(11,22,1),(11,23,1),(11,24,1),
(12,9,1),(12,10,1),(12,11,1),(12,12,1),(12,13,1),(12,14,1),(12,15,1),(12,16,1),
(12,17,1),(12,18,1),(12,19,1),(12,20,1),(12,21,1),(12,22,1),(12,23,1),(12,24,1),
(13,9,1),(13,10,1),(13,11,1),(13,12,1),(13,13,1),(13,14,1),(13,15,1),(13,16,1),
(13,17,1),(13,18,1),(13,19,1),(13,20,1),(13,21,1),(13,22,1),(13,23,1),(13,24,1),
(14,9,1),(14,10,1),(14,11,1),(14,12,1),(14,13,1),(14,14,1),(14,15,1),(14,16,1),
(14,17,0),(14,18,1),(14,19,1),(14,20,1),(14,21,1),(14,22,1),(14,23,1),(14,24,1),
(15,9,1),(15,10,1),(15,11,1),(15,12,1),(15,13,1),(15,14,1),(15,15,1),(15,16,1),
(15,17,1),(15,18,1),(15,19,1),(15,20,1),(15,21,1),(15,22,1),(15,23,1),(15,24,1);

INSERT INTO pago (id_pago, id_expediente, codigo_orden, monto, medio, estado, referencia_pasarela, fecha, numero_recibo, fecha_confirmacion) VALUES
(1,2,'ORD-2026-0101',120.50,'TARJETA','APROBADO',NULL,'2026-10-14 09:25:00','REC-2026-0101','2026-10-14 09:25:00'),
(2,3,'ORD-2026-0098',120.50,'BILLETERA','APROBADO',NULL,'2026-10-05 11:15:00','REC-2026-0098','2026-10-05 11:15:00'),
(3,7,'ORD-2026-0080',120.50,'CAJA','APROBADO',NULL,'2026-09-15 09:05:00','REC-2026-0080','2026-09-15 09:05:00'),
(4,8,'ORD-2026-0008',120.50,'BILLETERA','APROBADO','SIMULADO','2026-10-19 01:55:11','REC-2026-0008','2026-10-19 01:55:11'),
(5,9,'ORD-2026-0009',120.50,'BILLETERA','APROBADO','SIMULADO','2026-10-19 02:53:12','REC-2026-0009','2026-10-19 02:53:12'),
(6,13,'ORD-2026-0013',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-19 04:09:21','REC-2026-0013','2026-10-19 04:09:21'),
(7,14,'ORD-2026-0014',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-19 04:19:47','REC-2026-0014','2026-10-19 04:19:47'),
(8,15,'ORD-2026-0015',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-19 04:23:25','REC-2026-0015','2026-10-19 04:23:25'),
(9,16,'ORD-2026-0016',120.50,'BILLETERA','APROBADO','SIMULADO','2026-10-19 05:44:56','REC-2026-0016','2026-10-19 05:44:56'),
(10,18,'ORD-2026-0018',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-19 23:41:26','REC-2026-0018','2026-10-19 23:41:26'),
(11,19,'ORD-2026-0019',120.50,'BILLETERA','APROBADO','SIMULADO','2026-10-20 00:27:02','REC-2026-0019','2026-10-20 00:27:02'),
(12,20,'ORD-2026-0020',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-20 12:53:52','REC-2026-0020','2026-10-20 12:53:52'),
(13,21,'ORD-2026-0021',120.50,'TARJETA','APROBADO','SIMULADO','2026-10-20 18:11:56','REC-2026-0021','2026-10-20 18:11:56');

INSERT INTO observacion (id_observacion, id_expediente, id_usuario, etapa, numero_oficio, descripcion, fecha, subsanada) VALUES
(1,5,2,'REVISION','OF-2026-0001','La copia del DNI adjunta no es legible. Adjuntar nuevamente.','2026-10-03 16:00:00',0);

INSERT INTO historial_asignacion (id_historial, id_expediente, id_tecnico, id_asignado_por, tipo, motivo, fecha) VALUES
(1,6,3,2,'AUTOMATICA',NULL,'2026-10-06 09:00:00'),
(2,7,4,2,'AUTOMATICA',NULL,'2026-09-18 10:00:00');

INSERT INTO licencia (id_licencia, numero, id_expediente, id_firmante, fecha_emision, estado) VALUES
(1,'LIC-2026-0001',7,5,'2026-10-02 12:00:00','VIGENTE');

-- ========================================================================================
-- PARTE 4: POLIGONOS DEL SIG (GeoJSON, sin datos binarios)
-- ========================================================================================
UPDATE zona SET poligono = ST_GeomFromGeoJSON('{"type":"Polygon","coordinates":[[
  [-77.0605601,-11.9842799],[-77.0604857,-11.9847402],[-77.0590323,-11.9845487],
  [-77.0591334,-11.9840759],[-77.0593063,-11.9841055],[-77.0605601,-11.9842799]]]}')
WHERE codigo = 'RDM';

UPDATE zona SET poligono = ST_GeomFromGeoJSON('{"type":"Polygon","coordinates":[[
  [-77.062704,-11.985579],[-77.0626294,-11.9860009],[-77.060843,-11.9857218],
  [-77.0609134,-11.9852995],[-77.0618085,-11.9854426],[-77.062704,-11.985579]]]}')
WHERE codigo = 'CZ';

UPDATE zona SET poligono = ST_GeomFromGeoJSON('{"type":"Polygon","coordinates":[[
  [-77.0627104,-11.9855344],[-77.0612529,-11.9852987],[-77.0613179,-11.9848653],
  [-77.060997,-11.9848316],[-77.0611152,-11.9841215],[-77.0628743,-11.9843945],
  [-77.0627924,-11.9849288],[-77.0627104,-11.9855344]]]}')
WHERE codigo = 'ZRP';

UPDATE zona SET poligono = ST_GeomFromGeoJSON('{"type":"Polygon","coordinates":[[
  [-77.0626198,-11.9838406],[-77.0612001,-11.9836128],[-77.0611162,-11.9841215],
  [-77.0625405,-11.9843419],[-77.0626198,-11.9838406]]]}')
WHERE codigo = 'E1';

SET FOREIGN_KEY_CHECKS = 1;

-- ========================================================================================
-- COMPROBACION (debe devolver ZRP para el punto del parque)
-- ========================================================================================
SELECT codigo, nombre FROM zona
WHERE ST_Contains(poligono,
      ST_GeomFromText('POINT(-77.0620 -11.9848)', 4326, 'axis-order=long-lat'));
      
      
-- CODIGO EXTRA PARA EL FUNCIONAMIENTO DE JASPER --
      INSERT IGNORE INTO licencias_db.observacion
  (id_expediente, id_usuario, etapa, numero_oficio, descripcion)
VALUES
  (6, 2, 'REVISION', 'OF-2026-0003', 'Observación de prueba para el técnico.');
  
  SELECT id_observacion, id_expediente, numero_oficio
FROM licencias_db.observacion;