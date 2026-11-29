/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 03: TRANSFORMACIÓN dentro de Staging_Jardineria (esquema tra)
  Técnicas aplicadas:
    - Limpieza: espacios, comillas escapadas, texto con codificación errónea,
                vacíos -> valores por defecto.
    - Normalización: nombres de país (inglés/español) a un único estándar.
    - Enriquecimiento: nombre completo, margen, total de línea, días de entrega.
  Resultado: tablas tra.* listas para cargar el Data Mart (script 05).
==============================================================================*/
USE Staging_Jardineria;
GO
IF SCHEMA_ID(N'tra') IS NULL EXEC(N'CREATE SCHEMA tra');
GO

/*---------------------- Función de limpieza de texto -------------------------*/
CREATE OR ALTER FUNCTION tra.fn_LimpiarTexto (@t NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
    IF @t IS NULL RETURN NULL;

    -- 1) Texto con codificación errónea (UTF-8 leído como Windows-1252)
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(194) + NCHAR(170),  NCHAR(170));   -- Âª -> ª
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(195) + NCHAR(8220), NCHAR(211));   -- Ã“ -> Ó
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(195) + NCHAR(167),  NCHAR(231));   -- Ã§ -> ç
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(195) + NCHAR(168),  NCHAR(232));   -- Ã¨ -> è
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(195) + NCHAR(160),  NCHAR(225));   -- Ã + espacio duro -> á
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(194) + NCHAR(8216), NCHAR(8216));  -- Â‘ -> ‘
    SET @t = REPLACE(@t COLLATE Latin1_General_BIN2, NCHAR(194) + NCHAR(8217), NCHAR(8217));  -- Â’ -> ’

    -- 2) Comillas escapadas con barra invertida:  \"  ->  "
    SET @t = REPLACE(@t, N'\"', N'"');

    -- 3) Saltos de línea y tabulaciones -> espacio
    SET @t = REPLACE(REPLACE(REPLACE(@t, NCHAR(13), N' '), NCHAR(10), N' '), NCHAR(9), N' ');

    -- 4) Recorte y colapso de espacios múltiples
    SET @t = LTRIM(RTRIM(@t));
    SET @t = REPLACE(REPLACE(REPLACE(@t, N'  ', N' ' + NCHAR(7)), NCHAR(7) + N' ', N''), NCHAR(7), N'');

    RETURN NULLIF(@t, N'');   -- cadena vacía -> NULL
END;
GO

/*---------------------- Función de normalización de país ---------------------*/
CREATE OR ALTER FUNCTION tra.fn_NormalizarPais (@p NVARCHAR(100))
RETURNS NVARCHAR(100)
AS
BEGIN
    RETURN CASE LOWER(LTRIM(RTRIM(@p)))
        WHEN N'spain'          THEN N'España'
        WHEN N'españa'        THEN N'España'
        WHEN N'usa'            THEN N'Estados Unidos'
        WHEN N'eeuu'           THEN N'Estados Unidos'
        WHEN N'france'         THEN N'Francia'
        WHEN N'francia'        THEN N'Francia'
        WHEN N'australia'      THEN N'Australia'
        WHEN N'united kingdom' THEN N'Reino Unido'
        WHEN N'inglaterra'     THEN N'Reino Unido'
        WHEN N'japón'         THEN N'Japón'
        WHEN N'japon'          THEN N'Japón'
        ELSE ISNULL(NULLIF(LTRIM(RTRIM(@p)), N''), N'Sin país')
    END;
END;
GO

/*----------------------------- tra.Producto ----------------------------------*/
DROP TABLE IF EXISTS tra.Producto;
SELECT
    p.ID_producto,
    UPPER(LTRIM(RTRIM(p.CodigoProducto)))                                                    AS CodigoProducto,
    CAST(tra.fn_LimpiarTexto(p.nombre) AS NVARCHAR(100))                                     AS NombreProducto,
    ISNULL(CAST(tra.fn_LimpiarTexto(c.Desc_Categoria) AS NVARCHAR(50)), N'Sin categoría')    AS Categoria,
    ISNULL(CAST(tra.fn_LimpiarTexto(p.dimensiones)    AS NVARCHAR(25)), N'N/D')              AS Dimensiones,
    ISNULL(CAST(tra.fn_LimpiarTexto(p.proveedor)      AS NVARCHAR(50)), N'Sin proveedor')    AS Proveedor,
    p.cantidad_en_stock                                                                       AS CantidadEnStock,
    p.precio_venta                                                                            AS PrecioVentaCatalogo,
    NULLIF(p.precio_proveedor, 0)                                                             AS PrecioProveedor,      -- 0 = costo no registrado
    CAST(p.precio_venta - NULLIF(p.precio_proveedor, 0) AS NUMERIC(15,2))                     AS MargenCatalogo
INTO tra.Producto
FROM ext.producto p
LEFT JOIN ext.Categoria_producto c ON c.Id_Categoria = p.Categoria;

/*----------------------------- tra.Cliente -----------------------------------*/
DROP TABLE IF EXISTS tra.Cliente;
SELECT
    c.ID_cliente,
    CAST(tra.fn_LimpiarTexto(c.nombre_cliente) AS NVARCHAR(100))                                         AS NombreCliente,
    ISNULL(CAST(tra.fn_LimpiarTexto(LTRIM(RTRIM(ISNULL(c.nombre_contacto, N'') + N' ' + ISNULL(c.apellido_contacto, N'')))) AS NVARCHAR(100)), N'Sin contacto') AS NombreContacto,
    ISNULL(CAST(tra.fn_LimpiarTexto(c.ciudad) AS NVARCHAR(50)), N'Sin ciudad')                           AS Ciudad,
    ISNULL(CAST(tra.fn_LimpiarTexto(c.region) AS NVARCHAR(50)), N'Sin región')                           AS Region,
    CAST(tra.fn_NormalizarPais(c.pais) AS NVARCHAR(50))                                                  AS Pais,
    c.limite_credito                                                                                     AS LimiteCredito,
    c.ID_empleado_rep_ventas                                                                             AS ID_empleado_rep
INTO tra.Cliente
FROM ext.cliente c;

/*----------------------------- tra.Empleado ----------------------------------*/
DROP TABLE IF EXISTS tra.Empleado;
SELECT
    e.ID_empleado,
    CAST(tra.fn_LimpiarTexto(e.nombre + N' ' + e.apellido1 + ISNULL(N' ' + NULLIF(LTRIM(RTRIM(e.apellido2)), N''), N'')) AS NVARCHAR(150)) AS NombreCompleto,
    ISNULL(CAST(tra.fn_LimpiarTexto(e.puesto) AS NVARCHAR(50)), N'Sin puesto')   AS Puesto,
    LOWER(LTRIM(RTRIM(e.email)))                                                  AS Email,
    CAST(o.Descripcion AS NVARCHAR(10))                                           AS CodigoOficina,
    CAST(tra.fn_LimpiarTexto(o.ciudad) AS NVARCHAR(50))                           AS CiudadOficina,
    CAST(tra.fn_NormalizarPais(o.pais) AS NVARCHAR(50))                           AS PaisOficina,
    ISNULL(CAST(tra.fn_LimpiarTexto(j.nombre + N' ' + j.apellido1) AS NVARCHAR(150)), N'Sin jefe (dirección general)') AS NombreJefe
INTO tra.Empleado
FROM ext.empleado e
JOIN ext.oficina  o ON o.ID_oficina  = e.ID_oficina
LEFT JOIN ext.empleado j ON j.ID_empleado = e.ID_jefe;

/*------------------- tra.Ventas (grano: una línea de pedido) -----------------*/
DROP TABLE IF EXISTS tra.Ventas;
SELECT
    d.ID_detalle_pedido,
    d.ID_pedido,
    d.numero_linea                                                    AS NumeroLinea,
    p.ID_cliente,
    d.ID_producto,
    cl.ID_empleado_rep_ventas                                         AS ID_empleado,
    p.fecha_pedido                                                    AS FechaPedido,
    p.fecha_esperada                                                  AS FechaEsperada,
    CASE WHEN p.fecha_entrega >= p.fecha_pedido THEN p.fecha_entrega END AS FechaEntrega,   -- entrega anterior al pedido = dato inválido
    CAST(LTRIM(RTRIM(p.estado)) AS NVARCHAR(15))                      AS Estado,
    d.cantidad                                                        AS Cantidad,
    d.precio_unidad                                                   AS PrecioUnidad,
    CAST(d.cantidad * d.precio_unidad AS NUMERIC(17,2))               AS TotalVenta,
    CAST(d.cantidad * pr.PrecioProveedor AS NUMERIC(17,2))           AS CostoTotal,    -- NULL si el costo no está registrado
    CAST(d.cantidad * (d.precio_unidad - pr.PrecioProveedor) AS NUMERIC(17,2)) AS MargenTotal,
    CASE WHEN p.fecha_entrega >= p.fecha_pedido
         THEN DATEDIFF(DAY, p.fecha_pedido, p.fecha_entrega) END      AS DiasEntrega,
    CASE WHEN p.fecha_entrega >= p.fecha_pedido
         THEN CASE WHEN p.fecha_entrega <= p.fecha_esperada THEN 1 ELSE 0 END END AS EntregaATiempo
INTO tra.Ventas
FROM ext.detalle_pedido d
JOIN ext.pedido   p  ON p.ID_pedido   = d.ID_pedido
JOIN ext.cliente  cl ON cl.ID_cliente = p.ID_cliente
JOIN tra.Producto pr ON pr.ID_producto = d.ID_producto;
GO

/*--------------- Bitácora de calidad de datos (evidencia del informe) --------*/
DROP TABLE IF EXISTS tra.LogCalidad;
CREATE TABLE tra.LogCalidad (
    ID                 INT IDENTITY(1,1) PRIMARY KEY,
    Tabla              NVARCHAR(50)  NOT NULL,
    Regla              NVARCHAR(200) NOT NULL,
    RegistrosAfectados INT           NOT NULL,
    Tratamiento        NVARCHAR(300) NOT NULL
);

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'cliente', N'Región vacía o nula', COUNT(*), N'Se reemplaza por "Sin región"'
FROM ext.cliente WHERE NULLIF(LTRIM(RTRIM(region)), N'') IS NULL;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'producto', N'Nombre con espacios sobrantes, comillas escapadas o codificación errónea', COUNT(*),
       N'Se limpia con tra.fn_LimpiarTexto (recorte, colapso de espacios, \" -> ", Âª -> ª, Ã“ -> Ó)'
FROM ext.producto
WHERE ISNULL(tra.fn_LimpiarTexto(nombre), N'') COLLATE Latin1_General_BIN2 <> nombre COLLATE Latin1_General_BIN2;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'producto', N'Dimensiones vacías', COUNT(*), N'Se reemplaza por "N/D"'
FROM ext.producto WHERE NULLIF(LTRIM(RTRIM(dimensiones)), N'') IS NULL;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'producto', N'precio_proveedor = 0 (costo no registrado)', COUNT(*),
       N'Se convierte a NULL; el margen de esos productos queda sin calcular'
FROM ext.producto WHERE precio_proveedor = 0;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'cliente / oficina', N'Países con nombres mezclados (inglés/español)', COUNT(DISTINCT x.pais),
       N'Se normalizan a un estándar con tra.fn_NormalizarPais (p. ej. USA/EEUU -> Estados Unidos)'
FROM (SELECT pais FROM ext.cliente UNION SELECT pais FROM ext.oficina) x;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'pedido', N'fecha_entrega anterior a fecha_pedido', COUNT(*),
       N'La fecha de entrega se invalida (NULL); DiasEntrega y EntregaATiempo quedan sin calcular'
FROM ext.pedido WHERE fecha_entrega < fecha_pedido;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'pedido', N'Pedidos sin líneas de detalle', COUNT(*),
       N'No generan filas en el hecho (no tienen producto ni importe)'
FROM ext.pedido p WHERE NOT EXISTS (SELECT 1 FROM ext.detalle_pedido d WHERE d.ID_pedido = p.ID_pedido);

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'detalle_pedido', N'precio_unidad distinto del precio de catálogo', COUNT(*),
       N'Se conserva precio_unidad de la línea (precio realmente cobrado)'
FROM ext.detalle_pedido d JOIN ext.producto p ON p.ID_producto = d.ID_producto
WHERE d.precio_unidad <> p.precio_venta;

INSERT INTO tra.LogCalidad (Tabla, Regla, RegistrosAfectados, Tratamiento)
SELECT N'producto', N'Productos sin ventas registradas', COUNT(*),
       N'Se mantienen en la dimensión (permiten analizar el catálogo sin movimiento)'
FROM ext.producto p WHERE NOT EXISTS (SELECT 1 FROM ext.detalle_pedido d WHERE d.ID_producto = p.ID_producto);

SELECT * FROM tra.LogCalidad ORDER BY ID;
GO

/*------------------------ Verificación de la transformación ------------------*/
SELECT N'tra.Producto' AS Tabla, COUNT(*) AS Filas FROM tra.Producto UNION ALL
SELECT N'tra.Cliente',  COUNT(*) FROM tra.Cliente  UNION ALL
SELECT N'tra.Empleado', COUNT(*) FROM tra.Empleado UNION ALL
SELECT N'tra.Ventas',   COUNT(*) FROM tra.Ventas;

-- Muestra: nombres antes y después de la limpieza
SELECT TOP (10) p.ID_producto, p.nombre AS Nombre_Original, t.NombreProducto AS Nombre_Limpio
FROM ext.producto p JOIN tra.Producto t ON t.ID_producto = p.ID_producto
WHERE p.nombre COLLATE Latin1_General_BIN2 <> t.NombreProducto COLLATE Latin1_General_BIN2;
GO
