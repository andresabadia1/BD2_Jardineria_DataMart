/* =====================================================================
   EA2 - Script 03: validacion de la carga (tomar captura de cada bloque)
   ===================================================================== */
-- a) Conteo de registros origen vs staging
SELECT 'categoria_producto' AS tabla,
       (SELECT COUNT(*) FROM Jardineria.dbo.Categoria_producto) AS origen,
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_categoria_producto) AS staging
UNION ALL SELECT 'producto',
       (SELECT COUNT(*) FROM Jardineria.dbo.producto),
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_producto)
UNION ALL SELECT 'empleado',
       (SELECT COUNT(*) FROM Jardineria.dbo.empleado),
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_empleado)
UNION ALL SELECT 'cliente',
       (SELECT COUNT(*) FROM Jardineria.dbo.cliente),
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_cliente)
UNION ALL SELECT 'pedido',
       (SELECT COUNT(*) FROM Jardineria.dbo.pedido),
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_pedido)
UNION ALL SELECT 'detalle_pedido',
       (SELECT COUNT(*) FROM Jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM Staging_Jardineria.dbo.stg_detalle_pedido);
 
-- b) Control de totales
SELECT (SELECT SUM(cantidad*precio_unidad) FROM Jardineria.dbo.detalle_pedido) AS ventas_origen,
       (SELECT SUM(cantidad*precio_unidad) FROM Staging_Jardineria.dbo.stg_detalle_pedido) AS ventas_staging,
       (SELECT SUM(cantidad) FROM Jardineria.dbo.detalle_pedido) AS unidades_origen,
       (SELECT SUM(cantidad) FROM Staging_Jardineria.dbo.stg_detalle_pedido) AS unidades_staging;
 
USE Staging_Jardineria;
-- c) Preguntas de negocio de la EA1 resueltas desde Staging
-- 1. Producto mas vendido (esperado: Thymus Vulgaris, 961)
SELECT TOP 1 p.ID_producto, p.nombre, SUM(d.cantidad) AS unidades
FROM stg_detalle_pedido d JOIN stg_producto p ON d.ID_producto = p.ID_producto
GROUP BY p.ID_producto, p.nombre ORDER BY unidades DESC;
 
-- 2. Categoria con mas productos (esperado: Ornamentales, 154)
SELECT TOP 1 c.Desc_Categoria, COUNT(*) AS total_productos
FROM stg_producto p JOIN stg_categoria_producto c ON p.Categoria = c.Id_Categoria
GROUP BY c.Desc_Categoria ORDER BY total_productos DESC;
 
-- 3. Anio con mas ventas (esperado: 2008, 112030)
SELECT TOP 1 YEAR(pe.fecha_pedido) AS anio, SUM(d.cantidad*d.precio_unidad) AS ventas
FROM stg_detalle_pedido d JOIN stg_pedido pe ON d.ID_pedido = pe.ID_pedido
GROUP BY YEAR(pe.fecha_pedido) ORDER BY ventas DESC;
 
-- d) Calidad de datos (hallazgos)
SELECT nombre_cliente, COUNT(*) AS veces FROM stg_cliente GROUP BY nombre_cliente HAVING COUNT(*)>1;
SELECT ID_pedido, ID_producto FROM stg_detalle_pedido d
WHERE NOT EXISTS (SELECT 1 FROM stg_pedido p WHERE p.ID_pedido = d.ID_pedido);
SELECT ID_pedido, numero_linea, COUNT(*) AS repetidos FROM stg_detalle_pedido
GROUP BY ID_pedido, numero_linea HAVING COUNT(*)>1;
GO
