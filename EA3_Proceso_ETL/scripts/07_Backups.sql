/*==============================================================================
  EA3 - Proceso ETL Jardinería
  Script 07: Copias de seguridad (BK) de las tres bases de datos
  1) Cree la carpeta indicada en @ruta (ej. C:\Backups\EA3) antes de ejecutar.
  2) La cuenta del servicio de SQL Server debe tener permiso de escritura en ella.
==============================================================================*/
USE master;
GO
DECLARE @ruta NVARCHAR(260) = N'C:\Backups\EA3\';     -- <-- AJUSTAR
DECLARE @f1 NVARCHAR(300) = @ruta + N'Jardineria_EA3.bak';
DECLARE @f2 NVARCHAR(300) = @ruta + N'Staging_Jardineria_EA3.bak';
DECLARE @f3 NVARCHAR(300) = @ruta + N'DataMart_Jardineria_EA3.bak';

BACKUP DATABASE Jardineria          TO DISK = @f1 WITH INIT, CHECKSUM, STATS = 25, NAME = N'Jardineria - EA3';
BACKUP DATABASE Staging_Jardineria  TO DISK = @f2 WITH INIT, CHECKSUM, STATS = 25, NAME = N'Staging_Jardineria - EA3';
BACKUP DATABASE DataMart_Jardineria TO DISK = @f3 WITH INIT, CHECKSUM, STATS = 25, NAME = N'DataMart_Jardineria - EA3';

-- Verificar que los respaldos sean legibles
RESTORE VERIFYONLY FROM DISK = @f1 WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = @f2 WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = @f3 WITH CHECKSUM;
GO
