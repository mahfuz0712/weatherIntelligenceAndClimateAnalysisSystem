
USE WeatherIntelligenceDB;
GO


CREATE OR ALTER VIEW dbo.vw_LatestStationMeasurement
AS
WITH Ranked AS (
    SELECT m.StationID, m.MeasuredAt, m.TemperatureC, m.HumidityPct, m.PressureHPa,
           m.WindSpeedKmh, m.RainfallMm,
           ROW_NUMBER() OVER (PARTITION BY m.StationID ORDER BY m.MeasuredAt DESC) AS rn
    FROM dbo.WeatherMeasurements AS m
)
SELECT st.StationID, st.StationCode, st.StationName, l.City, l.Country,
       r.MeasuredAt, r.TemperatureC, r.HumidityPct, r.PressureHPa, r.WindSpeedKmh, r.RainfallMm
FROM Ranked AS r
INNER JOIN dbo.WeatherStations AS st ON st.StationID  = r.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID  = st.LocationID
WHERE r.rn = 1;
GO


CREATE OR ALTER VIEW dbo.vw_ActiveAlerts
AS
SELECT a.AlertID, l.City, l.Country, a.AlertType, a.Severity,
       CASE a.Severity
            WHEN N'Advisory'  THEN 1
            WHEN N'Watch'     THEN 2
            WHEN N'Warning'   THEN 3
            WHEN N'Emergency' THEN 4
       END AS SeverityLevel,
       a.Title, a.IssuedAt, a.ExpiresAt,
       CASE WHEN a.ExpiresAt <= SYSDATETIME() THEN 1 ELSE 0 END AS IsPastExpiry
FROM dbo.WeatherAlerts AS a
INNER JOIN dbo.Locations AS l ON l.LocationID = a.LocationID
WHERE a.AlertStatus = N'Active';
GO


CREATE OR ALTER VIEW dbo.vw_DailyClimateAnomaly
AS
SELECT l.LocationID, l.City, l.Country, st.StationCode, d.SummaryDate,
       d.AvgTempC,
       n.AvgTempC                                               AS NormalAvgTempC,
       CAST(d.AvgTempC - n.AvgTempC AS DECIMAL(5,2))            AS TempAnomalyC,
       d.MaxTempC,
       n.AvgMaxTempC                                            AS NormalMaxTempC,
       d.TotalRainfallMm,
       CAST(n.AvgRainfallMm / DAY(EOMONTH(d.SummaryDate)) AS DECIMAL(7,2)) AS NormalDailyRainfallMm
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
INNER JOIN dbo.ClimateNormals  AS n  ON n.LocationID = st.LocationID
                                    AND n.MonthNumber = MONTH(d.SummaryDate);
GO


CREATE OR ALTER VIEW dbo.vw_ForecastVsActual
AS
WITH LocationDaily AS (
    SELECT st.LocationID, d.SummaryDate,
           MAX(d.MaxTempC)         AS ActualMaxTempC,
           MIN(d.MinTempC)         AS ActualMinTempC,
           AVG(d.TotalRainfallMm)  AS ActualRainfallMm
    FROM dbo.DailyWeatherSummary AS d
    INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
    GROUP BY st.LocationID, d.SummaryDate
)
SELECT f.ForecastID, l.City, ds.SourceName, f.IssuedAt, f.ForecastDate,
       f.PredictedMaxTempC, ld.ActualMaxTempC,
       CAST(ABS(f.PredictedMaxTempC - ld.ActualMaxTempC) AS DECIMAL(5,2)) AS AbsMaxTempErrorC,
       f.PredictedRainfallMm, ld.ActualRainfallMm
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.Locations   AS l  ON l.LocationID  = f.LocationID
INNER JOIN dbo.DataSources AS ds ON ds.SourceID   = f.SourceID
LEFT JOIN  LocationDaily   AS ld ON ld.LocationID = f.LocationID
                                AND ld.SummaryDate = f.ForecastDate;
GO


SELECT * FROM dbo.vw_LatestStationMeasurement ORDER BY StationCode;
SELECT * FROM dbo.vw_ActiveAlerts ORDER BY SeverityLevel DESC, AlertID;
SELECT * FROM dbo.vw_DailyClimateAnomaly WHERE City = N'Dhaka' ORDER BY SummaryDate;
SELECT * FROM dbo.vw_ForecastVsActual WHERE ActualMaxTempC IS NOT NULL ORDER BY AbsMaxTempErrorC;
GO
