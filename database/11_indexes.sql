/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 11_indexes.sql
   Purpose: Nonclustered indexes that support the foreign-key joins and the
            filters used in 05-07 and the views/procedures.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04
   Status : statically checked only; not yet executed against SQL Server
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   What already has an index (no extra index needed)
   - Every PRIMARY KEY and UNIQUE constraint creates an index automatically.
   - Because the leading column of these unique keys is the foreign key,
     joins on the following columns are already supported:
       WeatherMeasurements.StationID      <- UQ (StationID, MeasuredAt)
       DailyWeatherSummary.StationID      <- UQ (StationID, SummaryDate)
       ClimateNormals.LocationID          <- UQ (LocationID, MonthNumber, ...)
       WeatherForecasts.LocationID        <- UQ (LocationID, SourceID, ...)
       AlertSubscriptions.UserID          <- UQ (UserID, LocationID, ...)
   - SQL Server does NOT index foreign-key columns automatically, so the
     remaining foreign keys get an index below.
   No performance figures are claimed; compare execution plans in SSMS
   (Include Actual Execution Plan) to see the effect on your data.
   --------------------------------------------------------------------- */

-- Foreign-key support ---------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherStations_LocationID' AND object_id = OBJECT_ID(N'dbo.WeatherStations'))
    CREATE NONCLUSTERED INDEX IX_WeatherStations_LocationID ON dbo.WeatherStations (LocationID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherStations_SourceID' AND object_id = OBJECT_ID(N'dbo.WeatherStations'))
    CREATE NONCLUSTERED INDEX IX_WeatherStations_SourceID ON dbo.WeatherStations (SourceID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ClimateNormals_SourceID' AND object_id = OBJECT_ID(N'dbo.ClimateNormals'))
    CREATE NONCLUSTERED INDEX IX_ClimateNormals_SourceID ON dbo.ClimateNormals (SourceID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherForecasts_SourceID' AND object_id = OBJECT_ID(N'dbo.WeatherForecasts'))
    CREATE NONCLUSTERED INDEX IX_WeatherForecasts_SourceID ON dbo.WeatherForecasts (SourceID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_AlertSubscriptions_LocationID' AND object_id = OBJECT_ID(N'dbo.AlertSubscriptions'))
    CREATE NONCLUSTERED INDEX IX_AlertSubscriptions_LocationID ON dbo.AlertSubscriptions (LocationID);

-- Query-driven indexes --------------------------------------------------
-- Alerts of a location filtered by status (FK + status filter in 06/07, vw_ActiveAlerts)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherAlerts_LocationID_Status' AND object_id = OBJECT_ID(N'dbo.WeatherAlerts'))
    CREATE NONCLUSTERED INDEX IX_WeatherAlerts_LocationID_Status
        ON dbo.WeatherAlerts (LocationID, AlertStatus) INCLUDE (AlertType, Severity);

-- Expiry job: find Active alerts that have passed their expiry (usp_ExpireAlerts)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherAlerts_Status_ExpiresAt' AND object_id = OBJECT_ID(N'dbo.WeatherAlerts'))
    CREATE NONCLUSTERED INDEX IX_WeatherAlerts_Status_ExpiresAt
        ON dbo.WeatherAlerts (AlertStatus, ExpiresAt);

-- Time-range scans across all stations (for example "all readings on 14 July")
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherMeasurements_MeasuredAt' AND object_id = OBJECT_ID(N'dbo.WeatherMeasurements'))
    CREATE NONCLUSTERED INDEX IX_WeatherMeasurements_MeasuredAt
        ON dbo.WeatherMeasurements (MeasuredAt) INCLUDE (StationID, TemperatureC, RainfallMm);

-- Date-based daily comparisons across stations (queries 35, 36 and vw_DailyClimateAnomaly)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DailyWeatherSummary_SummaryDate' AND object_id = OBJECT_ID(N'dbo.DailyWeatherSummary'))
    CREATE NONCLUSTERED INDEX IX_DailyWeatherSummary_SummaryDate
        ON dbo.DailyWeatherSummary (SummaryDate) INCLUDE (StationID, MaxTempC, MinTempC, TotalRainfallMm);

-- Forecast-versus-actual matching by forecast date (query 40, vw_ForecastVsActual)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_WeatherForecasts_ForecastDate' AND object_id = OBJECT_ID(N'dbo.WeatherForecasts'))
    CREATE NONCLUSTERED INDEX IX_WeatherForecasts_ForecastDate
        ON dbo.WeatherForecasts (ForecastDate) INCLUDE (LocationID, SourceID, PredictedMaxTempC);
GO

/* ---------------------------------------------------------------------
   Verification: list the indexes created by this script
   --------------------------------------------------------------------- */
SELECT t.name AS TableName, i.name AS IndexName, i.type_desc AS IndexType
FROM sys.indexes AS i
INNER JOIN sys.tables AS t ON t.object_id = i.object_id
WHERE i.name LIKE N'IX[_]%'
ORDER BY t.name, i.name;
GO
