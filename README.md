# Evidencia de aprendizaje 4. Proyecto integrador - Repositorio de todas las actividades

Repositorio con todas las evidencias del proyecto de la base de datos Jardinería, incluidas las pruebas de verificación de calidad de datos.

**Autor:** Daiver Andrés Abadia Romaña  
**Institución:** Institución Universitaria Digital de Antioquia  
**Materia:** Bases de Datos II  
**Tutora:** Carolina Márquez  
**Motor de base de datos:** SQL Server 2016 o superior (SSMS)  

## Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| `EA1_Modelo_Estrella/` | Informe con el diseño del modelo estrella |
| `EA2_Staging/` | Scripts de staging (`scripts/`), informe (`documentos/`) y copias de seguridad (`backups/`) |
| `EA3_Proceso_ETL/` | Scripts del proceso ETL, del 00 al 07 (`scripts/`), e informe (`documentos/`) |
| `EA4_Pruebas_Calidad/` | Pruebas de calidad de datos y sus resultados |

## Pruebas de calidad de datos

El script `EA4_Pruebas_Calidad/01_Pruebas_Calidad_Datos.sql` ejecuta 54 pruebas sobre `DataMart_Jardineria`, agrupadas por dimensión de calidad: completitud, unicidad, integridad referencial, validez, consistencia, conciliación entre origen y Data Mart, hallazgos del origen y reglas de negocio.

Resultado de la ejecución (ver `Resultados_Pruebas_Calidad.csv`):

- Ninguna prueba crítica falló.
- Hay 9 advertencias informativas, que corresponden a limitaciones de los datos originales (por ejemplo, productos sin precio de proveedor o líneas de pedido repetidas en el origen).

### Cómo ejecutarlas

1. Restaurar o crear las bases `Jardineria`, `Staging_Jardineria` y `DataMart_Jardineria` con los scripts de EA2 y EA3.
2. Abrir `01_Pruebas_Calidad_Datos.sql` en SSMS.
3. Ejecutar el script completo (F5). Muestra tres tablas: detalle, resumen por dimensión y lista de pruebas que requieren atención.

## Orden de ejecución de los scripts de EA3

`00` (base origen) -> `01` -> `02` -> `03` (staging) -> `04` -> `05` (Data Mart) -> `06` (validación y análisis) -> `07` (backups).
