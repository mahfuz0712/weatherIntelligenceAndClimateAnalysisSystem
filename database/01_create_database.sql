/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 01_create_database.sql
   Purpose: Create the WeatherIntelligenceDB database (drops and recreates it if it exists).
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : SSMS or sqlcmd, in numeric order (01 -> 11)
   Status : statically checked only; not yet executed against SQL Server
   WARNING: this script DROPS an existing WeatherIntelligenceDB and all its data.
   ===================================================================== */
USE master;
GO

IF DB_ID(N'WeatherIntelligenceDB') IS NOT NULL
BEGIN
    ALTER DATABASE WeatherIntelligenceDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE WeatherIntelligenceDB;
END
GO

CREATE DATABASE WeatherIntelligenceDB;
GO

-- Quick check: the new database should be ONLINE
SELECT name, state_desc, collation_name
FROM sys.databases
WHERE name = N'WeatherIntelligenceDB';
GO
