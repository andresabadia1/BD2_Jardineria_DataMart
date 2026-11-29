/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 01: Preparación y verificación de la base de datos de Staging
  Motor: SQL Server 2016 o superior
  Qué hace:
    1) Verifica que exista la base origen Jardineria.
    2) Verifica (o crea, si no existe) la base Staging_Jardineria de la EA2.
    3) Crea el esquema ext y, dentro de él, las tablas de staging de la EA3
       (mismos nombres que en el origen). Las tablas stg_* y dbo de la EA2 no se tocan.
==============================================================================*/
USE master;
GO
IF DB_ID(N'Jardineria') IS NULL
    PRINT N'ERROR: no existe la base de datos origen Jardineria. Ejecute primero CreacionJardineria.sql';
ELSE
    PRINT N'OK: base de datos origen Jardineria encontrada.';

IF DB_ID(N'Staging_Jardineria') IS NULL
BEGIN
    CREATE DATABASE Staging_Jardineria;
    PRINT N'Staging_Jardineria no existía: fue creada.';
END
ELSE
    PRINT N'OK: Staging_Jardineria ya existe (creada en la EA2).';
GO

USE Staging_Jardineria;
GO

/* Esquema ext: copia fiel del origen para la EA3 (no choca con las tablas stg_* ni con las tablas dbo de la EA2) */
IF SCHEMA_ID(N'ext') IS NULL EXEC(N'CREATE SCHEMA ext');
GO

/*---------------------------- Tablas de staging -----------------------------*/
IF OBJECT_ID(N'ext.oficina', N'U') IS NULL
CREATE TABLE ext.oficina (
    ID_oficina       INT         NOT NULL PRIMARY KEY,
    Descripcion      VARCHAR(10) NOT NULL,
    ciudad           VARCHAR(30) NOT NULL,
    pais             VARCHAR(50) NOT NULL,
    region           VARCHAR(50) NULL,
    codigo_postal    VARCHAR(10) NOT NULL,
    telefono         VARCHAR(20) NOT NULL,
    linea_direccion1 VARCHAR(50) NOT NULL,
    linea_direccion2 VARCHAR(50) NULL
);

IF OBJECT_ID(N'ext.empleado', N'U') IS NULL
CREATE TABLE ext.empleado (
    ID_empleado INT          NOT NULL PRIMARY KEY,
    nombre      VARCHAR(50)  NOT NULL,
    apellido1   VARCHAR(50)  NOT NULL,
    apellido2   VARCHAR(50)  NULL,
    extension   VARCHAR(10)  NOT NULL,
    email       VARCHAR(100) NOT NULL,
    ID_oficina  INT          NOT NULL,
    ID_jefe     INT          NULL,
    puesto      VARCHAR(50)  NULL
);

IF OBJECT_ID(N'ext.Categoria_producto', N'U') IS NULL
CREATE TABLE ext.Categoria_producto (
    Id_Categoria      INT          NOT NULL PRIMARY KEY,
    Desc_Categoria    VARCHAR(50)  NOT NULL,
    descripcion_texto VARCHAR(MAX) NULL,
    descripcion_html  VARCHAR(MAX) NULL,
    imagen            VARCHAR(256) NULL
);

IF OBJECT_ID(N'ext.cliente', N'U') IS NULL
CREATE TABLE ext.cliente (
    ID_cliente             INT           NOT NULL PRIMARY KEY,
    nombre_cliente         VARCHAR(50)   NOT NULL,
    nombre_contacto        VARCHAR(30)   NULL,
    apellido_contacto      VARCHAR(30)   NULL,
    telefono               VARCHAR(15)   NOT NULL,
    fax                    VARCHAR(15)   NOT NULL,
    linea_direccion1       VARCHAR(50)   NOT NULL,
    linea_direccion2       VARCHAR(50)   NULL,
    ciudad                 VARCHAR(50)   NOT NULL,
    region                 VARCHAR(50)   NULL,
    pais                   VARCHAR(50)   NULL,
    codigo_postal          VARCHAR(10)   NULL,
    ID_empleado_rep_ventas INT           NULL,
    limite_credito         NUMERIC(15,2) NULL
);

IF OBJECT_ID(N'ext.pedido', N'U') IS NULL
CREATE TABLE ext.pedido (
    ID_pedido      INT          NOT NULL PRIMARY KEY,
    fecha_pedido   DATE         NOT NULL,
    fecha_esperada DATE         NOT NULL,
    fecha_entrega  DATE         NULL,
    estado         VARCHAR(15)  NOT NULL,
    comentarios    VARCHAR(MAX) NULL,
    ID_cliente     INT          NOT NULL
);

IF OBJECT_ID(N'ext.producto', N'U') IS NULL
CREATE TABLE ext.producto (
    ID_producto       INT           NOT NULL PRIMARY KEY,
    CodigoProducto    VARCHAR(15)   NOT NULL,
    nombre            VARCHAR(70)   NOT NULL,
    Categoria         INT           NOT NULL,
    dimensiones       VARCHAR(25)   NULL,
    proveedor         VARCHAR(50)   NULL,
    descripcion       VARCHAR(MAX)  NULL,
    cantidad_en_stock SMALLINT      NOT NULL,
    precio_venta      NUMERIC(15,2) NOT NULL,
    precio_proveedor  NUMERIC(15,2) NULL
);

IF OBJECT_ID(N'ext.detalle_pedido', N'U') IS NULL
CREATE TABLE ext.detalle_pedido (
    ID_detalle_pedido INT           NOT NULL PRIMARY KEY,
    ID_pedido         INT           NOT NULL,
    ID_producto       INT           NOT NULL,
    cantidad          INT           NOT NULL,
    precio_unidad     NUMERIC(15,2) NOT NULL,
    numero_linea      SMALLINT      NOT NULL
);

IF OBJECT_ID(N'ext.pago', N'U') IS NULL
CREATE TABLE ext.pago (
    ID_pago        INT           NOT NULL PRIMARY KEY,
    ID_cliente     INT           NOT NULL,
    forma_pago     VARCHAR(40)   NOT NULL,
    id_transaccion VARCHAR(50)   NOT NULL,
    fecha_pago     DATE          NOT NULL,
    total          NUMERIC(15,2) NOT NULL
);
GO

/*------------------------- Verificación de existencia -----------------------*/
SELECT t.name AS Tabla_Staging, SUM(p.rows) AS Filas_actuales
FROM   sys.tables t
JOIN   sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
WHERE  t.schema_id = SCHEMA_ID(N'ext')
GROUP  BY t.name
ORDER  BY t.name;
GO
