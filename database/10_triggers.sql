
USE WeatherIntelligenceDB;
GO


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
