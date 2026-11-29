/* EA2 - Script 04: copias de seguridad (crear antes la carpeta C:\BK) */
BACKUP DATABASE Jardineria
TO DISK = 'C:\BK\Jardineria.bak'
WITH FORMAT, INIT, NAME = 'BK Jardineria completo';
GO
BACKUP DATABASE Staging_Jardineria
TO DISK = 'C:\BK\Staging_Jardineria.bak'
WITH FORMAT, INIT, NAME = 'BK Staging completo';
GO
