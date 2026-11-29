/*==============================================================================
  EA4 - Integración final Jardinería
  Pruebas de verificación de CALIDAD DE DATOS sobre DataMart_Jardineria
  Motor: SQL Server 2016 o superior (SSMS)

  Requisitos: tener creadas y cargadas las bases
     - Jardineria            (origen, EA2/EA3 script 00)
     - Staging_Jardineria    (EA2/EA3)
     - DataMart_Jardineria   (EA3 scripts 04 y 05)

  Dimensiones de calidad evaluadas:
     C = Completitud     U = Unicidad        I = Integridad referencial
     V = Validez         S = Consistencia    R = Conciliación origen vs Data Mart
     N = Reglas de negocio (preguntas de la EA1)

  Tipo de prueba:
     Critica      -> si el resultado no es el esperado, la prueba FALLA.
     Informativa  -> si no es el esperado, se marca ADVERTENCIA (hallazgo de
                     calidad que se documenta, pero no invalida la carga).

  Cómo se lee: cada prueba compara un valor ESPERADO contra el OBTENIDO.
  En las pruebas de "casos con problema" el valor esperado es 0.
==============================================================================*/
USE DataMart_Jardineria;
GO
SET NOCOUNT ON;

IF OBJECT_ID('tempdb..#R') IS NOT NULL DROP TABLE #R;
CREATE TABLE #R (
    Id         VARCHAR(5)    NOT NULL,
    Dimension  NVARCHAR(20)  NOT NULL,
    Prueba     NVARCHAR(200) NOT NULL,
    Tipo       VARCHAR(12)   NOT NULL,
    Esperado   DECIMAL(18,2) NOT NULL,
    Obtenido   DECIMAL(18,2) NULL,
    Resultado  VARCHAR(12)   NULL
);

/*============================ C. COMPLETITUD ================================*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('C01', N'Completitud', N'Clientes con nombre, ciudad o país vacío en DimCliente', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimCliente
  WHERE LTRIM(RTRIM(NombreCliente)) = N'' OR LTRIM(RTRIM(Ciudad)) = N'' OR LTRIM(RTRIM(Pais)) = N'')),
('C02', N'Completitud', N'Productos con nombre o categoría vacío en DimProducto', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto
  WHERE LTRIM(RTRIM(NombreProducto)) = N'' OR LTRIM(RTRIM(Categoria)) = N'')),
('C03', N'Completitud', N'Empleados con nombre o email vacío en DimEmpleado', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimEmpleado
  WHERE LTRIM(RTRIM(NombreCompleto)) = N'' OR LTRIM(RTRIM(Email)) = N'')),
('C04', N'Completitud', N'Productos sin precio de proveedor (margen no calculable)', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto WHERE PrecioProveedor IS NULL)),
('C05', N'Completitud', N'Líneas de venta sin costo registrado (margen no calculable)', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas WHERE CostoTotal IS NULL)),
('C06', N'Completitud', N'Líneas de venta entregadas sin días de entrega', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f JOIN dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
  WHERE s.Estado = N'Entregado' AND f.DiasEntrega IS NULL));

/*============================ U. UNICIDAD ===================================*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('U01', N'Unicidad', N'ID_cliente duplicado en DimCliente', 'Critica', 0,
 (SELECT COUNT(*) FROM (SELECT ID_cliente FROM dbo.DimCliente GROUP BY ID_cliente HAVING COUNT(*) > 1) x)),
('U02', N'Unicidad', N'ID_producto duplicado en DimProducto', 'Critica', 0,
 (SELECT COUNT(*) FROM (SELECT ID_producto FROM dbo.DimProducto GROUP BY ID_producto HAVING COUNT(*) > 1) x)),
('U03', N'Unicidad', N'CodigoProducto duplicado en DimProducto', 'Critica', 0,
 (SELECT COUNT(*) FROM (SELECT CodigoProducto FROM dbo.DimProducto GROUP BY CodigoProducto HAVING COUNT(*) > 1) x)),
('U04', N'Unicidad', N'ID_empleado duplicado en DimEmpleado', 'Critica', 0,
 (SELECT COUNT(*) FROM (SELECT ID_empleado FROM dbo.DimEmpleado GROUP BY ID_empleado HAVING COUNT(*) > 1) x)),
('U05', N'Unicidad', N'ID_detalle_pedido duplicado en FactVentas', 'Critica', 0,
 (SELECT COUNT(*) FROM (SELECT ID_detalle_pedido FROM dbo.FactVentas GROUP BY ID_detalle_pedido HAVING COUNT(*) > 1) x)),
('U06', N'Unicidad', N'Pareja (ID_pedido, NumeroLinea) repetida en FactVentas', 'Informativa', 0,
 (SELECT COUNT(*) FROM (SELECT ID_pedido, NumeroLinea FROM dbo.FactVentas
                        GROUP BY ID_pedido, NumeroLinea HAVING COUNT(*) > 1) x)),
('U07', N'Unicidad', N'Nombres de cliente repetidos en DimCliente', 'Informativa', 0,
 (SELECT COUNT(*) FROM (SELECT NombreCliente FROM dbo.DimCliente GROUP BY NombreCliente HAVING COUNT(*) > 1) x));

/*====================== I. INTEGRIDAD REFERENCIAL ===========================*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('I01', N'Integridad', N'Hechos sin cliente en DimCliente', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f LEFT JOIN dbo.DimCliente d ON d.SK_Cliente = f.SK_Cliente WHERE d.SK_Cliente IS NULL)),
('I02', N'Integridad', N'Hechos sin producto en DimProducto', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f LEFT JOIN dbo.DimProducto d ON d.SK_Producto = f.SK_Producto WHERE d.SK_Producto IS NULL)),
('I03', N'Integridad', N'Hechos sin empleado en DimEmpleado', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f LEFT JOIN dbo.DimEmpleado d ON d.SK_Empleado = f.SK_Empleado WHERE d.SK_Empleado IS NULL)),
('I04', N'Integridad', N'Hechos sin fecha en DimTiempo', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f LEFT JOIN dbo.DimTiempo d ON d.SK_Tiempo = f.SK_Tiempo WHERE d.SK_Tiempo IS NULL)),
('I05', N'Integridad', N'Hechos sin estado en DimEstadoPedido', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas f LEFT JOIN dbo.DimEstadoPedido d ON d.SK_Estado = f.SK_Estado WHERE d.SK_Estado IS NULL)),
('I06', N'Integridad', N'Productos de la dimensión sin ninguna venta', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto p WHERE NOT EXISTS (SELECT 1 FROM dbo.FactVentas f WHERE f.SK_Producto = p.SK_Producto))),
('I07', N'Integridad', N'Clientes de la dimensión sin ninguna venta', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.DimCliente c WHERE NOT EXISTS (SELECT 1 FROM dbo.FactVentas f WHERE f.SK_Cliente = c.SK_Cliente)));

/*============================== V. VALIDEZ ==================================*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('V01', N'Validez', N'Líneas con cantidad menor o igual a 0', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas WHERE Cantidad <= 0)),
('V02', N'Validez', N'Líneas con precio por unidad negativo', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas WHERE PrecioUnidad < 0)),
('V03', N'Validez', N'Productos con precio de venta menor o igual a 0', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto WHERE PrecioVentaCatalogo <= 0)),
('V04', N'Validez', N'Productos con stock negativo', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto WHERE CantidadEnStock < 0)),
('V05', N'Validez', N'Clientes con límite de crédito negativo', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimCliente WHERE LimiteCredito < 0)),
('V06', N'Validez', N'Emails de empleados con formato inválido', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimEmpleado WHERE Email NOT LIKE N'%_@_%._%')),
('V07', N'Validez', N'Estados de pedido distintos de Entregado, Pendiente y Rechazado', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.DimEstadoPedido WHERE Estado NOT IN (N'Entregado', N'Pendiente', N'Rechazado'))),
('V08', N'Validez', N'Productos con precio de venta menor al precio del proveedor', 'Informativa', 0,
 (SELECT COUNT(*) FROM dbo.DimProducto WHERE PrecioProveedor IS NOT NULL AND PrecioVentaCatalogo < PrecioProveedor));

/*=========================== S. CONSISTENCIA ================================*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('S01', N'Consistencia', N'TotalVenta distinto de Cantidad x PrecioUnidad (tolerancia 0.01)', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas WHERE ABS(TotalVenta - Cantidad * PrecioUnidad) > 0.01)),
('S02', N'Consistencia', N'MargenTotal distinto de TotalVenta - CostoTotal', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas
  WHERE CostoTotal IS NOT NULL AND ABS(MargenTotal - (TotalVenta - CostoTotal)) > 0.01)),
('S03', N'Consistencia', N'Líneas con DiasEntrega negativo', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.FactVentas WHERE DiasEntrega < 0)),
('S04', N'Consistencia', N'Pedidos con fecha de entrega anterior a la fecha del pedido (Staging)', 'Critica', 0,
 (SELECT COUNT(*) FROM Staging_Jardineria.tra.Ventas WHERE FechaEntrega < FechaPedido)),
('S05', N'Consistencia', N'Textos con caracteres mal codificados (Ã, Â) en clientes y productos', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimCliente
  WHERE (NombreCliente + Ciudad) COLLATE Latin1_General_BIN2 LIKE N'%' + NCHAR(195) + N'%'
     OR (NombreCliente + Ciudad) COLLATE Latin1_General_BIN2 LIKE N'%' + NCHAR(194) + N'%')
 + (SELECT COUNT(*) FROM dbo.DimProducto
  WHERE NombreProducto COLLATE Latin1_General_BIN2 LIKE N'%' + NCHAR(195) + N'%'
     OR NombreProducto COLLATE Latin1_General_BIN2 LIKE N'%' + NCHAR(194) + N'%')),
('S06', N'Consistencia', N'Textos con espacios sobrantes (inicio, fin o dobles) en clientes y productos', 'Critica', 0,
 (SELECT COUNT(*) FROM dbo.DimCliente
  WHERE NombreCliente <> LTRIM(RTRIM(NombreCliente)) OR NombreCliente LIKE N'%  %')
 + (SELECT COUNT(*) FROM dbo.DimProducto
  WHERE NombreProducto <> LTRIM(RTRIM(NombreProducto)) OR NombreProducto LIKE N'%  %')),
('S07', N'Consistencia', N'Países distintos en DimCliente (revisar si hay variantes de un mismo país)', 'Informativa', 0,
 (SELECT COUNT(DISTINCT Pais) FROM dbo.DimCliente) - (SELECT COUNT(DISTINCT UPPER(LTRIM(RTRIM(Pais)))) FROM dbo.DimCliente));

/*========================= R. CONCILIACIÓN ORIGEN VS DATA MART ==============*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('R01', N'Conciliación', N'Líneas de pedido: origen vs FactVentas',  'Critica',
 (SELECT COUNT(*) FROM Jardineria.dbo.detalle_pedido), (SELECT COUNT(*) FROM dbo.FactVentas)),
('R02', N'Conciliación', N'Importe total (cantidad x precio): origen vs FactVentas', 'Critica',
 (SELECT SUM(cantidad * precio_unidad) FROM Jardineria.dbo.detalle_pedido), (SELECT SUM(TotalVenta) FROM dbo.FactVentas)),
('R03', N'Conciliación', N'Unidades totales: origen vs FactVentas', 'Critica',
 (SELECT SUM(cantidad) FROM Jardineria.dbo.detalle_pedido), (SELECT SUM(Cantidad) FROM dbo.FactVentas)),
('R04', N'Conciliación', N'Pedidos distintos con líneas: origen vs FactVentas', 'Critica',
 (SELECT COUNT(DISTINCT ID_pedido) FROM Jardineria.dbo.detalle_pedido), (SELECT COUNT(DISTINCT ID_pedido) FROM dbo.FactVentas)),
('R05', N'Conciliación', N'Clientes: origen vs DimCliente', 'Critica',
 (SELECT COUNT(*) FROM Jardineria.dbo.cliente), (SELECT COUNT(*) FROM dbo.DimCliente)),
('R06', N'Conciliación', N'Productos: origen vs DimProducto', 'Critica',
 (SELECT COUNT(*) FROM Jardineria.dbo.producto), (SELECT COUNT(*) FROM dbo.DimProducto)),
('R07', N'Conciliación', N'Empleados: origen vs DimEmpleado', 'Critica',
 (SELECT COUNT(*) FROM Jardineria.dbo.empleado), (SELECT COUNT(*) FROM dbo.DimEmpleado)),
('R08', N'Conciliación', N'Líneas de pedido: Staging (ext) vs FactVentas', 'Critica',
 (SELECT COUNT(*) FROM Staging_Jardineria.ext.detalle_pedido), (SELECT COUNT(*) FROM dbo.FactVentas));

/*=========== H. HALLAZGOS EN LA BASE ORIGEN (calidad del dato de partida) ===*/
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido) VALUES
('H01', N'Origen', N'Líneas de detalle sin pedido en la base origen', 'Informativa', 0,
 (SELECT COUNT(*) FROM Jardineria.dbo.detalle_pedido d
  WHERE NOT EXISTS (SELECT 1 FROM Jardineria.dbo.pedido p WHERE p.ID_pedido = d.ID_pedido))),
('H02', N'Origen', N'Parejas (ID_pedido, numero_linea) repetidas en el origen', 'Informativa', 0,
 (SELECT COUNT(*) FROM (SELECT ID_pedido, numero_linea FROM Jardineria.dbo.detalle_pedido
                        GROUP BY ID_pedido, numero_linea HAVING COUNT(*) > 1) x)),
('H03', N'Origen', N'Nombres de cliente repetidos en el origen', 'Informativa', 0,
 (SELECT COUNT(*) FROM (SELECT nombre_cliente FROM Jardineria.dbo.cliente
                        GROUP BY nombre_cliente HAVING COUNT(*) > 1) x));

/*=================== N. REGLAS DE NEGOCIO (preguntas de la EA1) =============*/
-- N01: unidades del producto más vendido (todos los estados, como en EA1/EA2)
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N01', N'Negocio', N'Unidades del producto más vendido (esperado EA1: 961)', 'Critica', 961,
       (SELECT TOP 1 SUM(f.Cantidad) FROM dbo.FactVentas f GROUP BY f.SK_Producto ORDER BY SUM(f.Cantidad) DESC);

-- N02: el producto más vendido es Thymus Vulgaris (1 = sí, 0 = no)
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N02', N'Negocio', N'El producto más vendido es Thymus Vulgaris (1 = sí)', 'Critica', 1,
       CASE WHEN (SELECT TOP 1 p.NombreProducto FROM dbo.FactVentas f
                  JOIN dbo.DimProducto p ON p.SK_Producto = f.SK_Producto
                  GROUP BY p.NombreProducto ORDER BY SUM(f.Cantidad) DESC) = N'Thymus Vulgaris'
            THEN 1 ELSE 0 END;

-- N03: productos de la categoría con más productos (esperado EA1: 154, Ornamentales)
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N03', N'Negocio', N'Productos de la categoría con más productos (esperado EA1: 154)', 'Critica', 154,
       (SELECT TOP 1 COUNT(*) FROM dbo.DimProducto GROUP BY Categoria ORDER BY COUNT(*) DESC);

INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N04', N'Negocio', N'La categoría con más productos es Ornamentales (1 = sí)', 'Critica', 1,
       CASE WHEN (SELECT TOP 1 Categoria FROM dbo.DimProducto GROUP BY Categoria ORDER BY COUNT(*) DESC) = N'Ornamentales'
            THEN 1 ELSE 0 END;

INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N05', N'Negocio', N'Total de productos del catálogo (esperado EA1: 276)', 'Critica', 276,
       (SELECT COUNT(*) FROM dbo.DimProducto);

-- N06: año con más ventas
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N06', N'Negocio', N'Año con mayor valor de ventas (esperado EA1: 2008)', 'Critica', 2008,
       (SELECT TOP 1 t.Anio FROM dbo.FactVentas f JOIN dbo.DimTiempo t ON t.SK_Tiempo = f.SK_Tiempo
        GROUP BY t.Anio ORDER BY SUM(f.TotalVenta) DESC);

-- N07 y N08: el EA1 reporta 118.558 y el comentario del script EA2 reporta 112030. Esta prueba aclara cuál es el correcto.
INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N07', N'Negocio', N'Ventas 2008, todos los estados (EA1 dice 118558; el script EA2 decía 112030)', 'Informativa', 118558,
       (SELECT SUM(f.TotalVenta) FROM dbo.FactVentas f JOIN dbo.DimTiempo t ON t.SK_Tiempo = f.SK_Tiempo WHERE t.Anio = 2008);

INSERT #R (Id, Dimension, Prueba, Tipo, Esperado, Obtenido)
SELECT 'N08', N'Negocio', N'Ventas 2008 sin pedidos rechazados (EA1 dice 96535)', 'Informativa', 96535,
       (SELECT SUM(f.TotalVenta) FROM dbo.FactVentas f
        JOIN dbo.DimTiempo t ON t.SK_Tiempo = f.SK_Tiempo
        JOIN dbo.DimEstadoPedido s ON s.SK_Estado = f.SK_Estado
        WHERE t.Anio = 2008 AND s.EsVentaEfectiva = 1);

/*========================= CÁLCULO DEL RESULTADO ============================*/
UPDATE #R
SET Resultado = CASE
                    WHEN Obtenido = Esperado THEN 'PASA'
                    WHEN Tipo = 'Critica'    THEN 'FALLA'
                    ELSE 'ADVERTENCIA'
                END;
GO

/*============================== REPORTES ====================================*/
-- 1) Detalle completo de las pruebas (tomar captura de este resultado)
SELECT Id, Dimension, Prueba, Tipo, Esperado, Obtenido, Resultado
FROM   #R
ORDER  BY Id;

-- 2) Resumen por dimensión de calidad (tomar captura)
SELECT Dimension,
       COUNT(*)                                          AS Pruebas,
       SUM(CASE WHEN Resultado = 'PASA'        THEN 1 ELSE 0 END) AS Pasan,
       SUM(CASE WHEN Resultado = 'FALLA'       THEN 1 ELSE 0 END) AS Fallan,
       SUM(CASE WHEN Resultado = 'ADVERTENCIA' THEN 1 ELSE 0 END) AS Advertencias
FROM   #R
GROUP  BY Dimension
ORDER  BY Dimension;

-- 3) Solo lo que requiere atención
SELECT Id, Prueba, Esperado, Obtenido, Resultado
FROM   #R
WHERE  Resultado <> 'PASA'
ORDER  BY Resultado DESC, Id;
GO
