/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 05: CARGA  Staging_Jardineria.tra  ->  DataMart_Jardineria
  Orden: primero dimensiones, al final la tabla de hechos.
  Carga completa (se puede ejecutar varias veces).
==============================================================================*/
USE DataMart_Jardineria;
GO
SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRAN;

    /*--- 0) Vaciar (hechos primero por las llaves foráneas) ---*/
    DELETE FROM dbo.FactVentas;
    DELETE FROM dbo.DimTiempo;
    DELETE FROM dbo.DimCliente;
    DELETE FROM dbo.DimProducto;
    DELETE FROM dbo.DimEmpleado;
    DELETE FROM dbo.DimEstadoPedido;
    DBCC CHECKIDENT (N'dbo.DimCliente',      RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT (N'dbo.DimProducto',     RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT (N'dbo.DimEmpleado',     RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT (N'dbo.DimEstadoPedido', RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT (N'dbo.FactVentas',      RESEED, 0) WITH NO_INFOMSGS;

    /*--- 1) DimTiempo: calendario completo de los años con datos ---*/
    DECLARE @ini DATE, @fin DATE;
    SELECT @ini = DATEFROMPARTS(YEAR(MIN(f)), 1, 1),
           @fin = DATEFROMPARTS(YEAR(MAX(f)), 12, 31)
    FROM (SELECT FechaPedido AS f FROM Staging_Jardineria.tra.Ventas
          UNION ALL SELECT FechaEsperada FROM Staging_Jardineria.tra.Ventas
          UNION ALL SELECT FechaEntrega  FROM Staging_Jardineria.tra.Ventas WHERE FechaEntrega IS NOT NULL) x;

    ;WITH Cal AS (
        SELECT @ini AS d
        UNION ALL
        SELECT DATEADD(DAY, 1, d) FROM Cal WHERE d < @fin
    )
    INSERT INTO dbo.DimTiempo (SK_Tiempo, Fecha, Anio, Trimestre, Mes, NombreMes, AnioMes, Dia, DiaSemana, NombreDia, EsFinDeSemana)
    SELECT CONVERT(INT, CONVERT(CHAR(8), d, 112)),
           d,
           YEAR(d),
           DATEPART(QUARTER, d),
           MONTH(d),
           CHOOSE(MONTH(d), 'Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'),
           CONVERT(CHAR(7), d, 120),
           DAY(d),
           DATEDIFF(DAY, '19000101', d) % 7 + 1,      -- 01/01/1900 fue lunes: independiente de DATEFIRST
           CHOOSE(DATEDIFF(DAY, '19000101', d) % 7 + 1, 'Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'),
           CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 + 1 >= 6 THEN 1 ELSE 0 END
    FROM Cal
    OPTION (MAXRECURSION 0);

    /*--- 2) DimCliente ---*/
    INSERT INTO dbo.DimCliente (ID_cliente, NombreCliente, NombreContacto, Ciudad, Region, Pais, LimiteCredito)
    SELECT ID_cliente, NombreCliente, NombreContacto, Ciudad, Region, Pais, LimiteCredito
    FROM   Staging_Jardineria.tra.Cliente
    ORDER  BY ID_cliente;

    /*--- 3) DimProducto ---*/
    INSERT INTO dbo.DimProducto (ID_producto, CodigoProducto, NombreProducto, Categoria, Dimensiones, Proveedor, CantidadEnStock, PrecioVentaCatalogo, PrecioProveedor, MargenCatalogo)
    SELECT ID_producto, CodigoProducto, NombreProducto, Categoria, Dimensiones, Proveedor, CantidadEnStock, PrecioVentaCatalogo, PrecioProveedor, MargenCatalogo
    FROM   Staging_Jardineria.tra.Producto
    ORDER  BY ID_producto;

    /*--- 4) DimEmpleado ---*/
    INSERT INTO dbo.DimEmpleado (ID_empleado, NombreCompleto, Puesto, Email, CodigoOficina, CiudadOficina, PaisOficina, NombreJefe)
    SELECT ID_empleado, NombreCompleto, Puesto, Email, CodigoOficina, CiudadOficina, PaisOficina, NombreJefe
    FROM   Staging_Jardineria.tra.Empleado
    ORDER  BY ID_empleado;

    /*--- 5) DimEstadoPedido ---*/
    INSERT INTO dbo.DimEstadoPedido (Estado, EsVentaEfectiva)
    SELECT DISTINCT Estado, CASE WHEN Estado = N'Rechazado' THEN 0 ELSE 1 END
    FROM   Staging_Jardineria.tra.Ventas;

    /*--- 6) FactVentas ---*/
    INSERT INTO dbo.FactVentas (ID_detalle_pedido, ID_pedido, NumeroLinea, SK_Tiempo, SK_Cliente, SK_Producto, SK_Empleado, SK_Estado,
                                Cantidad, PrecioUnidad, TotalVenta, CostoTotal, MargenTotal, DiasEntrega, EntregaATiempo)
    SELECT v.ID_detalle_pedido, v.ID_pedido, v.NumeroLinea,
           CONVERT(INT, CONVERT(CHAR(8), v.FechaPedido, 112)),
           c.SK_Cliente, p.SK_Producto, e.SK_Empleado, s.SK_Estado,
           v.Cantidad, v.PrecioUnidad, v.TotalVenta, v.CostoTotal, v.MargenTotal, v.DiasEntrega, v.EntregaATiempo
    FROM   Staging_Jardineria.tra.Ventas v
    JOIN   dbo.DimCliente      c ON c.ID_cliente  = v.ID_cliente
    JOIN   dbo.DimProducto     p ON p.ID_producto = v.ID_producto
    JOIN   dbo.DimEmpleado     e ON e.ID_empleado = v.ID_empleado
    JOIN   dbo.DimEstadoPedido s ON s.Estado      = v.Estado
    ORDER  BY v.ID_detalle_pedido;

    COMMIT TRAN;
    PRINT N'Carga del Data Mart completada correctamente.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'ERROR en la carga: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

SELECT N'DimTiempo' AS Tabla, COUNT(*) AS Filas FROM dbo.DimTiempo UNION ALL
SELECT N'DimCliente',        COUNT(*) FROM dbo.DimCliente        UNION ALL
SELECT N'DimProducto',       COUNT(*) FROM dbo.DimProducto       UNION ALL
SELECT N'DimEmpleado',       COUNT(*) FROM dbo.DimEmpleado       UNION ALL
SELECT N'DimEstadoPedido',   COUNT(*) FROM dbo.DimEstadoPedido   UNION ALL
SELECT N'FactVentas',        COUNT(*) FROM dbo.FactVentas;
GO
