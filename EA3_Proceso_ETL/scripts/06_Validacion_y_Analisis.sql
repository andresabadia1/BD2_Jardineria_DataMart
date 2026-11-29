/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 06: VALIDACIÓN de la carga y ANÁLISIS del Data Mart
  Regla de negocio: una "venta efectiva" es toda línea cuyo pedido NO fue
  Rechazado (DimEstadoPedido.EsVentaEfectiva = 1).
==============================================================================*/
USE DataMart_Jardineria;
GO

/*========================= PARTE A: VALIDACIONES =============================*/

-- A1. Conteos Staging vs Data Mart
SELECT N'Productos'  AS Entidad, (SELECT COUNT(*) FROM Staging_Jardineria.ext.producto)        AS Staging, (SELECT COUNT(*) FROM dbo.DimProducto)  AS DataMart UNION ALL
SELECT N'Clientes',              (SELECT COUNT(*) FROM Staging_Jardineria.ext.cliente),                    (SELECT COUNT(*) FROM dbo.DimCliente)   UNION ALL
SELECT N'Empleados',             (SELECT COUNT(*) FROM Staging_Jardineria.ext.empleado),                   (SELECT COUNT(*) FROM dbo.DimEmpleado)  UNION ALL
SELECT N'Líneas de pedido',      (SELECT COUNT(*) FROM Staging_Jardineria.ext.detalle_pedido),             (SELECT COUNT(*) FROM dbo.FactVentas);

-- A2. Conciliación de importes y cantidades: origen vs hechos
SELECT N'Importe total'   AS Control,
       (SELECT SUM(cantidad * precio_unidad) FROM Jardineria.dbo.detalle_pedido) AS Origen,
       (SELECT SUM(TotalVenta) FROM dbo.FactVentas)                              AS DataMart
UNION ALL
SELECT N'Unidades totales',
       (SELECT SUM(cantidad) FROM Jardineria.dbo.detalle_pedido),
       (SELECT SUM(Cantidad) FROM dbo.FactVentas);

-- A3. Integridad: hechos sin dimensión (deben ser 0)
SELECT N'Hechos sin cliente'  AS Regla, COUNT(*) AS Casos FROM dbo.FactVentas f LEFT JOIN dbo.DimCliente  c ON c.SK_Cliente  = f.SK_Cliente  WHERE c.SK_Cliente  IS NULL UNION ALL
SELECT N'Hechos sin producto',          COUNT(*)         FROM dbo.FactVentas f LEFT JOIN dbo.DimProducto p ON p.SK_Producto = f.SK_Producto WHERE p.SK_Producto IS NULL UNION ALL
SELECT N'Hechos sin empleado',          COUNT(*)         FROM dbo.FactVentas f LEFT JOIN dbo.DimEmpleado e ON e.SK_Empleado = f.SK_Empleado WHERE e.SK_Empleado IS NULL UNION ALL
SELECT N'Hechos sin fecha',             COUNT(*)         FROM dbo.FactVentas f LEFT JOIN dbo.DimTiempo   t ON t.SK_Tiempo   = f.SK_Tiempo   WHERE t.SK_Tiempo   IS NULL;

-- A4. Duplicados en claves de negocio (deben ser 0)
SELECT N'Productos duplicados' AS Regla, COUNT(*) AS Casos FROM (SELECT ID_producto FROM dbo.DimProducto GROUP BY ID_producto HAVING COUNT(*) > 1) x UNION ALL
SELECT N'Clientes duplicados',          COUNT(*)           FROM (SELECT ID_cliente  FROM dbo.DimCliente  GROUP BY ID_cliente  HAVING COUNT(*) > 1) x UNION ALL
SELECT N'Líneas duplicadas en hechos',  COUNT(*)           FROM (SELECT ID_detalle_pedido FROM dbo.FactVentas GROUP BY ID_detalle_pedido HAVING COUNT(*) > 1) x;
GO

/*========================= PARTE B: ANÁLISIS =================================*/

-- B1. PRODUCTO MÁS VENDIDO (por unidades). WITH TIES por si hay empate en el primer lugar
SELECT TOP (1) WITH TIES
       p.CodigoProducto, p.NombreProducto, p.Categoria,
       SUM(f.Cantidad)   AS UnidadesVendidas,
       SUM(f.TotalVenta) AS IngresoTotal
FROM   dbo.FactVentas f
JOIN   dbo.DimProducto     p ON p.SK_Producto = f.SK_Producto
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado   = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY p.CodigoProducto, p.NombreProducto, p.Categoria
ORDER  BY SUM(f.Cantidad) DESC;

-- B2. Top 5 productos por unidades
SELECT TOP (5) p.CodigoProducto, p.NombreProducto, SUM(f.Cantidad) AS UnidadesVendidas, SUM(f.TotalVenta) AS IngresoTotal
FROM   dbo.FactVentas f
JOIN   dbo.DimProducto p ON p.SK_Producto = f.SK_Producto
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY p.CodigoProducto, p.NombreProducto
ORDER  BY UnidadesVendidas DESC;

-- B3. Top 5 productos por INGRESO (el más vendido por unidades no es el que más dinero deja)
SELECT TOP (5) p.CodigoProducto, p.NombreProducto, SUM(f.Cantidad) AS UnidadesVendidas, SUM(f.TotalVenta) AS IngresoTotal
FROM   dbo.FactVentas f
JOIN   dbo.DimProducto p ON p.SK_Producto = f.SK_Producto
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY p.CodigoProducto, p.NombreProducto
ORDER  BY IngresoTotal DESC;

-- B4. Ventas, unidades y margen por categoría (margen solo donde el costo está registrado)
SELECT p.Categoria, SUM(f.Cantidad) AS Unidades, SUM(f.TotalVenta) AS Ingreso, SUM(f.MargenTotal) AS MargenConocido
FROM   dbo.FactVentas f
JOIN   dbo.DimProducto p ON p.SK_Producto = f.SK_Producto
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY p.Categoria
ORDER  BY Ingreso DESC;

-- B5. Evolución anual
SELECT t.Anio, COUNT(DISTINCT f.ID_pedido) AS Pedidos, SUM(f.Cantidad) AS Unidades, SUM(f.TotalVenta) AS Ingreso
FROM   dbo.FactVentas f
JOIN   dbo.DimTiempo t ON t.SK_Tiempo = f.SK_Tiempo
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY t.Anio
ORDER  BY t.Anio;

-- B6. Meses con mayores ventas
SELECT TOP (3) t.AnioMes, SUM(f.TotalVenta) AS Ingreso
FROM   dbo.FactVentas f
JOIN   dbo.DimTiempo t ON t.SK_Tiempo = f.SK_Tiempo
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY t.AnioMes
ORDER  BY Ingreso DESC;

-- B7. Ventas por país del cliente
SELECT c.Pais, SUM(f.Cantidad) AS Unidades, SUM(f.TotalVenta) AS Ingreso
FROM   dbo.FactVentas f
JOIN   dbo.DimCliente c ON c.SK_Cliente = f.SK_Cliente
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY c.Pais
ORDER  BY Ingreso DESC;

-- B8. Top 5 clientes
SELECT TOP (5) c.NombreCliente, c.Pais, SUM(f.TotalVenta) AS Ingreso
FROM   dbo.FactVentas f
JOIN   dbo.DimCliente c ON c.SK_Cliente = f.SK_Cliente
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY c.NombreCliente, c.Pais
ORDER  BY Ingreso DESC;

-- B9. Top 5 representantes de ventas
SELECT TOP (5) e.NombreCompleto, e.CiudadOficina, SUM(f.TotalVenta) AS Ingreso
FROM   dbo.FactVentas f
JOIN   dbo.DimEmpleado e ON e.SK_Empleado = f.SK_Empleado
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.EsVentaEfectiva = 1
GROUP  BY e.NombreCompleto, e.CiudadOficina
ORDER  BY Ingreso DESC;

-- B10. Distribución por estado de pedido (incluye rechazados)
SELECT s.Estado, COUNT(*) AS Lineas, SUM(f.Cantidad) AS Unidades, SUM(f.TotalVenta) AS Importe
FROM   dbo.FactVentas f
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
GROUP  BY s.Estado
ORDER  BY Importe DESC;

-- B11. Cumplimiento de entrega (pedidos entregados con fecha válida)
SELECT CASE f.EntregaATiempo WHEN 1 THEN N'A tiempo' WHEN 0 THEN N'Tarde' END AS Entrega,
       COUNT(DISTINCT f.ID_pedido) AS Pedidos,
       AVG(CAST(f.DiasEntrega AS DECIMAL(10,2))) AS PromedioDiasEntrega
FROM   dbo.FactVentas f
JOIN   dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
WHERE  s.Estado = N'Entregado' AND f.EntregaATiempo IS NOT NULL
GROUP  BY f.EntregaATiempo;
GO
