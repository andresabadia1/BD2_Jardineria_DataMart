/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 02: EXTRACCIÓN  Jardineria (origen)  ->  Staging_Jardineria
  Estrategia: carga completa (full refresh) dentro de una transacción.
  La extracción no transforma datos: copia tal cual para poder auditar.
==============================================================================*/
USE Staging_Jardineria;
GO
SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRAN;

    /* 1) Vaciar staging (de hijas a padres) */
    DELETE FROM ext.pago;
    DELETE FROM ext.detalle_pedido;
    DELETE FROM ext.pedido;
    DELETE FROM ext.producto;
    DELETE FROM ext.Categoria_producto;
    DELETE FROM ext.cliente;
    DELETE FROM ext.empleado;
    DELETE FROM ext.oficina;

    /* 2) Extraer (de padres a hijas) */
    INSERT INTO ext.oficina (ID_oficina, Descripcion, ciudad, pais, region, codigo_postal, telefono, linea_direccion1, linea_direccion2)
    SELECT ID_oficina, Descripcion, ciudad, pais, region, codigo_postal, telefono, linea_direccion1, linea_direccion2
    FROM   Jardineria.dbo.oficina;

    INSERT INTO ext.empleado (ID_empleado, nombre, apellido1, apellido2, extension, email, ID_oficina, ID_jefe, puesto)
    SELECT ID_empleado, nombre, apellido1, apellido2, extension, email, ID_oficina, ID_jefe, puesto
    FROM   Jardineria.dbo.empleado;

    INSERT INTO ext.Categoria_producto (Id_Categoria, Desc_Categoria, descripcion_texto, descripcion_html, imagen)
    SELECT Id_Categoria, Desc_Categoria, CAST(descripcion_texto AS VARCHAR(MAX)), CAST(descripcion_html AS VARCHAR(MAX)), imagen
    FROM   Jardineria.dbo.Categoria_producto;

    INSERT INTO ext.cliente (ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, fax, linea_direccion1, linea_direccion2, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito)
    SELECT ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, fax, linea_direccion1, linea_direccion2, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito
    FROM   Jardineria.dbo.cliente;

    INSERT INTO ext.pedido (ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, comentarios, ID_cliente)
    SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, CAST(comentarios AS VARCHAR(MAX)), ID_cliente
    FROM   Jardineria.dbo.pedido;

    INSERT INTO ext.producto (ID_producto, CodigoProducto, nombre, Categoria, dimensiones, proveedor, descripcion, cantidad_en_stock, precio_venta, precio_proveedor)
    SELECT ID_producto, CodigoProducto, nombre, Categoria, dimensiones, proveedor, CAST(descripcion AS VARCHAR(MAX)), cantidad_en_stock, precio_venta, precio_proveedor
    FROM   Jardineria.dbo.producto;

    INSERT INTO ext.detalle_pedido (ID_detalle_pedido, ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
    SELECT ID_detalle_pedido, ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
    FROM   Jardineria.dbo.detalle_pedido;

    INSERT INTO ext.pago (ID_pago, ID_cliente, forma_pago, id_transaccion, fecha_pago, total)
    SELECT ID_pago, ID_cliente, forma_pago, id_transaccion, fecha_pago, total
    FROM   Jardineria.dbo.pago;

    COMMIT TRAN;
    PRINT N'Extracción completada correctamente.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'ERROR en la extracción: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO

/*==============================================================================
  VERIFICACIÓN 1: conteo de filas origen vs. staging
==============================================================================*/
SELECT x.Tabla, x.Filas_Origen, x.Filas_Staging,
       CASE WHEN x.Filas_Origen = x.Filas_Staging THEN N'OK' ELSE N'REVISAR' END AS Resultado
FROM (
    SELECT N'oficina'            AS Tabla, (SELECT COUNT(*) FROM Jardineria.dbo.oficina)            AS Filas_Origen, (SELECT COUNT(*) FROM ext.oficina)            AS Filas_Staging UNION ALL
    SELECT N'empleado',                    (SELECT COUNT(*) FROM Jardineria.dbo.empleado),                         (SELECT COUNT(*) FROM ext.empleado)            UNION ALL
    SELECT N'Categoria_producto',          (SELECT COUNT(*) FROM Jardineria.dbo.Categoria_producto),               (SELECT COUNT(*) FROM ext.Categoria_producto)  UNION ALL
    SELECT N'cliente',                     (SELECT COUNT(*) FROM Jardineria.dbo.cliente),                          (SELECT COUNT(*) FROM ext.cliente)             UNION ALL
    SELECT N'pedido',                      (SELECT COUNT(*) FROM Jardineria.dbo.pedido),                           (SELECT COUNT(*) FROM ext.pedido)              UNION ALL
    SELECT N'producto',                    (SELECT COUNT(*) FROM Jardineria.dbo.producto),                         (SELECT COUNT(*) FROM ext.producto)            UNION ALL
    SELECT N'detalle_pedido',              (SELECT COUNT(*) FROM Jardineria.dbo.detalle_pedido),                   (SELECT COUNT(*) FROM ext.detalle_pedido)      UNION ALL
    SELECT N'pago',                        (SELECT COUNT(*) FROM Jardineria.dbo.pago),                             (SELECT COUNT(*) FROM ext.pago)
) x;

/*==============================================================================
  VERIFICACIÓN 2: totales de control (sumas) origen vs. staging
==============================================================================*/
SELECT N'SUM(cantidad * precio_unidad)' AS Control,
       (SELECT SUM(cantidad * precio_unidad) FROM Jardineria.dbo.detalle_pedido) AS Origen,
       (SELECT SUM(cantidad * precio_unidad) FROM ext.detalle_pedido)            AS Staging
UNION ALL
SELECT N'SUM(cantidad)',
       (SELECT SUM(cantidad) FROM Jardineria.dbo.detalle_pedido),
       (SELECT SUM(cantidad) FROM ext.detalle_pedido)
UNION ALL
SELECT N'SUM(pago.total)',
       (SELECT SUM(total) FROM Jardineria.dbo.pago),
       (SELECT SUM(total) FROM ext.pago);

/*==============================================================================
  VERIFICACIÓN 3: integridad referencial en staging (todos deben dar 0)
==============================================================================*/
SELECT N'detalle_pedido sin pedido'  AS Regla, COUNT(*) AS Huerfanos FROM ext.detalle_pedido d LEFT JOIN ext.pedido   p ON p.ID_pedido   = d.ID_pedido   WHERE p.ID_pedido   IS NULL UNION ALL
SELECT N'detalle_pedido sin producto',        COUNT(*)               FROM ext.detalle_pedido d LEFT JOIN ext.producto o ON o.ID_producto = d.ID_producto WHERE o.ID_producto IS NULL UNION ALL
SELECT N'pedido sin cliente',                 COUNT(*)               FROM ext.pedido p         LEFT JOIN ext.cliente  c ON c.ID_cliente  = p.ID_cliente  WHERE c.ID_cliente  IS NULL UNION ALL
SELECT N'producto sin categoría',             COUNT(*)               FROM ext.producto p       LEFT JOIN ext.Categoria_producto c ON c.Id_Categoria = p.Categoria WHERE c.Id_Categoria IS NULL UNION ALL
SELECT N'cliente sin representante',          COUNT(*)               FROM ext.cliente c        LEFT JOIN ext.empleado e ON e.ID_empleado = c.ID_empleado_rep_ventas WHERE e.ID_empleado IS NULL UNION ALL
SELECT N'empleado sin oficina',               COUNT(*)               FROM ext.empleado e       LEFT JOIN ext.oficina  o ON o.ID_oficina  = e.ID_oficina  WHERE o.ID_oficina  IS NULL;
GO
