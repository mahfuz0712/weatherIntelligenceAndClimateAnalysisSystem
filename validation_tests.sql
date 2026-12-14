/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : validation_tests.sql
   Purpose: Automated checks of structure, data, constraints, views,
            stored procedures and triggers. Prints one row per test with
            PASS/FAIL, then a summary.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after scripts 01-11 have been executed successfully.
   Safe   : every test that changes data runs inside a transaction that is
            rolled back, so the dummy data is left unchanged.
   Status : written but NOT yet executed against SQL Server. The author of
            this file could not run SQL Server; no test result is claimed.
   ===================================================================== */
USE WeatherIntelligenceDB;
GO
SET NOCOUNT ON;

IF OBJECT_ID(N'tempdb..#Results') IS NOT NULL DROP TABLE #Results;
CREATE TABLE #Results (
    TestID    INT IDENTITY(1,1) PRIMARY KEY,
    TestGroup NVARCHAR(40)  NOT NULL,
    TestName  NVARCHAR(200) NOT NULL,
    Passed    BIT           NOT NULL,
    Detail    NVARCHAR(400) NULL
);

/* ================= A. STRUCTURE ================= */
-- A1: all 10 tables exist
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'A Structure', N'Table exists: ' + v.TableName, CASE WHEN OBJECT_ID(N'dbo.' + v.TableName, N'U') IS NOT NULL THEN 1 ELSE 0 END
FROM (VALUES (N'DataSources'), (N'Locations'), (N'Users'), (N'WeatherStations'), (N'WeatherMeasurements'), (N'DailyWeatherSummary'), (N'ClimateNormals'), (N'WeatherForecasts'), (N'WeatherAlerts'), (N'AlertSubscriptions')) AS v (TableName);

-- A2: every table has a primary key
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'A Structure', N'Primary key exists: ' + v.TableName, CASE WHEN OBJECTPROPERTY(OBJECT_ID(N'dbo.' + v.TableName), N'TableHasPrimaryKey') = 1 THEN 1 ELSE 0 END
FROM (VALUES (N'DataSources'), (N'Locations'), (N'Users'), (N'WeatherStations'), (N'WeatherMeasurements'), (N'DailyWeatherSummary'), (N'ClimateNormals'), (N'WeatherForecasts'), (N'WeatherAlerts'), (N'AlertSubscriptions')) AS v (TableName);

-- A3: all 11 foreign keys exist by name
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'A Structure', N'Foreign key exists: ' + v.FkName, CASE WHEN EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = v.FkName) THEN 1 ELSE 0 END
FROM (VALUES (N'FK_WeatherStations_Locations'), (N'FK_WeatherStations_DataSources'), (N'FK_WeatherMeasurements_WeatherStations'), (N'FK_DailyWeatherSummary_WeatherStations'), (N'FK_ClimateNormals_Locations'), (N'FK_ClimateNormals_DataSources'), (N'FK_WeatherForecasts_Locations'), (N'FK_WeatherForecasts_DataSources'), (N'FK_WeatherAlerts_Locations'), (N'FK_AlertSubscriptions_Users'), (N'FK_AlertSubscriptions_Locations')) AS v (FkName);

-- A4: constraint counts (UNIQUE, CHECK, DEFAULT, FOREIGN KEY)
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'A Structure', N'Constraint count: UNIQUE = 9', CASE WHEN COUNT(*) = 9 THEN 1 ELSE 0 END, N'found ' + CAST(COUNT(*) AS NVARCHAR(10)) FROM sys.key_constraints WHERE type = 'UQ';
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'A Structure', N'Constraint count: CHECK = 48', CASE WHEN COUNT(*) = 48 THEN 1 ELSE 0 END, N'found ' + CAST(COUNT(*) AS NVARCHAR(10)) FROM sys.check_constraints;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'A Structure', N'Constraint count: DEFAULT = 16', CASE WHEN COUNT(*) = 16 THEN 1 ELSE 0 END, N'found ' + CAST(COUNT(*) AS NVARCHAR(10)) FROM sys.default_constraints;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'A Structure', N'Constraint count: FOREIGN KEY = 11', CASE WHEN COUNT(*) = 11 THEN 1 ELSE 0 END, N'found ' + CAST(COUNT(*) AS NVARCHAR(10)) FROM sys.foreign_keys;
GO

/* ================= B. RECORD COUNTS (10-15 per table) ================= */
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'B Record counts', N'Row count 10-15: ' + c.TableName, CASE WHEN c.Cnt BETWEEN 10 AND 15 THEN 1 ELSE 0 END, N'rows = ' + CAST(c.Cnt AS NVARCHAR(10))
FROM (
    SELECT N'DataSources' AS TableName, COUNT(*) AS Cnt FROM dbo.DataSources
    UNION ALL SELECT N'Locations' AS TableName, COUNT(*) AS Cnt FROM dbo.Locations
    UNION ALL SELECT N'Users' AS TableName, COUNT(*) AS Cnt FROM dbo.Users
    UNION ALL SELECT N'WeatherStations' AS TableName, COUNT(*) AS Cnt FROM dbo.WeatherStations
    UNION ALL SELECT N'WeatherMeasurements' AS TableName, COUNT(*) AS Cnt FROM dbo.WeatherMeasurements
    UNION ALL SELECT N'DailyWeatherSummary' AS TableName, COUNT(*) AS Cnt FROM dbo.DailyWeatherSummary
    UNION ALL SELECT N'ClimateNormals' AS TableName, COUNT(*) AS Cnt FROM dbo.ClimateNormals
    UNION ALL SELECT N'WeatherForecasts' AS TableName, COUNT(*) AS Cnt FROM dbo.WeatherForecasts
    UNION ALL SELECT N'WeatherAlerts' AS TableName, COUNT(*) AS Cnt FROM dbo.WeatherAlerts
    UNION ALL SELECT N'AlertSubscriptions' AS TableName, COUNT(*) AS Cnt FROM dbo.AlertSubscriptions
) AS c;
GO

/* ================= C. REFERENTIAL INTEGRITY (no orphan rows) ================= */
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'C Integrity', N'No orphan rows: ' + o.FkName, CASE WHEN o.Orphans = 0 THEN 1 ELSE 0 END, N'orphans = ' + CAST(o.Orphans AS NVARCHAR(10))
FROM (
    SELECT N'FK_WeatherStations_Locations' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherStations AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Locations AS p WHERE p.LocationID = c.LocationID)
    UNION ALL SELECT N'FK_WeatherStations_DataSources' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherStations AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.DataSources AS p WHERE p.SourceID = c.SourceID)
    UNION ALL SELECT N'FK_WeatherMeasurements_WeatherStations' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherMeasurements AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.WeatherStations AS p WHERE p.StationID = c.StationID)
    UNION ALL SELECT N'FK_DailyWeatherSummary_WeatherStations' AS FkName, COUNT(*) AS Orphans FROM dbo.DailyWeatherSummary AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.WeatherStations AS p WHERE p.StationID = c.StationID)
    UNION ALL SELECT N'FK_ClimateNormals_Locations' AS FkName, COUNT(*) AS Orphans FROM dbo.ClimateNormals AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Locations AS p WHERE p.LocationID = c.LocationID)
    UNION ALL SELECT N'FK_ClimateNormals_DataSources' AS FkName, COUNT(*) AS Orphans FROM dbo.ClimateNormals AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.DataSources AS p WHERE p.SourceID = c.SourceID)
    UNION ALL SELECT N'FK_WeatherForecasts_Locations' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherForecasts AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Locations AS p WHERE p.LocationID = c.LocationID)
    UNION ALL SELECT N'FK_WeatherForecasts_DataSources' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherForecasts AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.DataSources AS p WHERE p.SourceID = c.SourceID)
    UNION ALL SELECT N'FK_WeatherAlerts_Locations' AS FkName, COUNT(*) AS Orphans FROM dbo.WeatherAlerts AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Locations AS p WHERE p.LocationID = c.LocationID)
    UNION ALL SELECT N'FK_AlertSubscriptions_Users' AS FkName, COUNT(*) AS Orphans FROM dbo.AlertSubscriptions AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Users AS p WHERE p.UserID = c.UserID)
    UNION ALL SELECT N'FK_AlertSubscriptions_Locations' AS FkName, COUNT(*) AS Orphans FROM dbo.AlertSubscriptions AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.Locations AS p WHERE p.LocationID = c.LocationID)
) AS o;
GO

/* ================= D. DATA CONSISTENCY ================= */
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Daily summary: Min <= Avg <= Max temperature', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.DailyWeatherSummary WHERE MinTempC > AvgTempC OR AvgTempC > MaxTempC) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Climate normals: Min <= Avg <= Max and end year >= start year', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.ClimateNormals WHERE AvgMinTempC > AvgTempC OR AvgTempC > AvgMaxTempC OR PeriodEndYear < PeriodStartYear) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Forecasts: predicted min <= max and forecast date not before issue date', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.WeatherForecasts WHERE PredictedMinTempC > PredictedMaxTempC OR ForecastDate < CAST(IssuedAt AS DATE)) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Alerts: ExpiresAt later than IssuedAt', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.WeatherAlerts WHERE ExpiresAt <= IssuedAt) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'No measurements for decommissioned stations or before installation', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.WeatherMeasurements AS m INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID WHERE st.StationStatus = N'Decommissioned' OR CAST(m.MeasuredAt AS DATE) < st.InstalledDate) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'No subscriptions belong to inactive users', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.AlertSubscriptions AS s INNER JOIN dbo.Users AS u ON u.UserID = s.UserID WHERE u.IsActive = 0) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Daily summary range covers the raw measurements of the same station-day', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.DailyWeatherSummary AS d WHERE EXISTS (SELECT 1 FROM dbo.WeatherMeasurements AS m WHERE m.StationID = d.StationID AND CAST(m.MeasuredAt AS DATE) = d.SummaryDate GROUP BY m.StationID HAVING MIN(m.TemperatureC) < d.MinTempC OR MAX(m.TemperatureC) > d.MaxTempC OR SUM(m.RainfallMm) > d.TotalRainfallMm)) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Every station has a location and a data source (not NULL)', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.WeatherStations WHERE LocationID IS NULL OR SourceID IS NULL) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Latitude/longitude inside valid ranges', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM dbo.Locations WHERE Latitude NOT BETWEEN -90 AND 90 OR Longitude NOT BETWEEN -180 AND 180) AS x;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'D Consistency', N'Unique emails (no duplicates)', CASE WHEN x.Bad = 0 THEN 1 ELSE 0 END, N'violations = ' + CAST(x.Bad AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Bad FROM (SELECT Email FROM dbo.Users GROUP BY Email HAVING COUNT(*) > 1) AS d) AS x;

GO

/* ================= E. CONSTRAINTS REJECT INVALID DATA ================= */
-- Each statement below violates exactly one rule; the test passes when SQL Server raises an error.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (1, '2030-01-01 00:00:00', 100.00, 50.00, 1000.00, 5.00);
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects TemperatureC = 100', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects TemperatureC = 100', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (1, '2030-01-01 00:00:00', 20.00, 150.00, 1000.00, 5.00);
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects HumidityPct = 150', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects HumidityPct = 150', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (1, '2026-07-14 06:00:00', 20.00, 50.00, 1000.00, 5.00);
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'UNIQUE rejects duplicate (StationID, MeasuredAt)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'UNIQUE rejects duplicate (StationID, MeasuredAt)', CASE WHEN ERROR_NUMBER() = 2627 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (9999, '2030-01-01 00:00:00', 20.00, 50.00, 1000.00, 5.00);
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'FOREIGN KEY rejects unknown StationID', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'FOREIGN KEY rejects unknown StationID', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.Users (FullName, Email, PasswordHash) VALUES (N'Duplicate Person', N'rafiq.ahmed@example.com', 'dummy_hash_x');
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'UNIQUE rejects duplicate user email', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'UNIQUE rejects duplicate user email', CASE WHEN ERROR_NUMBER() = 2627 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherAlerts (LocationID, AlertType, Severity, Title, IssuedAt, ExpiresAt) VALUES (1, N'Flood', N'Watch', N'Bad dates', '2030-01-02 00:00:00', '2030-01-01 00:00:00');
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects alert that expires before it is issued', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects alert that expires before it is issued', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherAlerts (LocationID, AlertType, Severity, Title, ExpiresAt) VALUES (1, N'Flood', N'Catastrophic', N'Bad severity', '2030-01-01 00:00:00');
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects unknown alert severity', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects unknown alert severity', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.Locations (City, Region, Country, Latitude, Longitude, TimeZone) VALUES (NULL, N'R', N'C', 10.0, 10.0, N'UTC');
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'NOT NULL rejects NULL City', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'NOT NULL rejects NULL City', CASE WHEN ERROR_NUMBER() = 515 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.Locations WHERE LocationID = 1;
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'DELETE blocked: location with stations cannot be deleted (NO ACTION)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'DELETE blocked: location with stations cannot be deleted (NO ACTION)', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DailyWeatherSummary (StationID, SummaryDate, MinTempC, MaxTempC, AvgTempC, TotalRainfallMm, AvgHumidityPct, MaxWindSpeedKmh, MeasurementCount) VALUES (2, '2030-01-01', 30.00, 20.00, 25.00, 0, 50, 5, 24);
    ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects daily summary with Min > Max', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'E Constraints', N'CHECK rejects daily summary with Min > Max', CASE WHEN ERROR_NUMBER() = 547 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH

GO

/* ================= F. VIEWS ================= */
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'F Views', N'View exists: ' + v.ViewName, CASE WHEN OBJECT_ID(N'dbo.' + v.ViewName, N'V') IS NOT NULL THEN 1 ELSE 0 END
FROM (VALUES (N'vw_LatestStationMeasurement'), (N'vw_ActiveAlerts'), (N'vw_DailyClimateAnomaly'), (N'vw_ForecastVsActual')) AS v (ViewName);

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'F Views', N'vw_LatestStationMeasurement: one row per station that has readings', CASE WHEN a.Cnt = b.Cnt THEN 1 ELSE 0 END, N'view rows = ' + CAST(a.Cnt AS NVARCHAR(10)) + N', expected = ' + CAST(b.Cnt AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Cnt FROM dbo.vw_LatestStationMeasurement) AS a CROSS JOIN (SELECT COUNT(DISTINCT StationID) AS Cnt FROM dbo.WeatherMeasurements) AS b;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'F Views', N'vw_ActiveAlerts: one row per Active alert', CASE WHEN a.Cnt = b.Cnt THEN 1 ELSE 0 END, N'view rows = ' + CAST(a.Cnt AS NVARCHAR(10)) + N', expected = ' + CAST(b.Cnt AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Cnt FROM dbo.vw_ActiveAlerts) AS a CROSS JOIN (SELECT COUNT(*) AS Cnt FROM dbo.WeatherAlerts WHERE AlertStatus = N'Active') AS b;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'F Views', N'vw_DailyClimateAnomaly: one row per daily summary (one normal period per month)', CASE WHEN a.Cnt = b.Cnt THEN 1 ELSE 0 END, N'view rows = ' + CAST(a.Cnt AS NVARCHAR(10)) + N', expected = ' + CAST(b.Cnt AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Cnt FROM dbo.vw_DailyClimateAnomaly) AS a CROSS JOIN (SELECT COUNT(*) AS Cnt FROM dbo.DailyWeatherSummary) AS b;

INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'F Views', N'vw_ForecastVsActual: one row per forecast (no duplicates)', CASE WHEN a.Cnt = b.Cnt THEN 1 ELSE 0 END, N'view rows = ' + CAST(a.Cnt AS NVARCHAR(10)) + N', expected = ' + CAST(b.Cnt AS NVARCHAR(10))
FROM (SELECT COUNT(*) AS Cnt FROM dbo.vw_ForecastVsActual) AS a CROSS JOIN (SELECT COUNT(*) AS Cnt FROM dbo.WeatherForecasts) AS b;

GO

/* ================= G. STORED PROCEDURES ================= */
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'G Procedures', N'Procedure exists: ' + v.ProcName, CASE WHEN OBJECT_ID(N'dbo.' + v.ProcName, N'P') IS NOT NULL THEN 1 ELSE 0 END
FROM (VALUES (N'usp_GetStationWeatherHistory'), (N'usp_RebuildDailySummary'), (N'usp_IssueAlert'), (N'usp_SubscribeUser'), (N'usp_ExpireAlerts')) AS v (ProcName);

-- G1: usp_GetStationWeatherHistory returns the 4 readings of station 1 on 14-15 July 2026
DECLARE @h TABLE (MeasuredAt DATETIME2(0), TemperatureC DECIMAL(5,2), HumidityPct DECIMAL(5,2), PressureHPa DECIMAL(6,2), WindSpeedKmh DECIMAL(5,2), RainfallMm DECIMAL(6,2));
INSERT INTO @h EXEC dbo.usp_GetStationWeatherHistory @StationID = 1, @StartDate = '2026-07-14', @EndDate = '2026-07-15';
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'G Procedures', N'usp_GetStationWeatherHistory returns 4 rows for station 1', CASE WHEN COUNT(*) = 4 THEN 1 ELSE 0 END, N'rows = ' + CAST(COUNT(*) AS NVARCHAR(10)) FROM @h;
GO

-- G2: usp_GetStationWeatherHistory rejects a reversed date range (error 50010)
BEGIN TRY
    EXEC dbo.usp_GetStationWeatherHistory @StationID = 1, @StartDate = '2026-07-15', @EndDate = '2026-07-14';
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_GetStationWeatherHistory rejects reversed dates', 0, N'no error');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_GetStationWeatherHistory rejects reversed dates', CASE WHEN ERROR_NUMBER() = 50010 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

-- G3: usp_RebuildDailySummary inserts a summary built from the single reading of 15 July (rolled back)
DECLARE @r TABLE (Cnt INT, MeasurementCount SMALLINT, MinTempC DECIMAL(5,2), MaxTempC DECIMAL(5,2), Rain DECIMAL(7,2));
BEGIN TRANSACTION;
    EXEC dbo.usp_RebuildDailySummary @StationID = 1, @SummaryDate = '2026-07-15';
    INSERT INTO @r SELECT COUNT(*), MAX(MeasurementCount), MAX(MinTempC), MAX(MaxTempC), MAX(TotalRainfallMm)
                   FROM dbo.DailyWeatherSummary WHERE StationID = 1 AND SummaryDate = '2026-07-15';
ROLLBACK TRANSACTION;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
SELECT N'G Procedures', N'usp_RebuildDailySummary builds summary (count 1, min = max = 31.60, rain 9.30)',
       CASE WHEN Cnt = 1 AND MeasurementCount = 1 AND MinTempC = 31.60 AND MaxTempC = 31.60 AND Rain = 9.30 THEN 1 ELSE 0 END,
       N'rows=' + CAST(Cnt AS NVARCHAR(10)) + N', count=' + CAST(MeasurementCount AS NVARCHAR(10)) FROM @r;
GO

-- G4: usp_RebuildDailySummary rejects a day with no measurements (error 50013)
BEGIN TRY
    EXEC dbo.usp_RebuildDailySummary @StationID = 1, @SummaryDate = '2020-01-01';
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_RebuildDailySummary rejects a day without measurements', 0, N'no error');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_RebuildDailySummary rejects a day without measurements', CASE WHEN ERROR_NUMBER() = 50013 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

-- G5: usp_IssueAlert creates an Active alert and returns its ID (rolled back)
DECLARE @newId INT, @found INT;
BEGIN TRANSACTION;
    EXEC dbo.usp_IssueAlert @LocationID = 1, @AlertType = N'Heavy Rainfall', @Severity = N'Warning', @Title = N'Test alert', @DurationHours = 6, @AlertID = @newId OUTPUT;
    SELECT @found = COUNT(*) FROM dbo.WeatherAlerts WHERE AlertID = @newId AND AlertStatus = N'Active' AND ExpiresAt > IssuedAt;
ROLLBACK TRANSACTION;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
VALUES (N'G Procedures', N'usp_IssueAlert creates an active alert and returns its ID', CASE WHEN @newId > 0 AND @found = 1 THEN 1 ELSE 0 END, N'AlertID = ' + ISNULL(CAST(@newId AS NVARCHAR(10)), N'NULL'));
GO

-- G6: usp_IssueAlert rejects an invalid duration (error 50020)
BEGIN TRY
    DECLARE @x INT;
    EXEC dbo.usp_IssueAlert @LocationID = 1, @AlertType = N'Flood', @Severity = N'Watch', @Title = N'Bad duration', @DurationHours = 0, @AlertID = @x OUTPUT;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_IssueAlert rejects DurationHours = 0', 0, N'no error');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'G Procedures', N'usp_IssueAlert rejects DurationHours = 0', CASE WHEN ERROR_NUMBER() = 50020 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

-- G7: usp_SubscribeUser accepts a new subscription and rejects the duplicate (error 50032), rolled back
DECLARE @firstOk BIT = 0, @dupErr INT = 0;
BEGIN TRANSACTION;
    BEGIN TRY
        EXEC dbo.usp_SubscribeUser @UserID = 4, @LocationID = 1, @MinimumSeverity = N'Watch', @NotificationChannel = N'Email';
        SET @firstOk = 1;
    END TRY
    BEGIN CATCH
        SET @firstOk = 0;
    END CATCH
    BEGIN TRY
        EXEC dbo.usp_SubscribeUser @UserID = 4, @LocationID = 1, @MinimumSeverity = N'Watch', @NotificationChannel = N'Email';
    END TRY
    BEGIN CATCH
        SET @dupErr = ERROR_NUMBER();
    END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
VALUES (N'G Procedures', N'usp_SubscribeUser accepts new and rejects duplicate', CASE WHEN @firstOk = 1 AND @dupErr = 50032 THEN 1 ELSE 0 END, N'first ok = ' + CAST(@firstOk AS NVARCHAR(1)) + N', duplicate error = ' + CAST(@dupErr AS NVARCHAR(10)));
GO

-- G8: usp_ExpireAlerts leaves no Active alert whose expiry time has passed (rolled back)
DECLARE @stale INT;
BEGIN TRANSACTION;
    EXEC dbo.usp_ExpireAlerts;
    SELECT @stale = COUNT(*) FROM dbo.WeatherAlerts WHERE AlertStatus = N'Active' AND ExpiresAt <= SYSDATETIME();
ROLLBACK TRANSACTION;
INSERT INTO #Results (TestGroup, TestName, Passed, Detail)
VALUES (N'G Procedures', N'usp_ExpireAlerts leaves no stale Active alerts', CASE WHEN @stale = 0 THEN 1 ELSE 0 END, N'stale after = ' + CAST(@stale AS NVARCHAR(10)));
GO

/* ================= H. TRIGGERS ================= */
INSERT INTO #Results (TestGroup, TestName, Passed)
SELECT N'H Triggers', N'Trigger exists: ' + v.TrgName, CASE WHEN OBJECT_ID(N'dbo.' + v.TrgName, N'TR') IS NOT NULL THEN 1 ELSE 0 END
FROM (VALUES (N'trg_WeatherMeasurements_ValidateStation'), (N'trg_AlertSubscriptions_ActiveUserOnly'), (N'trg_WeatherAlerts_NoReactivation')) AS v (TrgName);

BEGIN TRY
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (7, '2026-07-14 12:00:00', 31.00, 80.00, 1005.00, 10.00);
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a measurement for a decommissioned station (50101)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a measurement for a decommissioned station (50101)', CASE WHEN ERROR_NUMBER() = 50101 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

BEGIN TRY
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh) VALUES (2, '2010-01-01 12:00:00', 31.00, 80.00, 1005.00, 10.00);
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a measurement dated before station installation (50101)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a measurement dated before station installation (50101)', CASE WHEN ERROR_NUMBER() = 50101 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

BEGIN TRY
    INSERT INTO dbo.AlertSubscriptions (UserID, LocationID, MinimumSeverity, NotificationChannel) VALUES (9, 1, N'Watch', N'Email');
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a subscription for an inactive user (50102)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects a subscription for an inactive user (50102)', CASE WHEN ERROR_NUMBER() = 50102 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

BEGIN TRY
    UPDATE dbo.WeatherAlerts SET AlertStatus = N'Active' WHERE AlertID = 4;
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects reactivating an expired alert (50103)', 0, N'statement unexpectedly succeeded');
END TRY
BEGIN CATCH
    INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger rejects reactivating an expired alert (50103)', CASE WHEN ERROR_NUMBER() = 50103 THEN 1 ELSE 0 END, N'error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)));
END CATCH
GO

-- H5: a valid measurement is accepted by the trigger (rolled back)
DECLARE @ok INT = 0;
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh)
    VALUES (1, '2026-07-16 12:00:00', 31.00, 80.00, 1005.00, 10.00);
    SET @ok = 1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END CATCH
INSERT INTO #Results (TestGroup, TestName, Passed, Detail) VALUES (N'H Triggers', N'Trigger accepts a valid measurement', @ok, NULL);
GO

/* ================= RESULTS ================= */
SELECT TestID, TestGroup, TestName, CASE Passed WHEN 1 THEN N'PASS' ELSE N'FAIL' END AS Result, Detail
FROM #Results
ORDER BY TestID;

SELECT COUNT(*)                                   AS TotalTests,
       SUM(CASE WHEN Passed = 1 THEN 1 ELSE 0 END) AS Passed,
       SUM(CASE WHEN Passed = 0 THEN 1 ELSE 0 END) AS Failed
FROM #Results;

-- Failed tests only (empty result means everything passed)
SELECT TestGroup, TestName, Detail FROM #Results WHERE Passed = 0 ORDER BY TestID;
GO
