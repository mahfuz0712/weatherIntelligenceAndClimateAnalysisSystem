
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
