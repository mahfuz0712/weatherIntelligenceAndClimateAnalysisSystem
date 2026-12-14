/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 10_triggers.sql
   Purpose: Three AFTER triggers that enforce business rules which CHECK
            and FOREIGN KEY constraints cannot express (rules that look at
            other tables or at old versus new values).
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04
   Status : statically checked only; not yet executed against SQL Server
   Pattern: on violation the trigger rolls back the statement's transaction
            and raises an error with THROW (error numbers 50101-50103).
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   Trigger 1: trg_WeatherMeasurements_ValidateStation  (AFTER INSERT)
   Rule     : a measurement may not be stored for a Decommissioned station
              or dated before the station's InstalledDate.
   Why      : a CHECK constraint cannot read another table (WeatherStations).
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_WeatherMeasurements_ValidateStation
ON dbo.WeatherMeasurements
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.WeatherStations AS st ON st.StationID = i.StationID
               WHERE st.StationStatus = N'Decommissioned'
                  OR CAST(i.MeasuredAt AS DATE) < st.InstalledDate)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50101, N'Measurement rejected: the station is decommissioned or the reading predates its installation.', 1;
    END
END
GO

/* ---------------------------------------------------------------------
   Trigger 2: trg_AlertSubscriptions_ActiveUserOnly  (AFTER INSERT)
   Rule     : only active users (Users.IsActive = 1) can create subscriptions.
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_AlertSubscriptions_ActiveUserOnly
ON dbo.AlertSubscriptions
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.Users AS u ON u.UserID = i.UserID
               WHERE u.IsActive = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50102, N'Subscription rejected: the user account is inactive.', 1;
    END
END
GO

/* ---------------------------------------------------------------------
   Trigger 3: trg_WeatherAlerts_NoReactivation  (AFTER UPDATE)
   Rule     : an alert that is Expired or Cancelled cannot become Active again.
              Issue a new alert instead (usp_IssueAlert).
   Why      : needs both the old (deleted) and the new (inserted) row values.
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_WeatherAlerts_NoReactivation
ON dbo.WeatherAlerts
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(AlertStatus)
       AND EXISTS (SELECT 1
                   FROM inserted AS i
                   INNER JOIN deleted AS d ON d.AlertID = i.AlertID
                   WHERE d.AlertStatus IN (N'Expired', N'Cancelled')
                     AND i.AlertStatus = N'Active')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50103, N'Update rejected: an expired or cancelled alert cannot be reactivated.', 1;
    END
END
GO

/* =====================================================================
   Execution examples
   Rejected statements are wrapped in TRY/CATCH so the script continues.
   The valid example runs in a transaction that is rolled back.
   ===================================================================== */

-- 1a) Rejected: station 7 (KHL-001) is Decommissioned
BEGIN TRY
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh)
    VALUES (7, '2026-07-14 12:00:00', 31.00, 80.00, 1005.00, 10.00);
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;
END CATCH
GO

-- 1b) Accepted (then rolled back): station 1 is active and installed in 2009
BEGIN TRANSACTION;
    INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh)
    VALUES (1, '2026-07-16 12:00:00', 31.00, 80.00, 1005.00, 10.00);
    SELECT COUNT(*) AS MeasurementsInsideTransaction FROM dbo.WeatherMeasurements;
ROLLBACK TRANSACTION;
GO

-- 2) Rejected: user 9 (Jahid Karim) is inactive
BEGIN TRY
    INSERT INTO dbo.AlertSubscriptions (UserID, LocationID, MinimumSeverity, NotificationChannel)
    VALUES (9, 1, N'Watch', N'Email');
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;
END CATCH
GO

-- 3) Rejected: alert 4 is Expired and cannot be set back to Active
BEGIN TRY
    UPDATE dbo.WeatherAlerts SET AlertStatus = N'Active' WHERE AlertID = 4;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;
END CATCH
GO
