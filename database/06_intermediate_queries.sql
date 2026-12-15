
USE WeatherIntelligenceDB;
GO


SELECT l.City, l.Country, COUNT(s.StationID) AS StationCount
FROM dbo.Locations AS l
LEFT JOIN dbo.WeatherStations AS s ON s.LocationID = l.LocationID
GROUP BY l.LocationID, l.City, l.Country
ORDER BY StationCount DESC, l.City;
GO


SELECT l.City, COUNT(sub.SubscriptionID) AS SubscriptionCount
FROM dbo.AlertSubscriptions AS sub
RIGHT JOIN dbo.Locations AS l ON l.LocationID = sub.LocationID
GROUP BY l.LocationID, l.City
ORDER BY SubscriptionCount DESC, l.City;
GO


SELECT l.City, l.Country, st.StationCode, ds.SourceName, m.MeasuredAt, m.TemperatureC, m.HumidityPct
FROM dbo.WeatherMeasurements AS m
INNER JOIN dbo.WeatherStations AS st ON st.StationID  = m.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID  = st.LocationID
INNER JOIN dbo.DataSources     AS ds ON ds.SourceID   = st.SourceID
WHERE m.MeasuredAt >= '2026-07-14' AND m.MeasuredAt < '2026-07-15'
ORDER BY m.TemperatureC DESC;
GO


SELECT l.Country,
       COUNT(*)                              AS Readings,
       CAST(AVG(m.TemperatureC) AS DECIMAL(5,2)) AS AvgTempC,
       MAX(m.RainfallMm)                     AS MaxRainfallMm
FROM dbo.WeatherMeasurements AS m
INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
GROUP BY l.Country
ORDER BY AvgTempC DESC;
GO


SELECT m.MeasurementID, m.StationID, m.MeasuredAt, m.TemperatureC
FROM dbo.WeatherMeasurements AS m
WHERE m.TemperatureC > (SELECT AVG(TemperatureC) FROM dbo.WeatherMeasurements)
ORDER BY m.TemperatureC DESC;
GO


SELECT l.City, l.Country
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT a.LocationID
                       FROM dbo.WeatherAlerts AS a
                       WHERE a.AlertStatus = N'Active')
ORDER BY l.Country, l.City;
GO

SELECT l.City, l.Country
FROM dbo.Locations AS l
WHERE NOT EXISTS (SELECT 1
                  FROM dbo.WeatherStations AS st
                  WHERE st.LocationID = l.LocationID);
GO


SELECT l.City
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT LocationID FROM dbo.WeatherAlerts WHERE AlertStatus = N'Active')
UNION
SELECT l.City
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT LocationID FROM dbo.WeatherForecasts WHERE WeatherCondition = N'Heavy Rain')
ORDER BY City;
GO

SELECT CASE
           WHEN TotalRainfallMm = 0  THEN N'Dry'
           WHEN TotalRainfallMm < 10 THEN N'Light'
           WHEN TotalRainfallMm < 30 THEN N'Moderate'
           ELSE N'Heavy'
       END                                         AS RainCategory,
       COUNT(*)                                    AS DayCount,
       CAST(AVG(TotalRainfallMm) AS DECIMAL(7,2))  AS AvgRainfallMm
FROM dbo.DailyWeatherSummary
GROUP BY CASE
             WHEN TotalRainfallMm = 0  THEN N'Dry'
             WHEN TotalRainfallMm < 10 THEN N'Light'
             WHEN TotalRainfallMm < 30 THEN N'Moderate'
             ELSE N'Heavy'
         END
ORDER BY MIN(TotalRainfallMm);
GO


SELECT f.ForecastID, l.City, f.IssuedAt, f.ForecastDate,
       DATEDIFF(DAY, CAST(f.IssuedAt AS DATE), f.ForecastDate) AS LeadDays,
       DATENAME(WEEKDAY, f.ForecastDate)                       AS ForecastWeekday
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.Locations AS l ON l.LocationID = f.LocationID
ORDER BY f.ForecastDate, l.City;
GO


SELECT ds.SourceName,
       COUNT(*)                                        AS ForecastCount,
       CAST(AVG(f.PredictedMaxTempC) AS DECIMAL(5,2))  AS AvgPredictedMaxC
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.DataSources AS ds ON ds.SourceID = f.SourceID
GROUP BY ds.SourceID, ds.SourceName
HAVING COUNT(*) > 1
ORDER BY ForecastCount DESC;
GO


SELECT a.AlertID, l.City, a.AlertType, a.Severity, a.AlertStatus,
       DATEDIFF(HOUR, a.IssuedAt, a.ExpiresAt) AS DurationHours
FROM dbo.WeatherAlerts AS a
INNER JOIN dbo.Locations AS l ON l.LocationID = a.LocationID
ORDER BY DurationHours DESC;
GO


SELECT l.City, d.SummaryDate, d.MaxTempC,
       n.AvgMaxTempC               AS NormalMaxTempC,
       d.MaxTempC - n.AvgMaxTempC  AS DeviationC
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID  = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID  = st.LocationID
INNER JOIN dbo.ClimateNormals  AS n  ON n.LocationID  = st.LocationID
                                    AND n.MonthNumber = MONTH(d.SummaryDate)
ORDER BY d.SummaryDate, DeviationC DESC;
GO


SELECT u.UserID, u.FullName, u.UserRole,
       COUNT(sub.SubscriptionID)        AS ActiveSubscriptions,
       COUNT(DISTINCT sub.LocationID)   AS LocationsFollowed
FROM dbo.Users AS u
LEFT JOIN dbo.AlertSubscriptions AS sub
       ON sub.UserID = u.UserID AND sub.IsActive = 1
GROUP BY u.UserID, u.FullName, u.UserRole
ORDER BY ActiveSubscriptions DESC, u.FullName;
GO


SELECT SourceType,
       COUNT(*)                                                       AS SourceCount,
       CAST(AVG(CAST(ReliabilityRating AS DECIMAL(4,2))) AS DECIMAL(4,2)) AS AvgReliability,
       SUM(CAST(IsActive AS INT))                                     AS ActiveSources
FROM dbo.DataSources
GROUP BY SourceType
ORDER BY AvgReliability DESC, SourceType;
GO
