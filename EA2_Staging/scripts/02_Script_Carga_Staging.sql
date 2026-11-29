/* =====================================================================
   EA2 - Script 02: carga de Jardineria hacia Staging_Jardineria
   Requisito: ambas bases en la misma instancia de SQL Server.
   Limpieza ligera: LTRIM/RTRIM y NULLIF para cadenas vacias.
   NO se eliminan duplicados: esa depuracion corresponde a la etapa DW.
   ===================================================================== */
USE Staging_Jardineria;
GO
-- Idempotencia: vaciar antes de cargar
TRUNCATE TABLE stg_detalle_pedido;
TRUNCATE TABLE stg_pedido;
TRUNCATE TABLE stg_cliente;
TRUNCATE TABLE stg_empleado;
TRUNCATE TABLE stg_producto;
TRUNCATE TABLE stg_categoria_producto;
GO
 
INSERT INTO stg_categoria_producto (Id_Categoria, Desc_Categoria)
SELECT Id_Categoria, LTRIM(RTRIM(Desc_Categoria))
FROM Jardineria.dbo.Categoria_producto;
 
INSERT INTO stg_producto (ID_producto, nombre, Categoria, proveedor, dimensiones,
                          cantidad_en_stock, precio_venta, precio_proveedor)
SELECT ID_producto, LTRIM(RTRIM(nombre)), Categoria, LTRIM(RTRIM(proveedor)),
       NULLIF(LTRIM(RTRIM(dimensiones)),''),
       cantidad_en_stock, precio_venta, precio_proveedor
FROM Jardineria.dbo.producto;
 
INSERT INTO stg_empleado (ID_empleado, nombre, apellido1, apellido2)
SELECT ID_empleado, LTRIM(RTRIM(nombre)), LTRIM(RTRIM(apellido1)),
       NULLIF(LTRIM(RTRIM(apellido2)),'')
FROM Jardineria.dbo.empleado;
 
INSERT INTO stg_cliente (ID_cliente, nombre_cliente, nombre_contacto, ciudad,
                         region, pais, limite_credito, ID_empleado_rep_ventas)
SELECT ID_cliente, LTRIM(RTRIM(nombre_cliente)), LTRIM(RTRIM(nombre_contacto)),
       LTRIM(RTRIM(ciudad)), NULLIF(LTRIM(RTRIM(region)),''),
       LTRIM(RTRIM(pais)), limite_credito, ID_empleado_rep_ventas
FROM Jardineria.dbo.cliente;
 
INSERT INTO stg_pedido (ID_pedido, fecha_pedido, estado, ID_cliente)
SELECT ID_pedido, fecha_pedido, estado, ID_cliente
FROM Jardineria.dbo.pedido;
 
INSERT INTO stg_detalle_pedido (ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
FROM Jardineria.dbo.detalle_pedido;
GO
