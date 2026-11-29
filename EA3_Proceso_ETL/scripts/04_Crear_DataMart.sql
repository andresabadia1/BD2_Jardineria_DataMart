/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 04: Creación del Data Mart (modelo estrella) DataMart_Jardineria
  Tabla de hechos : FactVentas   (grano: una línea de pedido)
  Dimensiones     : DimTiempo, DimCliente, DimProducto, DimEmpleado, DimEstadoPedido
  IMPORTANTE: si su equipo definió otro modelo estrella en el proyecto de
  análisis, ajuste los nombres/columnas aquí y en el script 05.
==============================================================================*/
USE master;
GO
IF DB_ID(N'DataMart_Jardineria') IS NULL
    CREATE DATABASE DataMart_Jardineria;
GO
USE DataMart_Jardineria;
GO

DROP TABLE IF EXISTS dbo.FactVentas;
DROP TABLE IF EXISTS dbo.DimTiempo;
DROP TABLE IF EXISTS dbo.DimCliente;
DROP TABLE IF EXISTS dbo.DimProducto;
DROP TABLE IF EXISTS dbo.DimEmpleado;
DROP TABLE IF EXISTS dbo.DimEstadoPedido;
GO

CREATE TABLE dbo.DimTiempo (
    SK_Tiempo     INT         NOT NULL PRIMARY KEY,      -- AAAAMMDD
    Fecha         DATE        NOT NULL UNIQUE,
    Anio          SMALLINT    NOT NULL,
    Trimestre     TINYINT     NOT NULL,
    Mes           TINYINT     NOT NULL,
    NombreMes     VARCHAR(12) NOT NULL,
    AnioMes       CHAR(7)     NOT NULL,                  -- AAAA-MM
    Dia           TINYINT     NOT NULL,
    DiaSemana     TINYINT     NOT NULL,                  -- 1 = lunes ... 7 = domingo
    NombreDia     VARCHAR(12) NOT NULL,
    EsFinDeSemana BIT         NOT NULL
);

CREATE TABLE dbo.DimCliente (
    SK_Cliente     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_cliente     INT           NOT NULL UNIQUE,        -- clave de negocio (origen)
    NombreCliente  NVARCHAR(100) NOT NULL,
    NombreContacto NVARCHAR(100) NOT NULL,
    Ciudad         NVARCHAR(50)  NOT NULL,
    Region         NVARCHAR(50)  NOT NULL,
    Pais           NVARCHAR(50)  NOT NULL,
    LimiteCredito  NUMERIC(15,2) NULL
);

CREATE TABLE dbo.DimProducto (
    SK_Producto         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_producto         INT           NOT NULL UNIQUE,
    CodigoProducto      NVARCHAR(15)  NOT NULL,
    NombreProducto      NVARCHAR(100) NOT NULL,
    Categoria           NVARCHAR(50)  NOT NULL,
    Dimensiones         NVARCHAR(25)  NOT NULL,
    Proveedor           NVARCHAR(50)  NOT NULL,
    CantidadEnStock     SMALLINT      NOT NULL,
    PrecioVentaCatalogo NUMERIC(15,2) NOT NULL,
    PrecioProveedor     NUMERIC(15,2) NULL,
    MargenCatalogo      NUMERIC(15,2) NULL
);

CREATE TABLE dbo.DimEmpleado (
    SK_Empleado    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_empleado    INT           NOT NULL UNIQUE,
    NombreCompleto NVARCHAR(150) NOT NULL,
    Puesto         NVARCHAR(50)  NOT NULL,
    Email          NVARCHAR(100) NOT NULL,
    CodigoOficina  NVARCHAR(10)  NOT NULL,
    CiudadOficina  NVARCHAR(50)  NOT NULL,
    PaisOficina    NVARCHAR(50)  NOT NULL,
    NombreJefe     NVARCHAR(150) NOT NULL
);

CREATE TABLE dbo.DimEstadoPedido (
    SK_Estado       TINYINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Estado          NVARCHAR(15) NOT NULL UNIQUE,
    EsVentaEfectiva BIT          NOT NULL             -- 0 = Rechazado (no cuenta como venta)
);

CREATE TABLE dbo.FactVentas (
    SK_Venta          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_detalle_pedido INT           NOT NULL UNIQUE,  -- dimensión degenerada
    ID_pedido         INT           NOT NULL,         -- dimensión degenerada
    NumeroLinea       SMALLINT      NOT NULL,
    SK_Tiempo         INT           NOT NULL,         -- fecha del pedido
    SK_Cliente        INT           NOT NULL,
    SK_Producto       INT           NOT NULL,
    SK_Empleado       INT           NOT NULL,         -- representante de ventas del cliente
    SK_Estado         TINYINT       NOT NULL,
    Cantidad          INT           NOT NULL,
    PrecioUnidad      NUMERIC(15,2) NOT NULL,
    TotalVenta        NUMERIC(17,2) NOT NULL,
    CostoTotal        NUMERIC(17,2) NULL,
    MargenTotal       NUMERIC(17,2) NULL,
    DiasEntrega       INT           NULL,
    EntregaATiempo    BIT           NULL,
    CONSTRAINT FK_Fact_Tiempo   FOREIGN KEY (SK_Tiempo)   REFERENCES dbo.DimTiempo(SK_Tiempo),
    CONSTRAINT FK_Fact_Cliente  FOREIGN KEY (SK_Cliente)  REFERENCES dbo.DimCliente(SK_Cliente),
    CONSTRAINT FK_Fact_Producto FOREIGN KEY (SK_Producto) REFERENCES dbo.DimProducto(SK_Producto),
    CONSTRAINT FK_Fact_Empleado FOREIGN KEY (SK_Empleado) REFERENCES dbo.DimEmpleado(SK_Empleado),
    CONSTRAINT FK_Fact_Estado   FOREIGN KEY (SK_Estado)   REFERENCES dbo.DimEstadoPedido(SK_Estado)
);

CREATE INDEX IX_Fact_Producto ON dbo.FactVentas (SK_Producto) INCLUDE (Cantidad, TotalVenta);
CREATE INDEX IX_Fact_Tiempo   ON dbo.FactVentas (SK_Tiempo);
CREATE INDEX IX_Fact_Cliente  ON dbo.FactVentas (SK_Cliente);
GO

SELECT t.name AS Tabla_DataMart FROM sys.tables t ORDER BY t.name;
GO
