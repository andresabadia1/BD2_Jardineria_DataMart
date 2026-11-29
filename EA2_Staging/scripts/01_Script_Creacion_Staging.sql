/* =====================================================================
EA2 - Base de datos STAGING de Jardineria (SQL Server / T-SQL)
Script 01: creacion de la base de datos y de las tablas stg_
Criterios: prefijo stg_, sin PK ni FK (se acepta el dato tal como
viene del origen), columnas de auditoria (fecha_carga, origen).
Alcance: solo las 6 tablas usadas por el modelo estrella de la EA1.
===================================================================== */
USE master;
GO
DROP DATABASE IF EXISTS Staging_Jardineria;
GO
CREATE DATABASE Staging_Jardineria;
GO
USE Staging_Jardineria;
GO
CREATE TABLE stg_categoria_producto (
Id_Categoria INT,
Desc_Categoria VARCHAR(50),
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(40) DEFAULT 'Jardineria.Categoria_producto'
);
CREATE TABLE stg_producto (
ID_producto VARCHAR(15),
nombre VARCHAR(70),
Categoria INT,
proveedor VARCHAR(50),
dimensiones VARCHAR(25),
cantidad_en_stock SMALLINT,
precio_venta NUMERIC(15,2),
precio_proveedor NUMERIC(15,2),
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(30) DEFAULT 'Jardineria.producto'
);
CREATE TABLE stg_empleado (
ID_empleado INT,
nombre VARCHAR(50),
apellido1 VARCHAR(50),
apellido2 VARCHAR(50),
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(30) DEFAULT 'Jardineria.empleado'
);
CREATE TABLE stg_cliente (
ID_cliente INT,
nombre_cliente VARCHAR(50),
nombre_contacto VARCHAR(30),
ciudad VARCHAR(50),
region VARCHAR(50),
pais VARCHAR(50),
limite_credito NUMERIC(15,2),
ID_empleado_rep_ventas INT,
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(30) DEFAULT 'Jardineria.cliente'
);
CREATE TABLE stg_pedido (
ID_pedido INT,
fecha_pedido DATE,
estado VARCHAR(15),
ID_cliente INT,
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(30) DEFAULT 'Jardineria.pedido'
);
CREATE TABLE stg_detalle_pedido (
ID_pedido INT,
ID_producto VARCHAR(15),
cantidad INT,
precio_unidad NUMERIC(15,2),
numero_linea SMALLINT,
fecha_carga DATETIME2 DEFAULT SYSDATETIME(),
origen VARCHAR(40) DEFAULT 'Jardineria.detalle_pedido'
);
GO
