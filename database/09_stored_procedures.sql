/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 09_stored_procedures.sql
   Purpose: Five stored procedures: history lookup, daily-summary rebuild,
            alert issuing, user subscription and alert expiry.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04
   Status : statically checked only; not yet executed against SQL Server
   Error numbers used with THROW: 50010-50049 (user-defined range).
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   usp_GetStationWeatherHistory
   Purpose : return a station's readings between two dates (inclusive).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_GetStationWeatherHistory
    @StationID INT,
    @StartDate DATE,
    @EndDate   DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF @StartDate > @EndDate
        THROW 50010, N'@StartDate must be on or before @EndDate.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.WeatherStations WHERE StationID = @StationID)
        THROW 50011, N'The station does not exist.', 1;

    SELECT m.MeasuredAt, m.TemperatureC, m.HumidityPct, m.PressureHPa,
           m.WindSpeedKmh, m.RainfallMm
    FROM dbo.WeatherMeasurements AS m
    WHERE m.StationID  = @StationID
      AND m.MeasuredAt >= @StartDate
      AND m.MeasuredAt <  DATEADD(DAY, 1, @EndDate)
    ORDER BY m.MeasuredAt;
END
GO

/* ---------------------------------------------------------------------
   usp_RebuildDailySummary
   Purpose : (re)compute one station-day of DailyWeatherSummary from the raw
             measurements. This is the single supported way to keep the
             derived summary table consistent with WeatherMeasurements.
   Notes   : MERGE updates an existing summary or inserts a new one, in one
             atomic statement. MeasurementCount becomes the number of raw
             readings found for that day.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_RebuildDailySummary
    @StationID   INT,
    @SummaryDate DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.WeatherStations WHERE StationID = @StationID)
        THROW 50012, N'The station does not exist.', 1;

    IF NOT EXISTS (SELECT 1
                   FROM dbo.WeatherMeasurements
                   WHERE StationID = @StationID
                     AND MeasuredAt >= @SummaryDate
                     AND MeasuredAt <  DATEADD(DAY, 1, @SummaryDate))
        THROW 50013, N'No measurements exist for this station and date.', 1;

    MERGE dbo.DailyWeatherSummary WITH (HOLDLOCK) AS tgt
    USING (
        SELECT @StationID                              AS StationID,
               @SummaryDate                            AS SummaryDate,
               MIN(m.TemperatureC)                     AS MinTempC,
               MAX(m.TemperatureC)                     AS MaxTempC,
               CAST(AVG(m.TemperatureC) AS DECIMAL(5,2))  AS AvgTempC,
               CAST(SUM(m.RainfallMm)   AS DECIMAL(7,2))  AS TotalRainfallMm,
               CAST(AVG(m.HumidityPct)  AS DECIMAL(5,2))  AS AvgHumidityPct,
               MAX(m.WindSpeedKmh)                     AS MaxWindSpeedKmh,
               CAST(COUNT(*) AS SMALLINT)              AS MeasurementCount
        FROM dbo.WeatherMeasurements AS m
        WHERE m.StationID  = @StationID
          AND m.MeasuredAt >= @SummaryDate
          AND m.MeasuredAt <  DATEADD(DAY, 1, @SummaryDate)
    ) AS src
        ON tgt.StationID = src.StationID AND tgt.SummaryDate = src.SummaryDate
    WHEN MATCHED THEN
        UPDATE SET MinTempC = src.MinTempC, MaxTempC = src.MaxTempC, AvgTempC = src.AvgTempC,
                   TotalRainfallMm = src.TotalRainfallMm, AvgHumidityPct = src.AvgHumidityPct,
                   MaxWindSpeedKmh = src.MaxWindSpeedKmh, MeasurementCount = src.MeasurementCount
    WHEN NOT MATCHED THEN
        INSERT (StationID, SummaryDate, MinTempC, MaxTempC, AvgTempC, TotalRainfallMm,
                AvgHumidityPct, MaxWindSpeedKmh, MeasurementCount)
        VALUES (src.StationID, src.SummaryDate, src.MinTempC, src.MaxTempC, src.AvgTempC,
                src.TotalRainfallMm, src.AvgHumidityPct, src.MaxWindSpeedKmh, src.MeasurementCount);

    SELECT SummaryID, StationID, SummaryDate, MinTempC, MaxTempC, AvgTempC,
           TotalRainfallMm, AvgHumidityPct, MaxWindSpeedKmh, MeasurementCount
    FROM dbo.DailyWeatherSummary
    WHERE StationID = @StationID AND SummaryDate = @SummaryDate;
END
GO

/* ---------------------------------------------------------------------
   usp_IssueAlert
   Purpose : create a new active alert that starts now and lasts the given
             number of hours; returns the new AlertID in @AlertID.
   Notes   : AlertType and Severity values are validated by the CHECK
             constraints of WeatherAlerts.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_IssueAlert
    @LocationID    INT,
    @AlertType     NVARCHAR(30),
    @Severity      NVARCHAR(15),
    @Title         NVARCHAR(150),
    @Description   NVARCHAR(500) = NULL,
    @DurationHours INT,
    @AlertID       INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @DurationHours NOT BETWEEN 1 AND 720
        THROW 50020, N'@DurationHours must be between 1 and 720.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Locations WHERE LocationID = @LocationID)
        THROW 50021, N'The location does not exist.', 1;

    INSERT INTO dbo.WeatherAlerts (LocationID, AlertType, Severity, Title, Description, ExpiresAt)
    VALUES (@LocationID, @AlertType, @Severity, @Title, @Description,
            DATEADD(HOUR, @DurationHours, SYSDATETIME()));

    SET @AlertID = CAST(SCOPE_IDENTITY() AS INT);
END
GO

/* ---------------------------------------------------------------------
   usp_SubscribeUser
   Purpose : subscribe a user to alerts for a location.
   Notes   : the unique key (UserID, LocationID, NotificationChannel) rejects
             duplicates; that engine error is translated to a clear message.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_SubscribeUser
    @UserID              INT,
    @LocationID          INT,
    @MinimumSeverity     NVARCHAR(15) = N'Warning',
    @NotificationChannel NVARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserID = @UserID)
        THROW 50030, N'The user does not exist.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Locations WHERE LocationID = @LocationID)
        THROW 50031, N'The location does not exist.', 1;

    BEGIN TRY
        INSERT INTO dbo.AlertSubscriptions (UserID, LocationID, MinimumSeverity, NotificationChannel)
        VALUES (@UserID, @LocationID, @MinimumSeverity, @NotificationChannel);

        SELECT CAST(SCOPE_IDENTITY() AS INT) AS NewSubscriptionID;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
        BEGIN
            THROW 50032, N'This user already has a subscription for this location and channel.', 1;
        END
        ELSE
        BEGIN
            THROW;
        END
    END CATCH
END
GO

/* ---------------------------------------------------------------------
   usp_ExpireAlerts
   Purpose : mark Active alerts whose expiry time has passed as Expired.
   Returns : the number of alerts changed.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_ExpireAlerts
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.WeatherAlerts
    SET AlertStatus = N'Expired'
    WHERE AlertStatus = N'Active'
      AND ExpiresAt <= SYSDATETIME();

    SELECT @@ROWCOUNT AS AlertsExpired;
END
GO

/* =====================================================================
   Execution examples
   Examples that change data run inside a transaction that is rolled back,
   so the dummy data stays unchanged.
   ===================================================================== */

-- 1) Read-only: readings of station 1 (Dhaka Agargaon) on 14 and 15 July 2026
EXEC dbo.usp_GetStationWeatherHistory @StationID = 1, @StartDate = '2026-07-14', @EndDate = '2026-07-15';
GO

-- 2) Rebuild the summary for station 1 on 15 July (no summary exists yet, so a row is inserted)
BEGIN TRANSACTION;
    EXEC dbo.usp_RebuildDailySummary @StationID = 1, @SummaryDate = '2026-07-15';
ROLLBACK TRANSACTION;
GO

-- 3) Issue a 12-hour heavy-rainfall warning for Dhaka and show the generated AlertID
DECLARE @NewAlertID INT;
BEGIN TRANSACTION;
    EXEC dbo.usp_IssueAlert @LocationID = 1, @AlertType = N'Heavy Rainfall', @Severity = N'Warning',
                            @Title = N'Heavy rainfall warning for Dhaka', @DurationHours = 12,
                            @AlertID = @NewAlertID OUTPUT;
    SELECT @NewAlertID AS NewAlertID;
ROLLBACK TRANSACTION;
GO

-- 4) Subscribe user 4 to Dhaka alerts by email, then show the duplicate-handling message
BEGIN TRANSACTION;
    EXEC dbo.usp_SubscribeUser @UserID = 4, @LocationID = 1, @MinimumSeverity = N'Watch', @NotificationChannel = N'Email';
    BEGIN TRY
        EXEC dbo.usp_SubscribeUser @UserID = 4, @LocationID = 1, @MinimumSeverity = N'Watch', @NotificationChannel = N'Email';
    END TRY
    BEGIN CATCH
        SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;
    END CATCH
ROLLBACK TRANSACTION;
GO

-- 5) Expire stale alerts and show the result inside a rolled-back transaction
BEGIN TRANSACTION;
    EXEC dbo.usp_ExpireAlerts;
    SELECT AlertID, AlertStatus FROM dbo.WeatherAlerts ORDER BY AlertID;
ROLLBACK TRANSACTION;
GO
