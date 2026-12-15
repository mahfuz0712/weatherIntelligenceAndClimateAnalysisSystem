
USE WeatherIntelligenceDB;
GO


SELECT st.StationCode, d.SummaryDate, d.TotalRainfallMm
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
WHERE d.TotalRainfallMm > (SELECT AVG(d2.TotalRainfallMm)
                           FROM dbo.DailyWeatherSummary AS d2
                           WHERE d2.StationID = d.StationID)
ORDER BY st.StationCode, d.SummaryDate;
GO


SELECT l.City, f.IssuedAt, f.ForecastDate, f.PredictedMaxTempC, f.WeatherCondition
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.Locations AS l ON l.LocationID = f.LocationID
WHERE f.IssuedAt = (SELECT MAX(f2.IssuedAt)
                    FROM dbo.WeatherForecasts AS f2
                    WHERE f2.LocationID = f.LocationID)
ORDER BY l.City, f.ForecastDate;
GO


WITH DayAvg AS (
    SELECT st.LocationID,
           CAST(m.MeasuredAt AS DATE) AS ObsDate,
           AVG(m.TemperatureC)        AS AvgObservedTempC
    FROM dbo.WeatherMeasurements AS m
    INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID
    GROUP BY st.LocationID, CAST(m.MeasuredAt AS DATE)
)
SELECT l.City, d.ObsDate,
       CAST(d.AvgObservedTempC AS DECIMAL(5,2))                 AS ObservedAvgTempC,
       n.AvgTempC                                               AS NormalAvgTempC,
       CAST(d.AvgObservedTempC - n.AvgTempC AS DECIMAL(5,2))    AS AnomalyC,
       CASE
           WHEN d.AvgObservedTempC - n.AvgTempC >=  2 THEN N'Warmer than normal'
           WHEN d.AvgObservedTempC - n.AvgTempC <= -2 THEN N'Cooler than normal'
           ELSE N'Near normal'
       END                                                      AS AnomalyClass
FROM DayAvg AS d
INNER JOIN dbo.Locations      AS l ON l.LocationID = d.LocationID
INNER JOIN dbo.ClimateNormals AS n ON n.LocationID = d.LocationID
                                  AND n.MonthNumber = MONTH(d.ObsDate)
ORDER BY AnomalyC DESC;
GO


WITH Ranked AS (
    SELECT m.StationID, m.MeasuredAt, m.TemperatureC, m.RainfallMm,
           ROW_NUMBER() OVER (PARTITION BY m.StationID ORDER BY m.MeasuredAt DESC) AS rn
    FROM dbo.WeatherMeasurements AS m
)
SELECT st.StationCode, r.MeasuredAt, r.TemperatureC, r.RainfallMm
FROM Ranked AS r
INNER JOIN dbo.WeatherStations AS st ON st.StationID = r.StationID
WHERE r.rn = 1
ORDER BY st.StationCode;
GO


SELECT l.City, d.TotalRainfallMm,
       RANK() OVER (ORDER BY d.TotalRainfallMm DESC) AS RainRank
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
WHERE d.SummaryDate = '2026-07-14'
ORDER BY RainRank, l.City;
GO


SELECT l.Country, l.City, d.MaxTempC,
       DENSE_RANK() OVER (PARTITION BY l.Country ORDER BY d.MaxTempC DESC) AS CountryHeatRank
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
WHERE d.SummaryDate = '2026-07-14'
ORDER BY l.Country, CountryHeatRank;
GO


SELECT st.StationCode, d.SummaryDate, d.TotalRainfallMm,
       SUM(d.TotalRainfallMm) OVER (PARTITION BY d.StationID
                                    ORDER BY d.SummaryDate
                                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeRainfallMm
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO


SELECT st.StationCode, d.SummaryDate, d.AvgTempC,
       LAG(d.AvgTempC) OVER (PARTITION BY d.StationID ORDER BY d.SummaryDate)               AS PrevDayAvgTempC,
       d.AvgTempC - LAG(d.AvgTempC) OVER (PARTITION BY d.StationID ORDER BY d.SummaryDate)  AS DailyChangeC
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO


SELECT st.StationCode, d.SummaryDate, d.AvgTempC,
       CAST(AVG(d.AvgTempC) OVER (PARTITION BY d.StationID
                                  ORDER BY d.SummaryDate
                                  ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS DECIMAL(5,2)) AS MovingAvg3DayC
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO


WITH LocationDaily AS (
    SELECT st.LocationID, d.SummaryDate, MAX(d.MaxTempC) AS ActualMaxTempC
    FROM dbo.DailyWeatherSummary AS d
    INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
    GROUP BY st.LocationID, d.SummaryDate
),
Compared AS (
    SELECT ds.SourceName,
           ABS(f.PredictedMaxTempC - ld.ActualMaxTempC) AS AbsErrorC
    FROM dbo.WeatherForecasts AS f
    INNER JOIN dbo.DataSources AS ds ON ds.SourceID = f.SourceID
    INNER JOIN LocationDaily   AS ld ON ld.LocationID = f.LocationID
                                    AND ld.SummaryDate = f.ForecastDate
)
SELECT SourceName,
       COUNT(*)                                AS ForecastsCompared,
       CAST(AVG(AbsErrorC) AS DECIMAL(5,2))    AS MeanAbsErrorC,
       RANK() OVER (ORDER BY AVG(AbsErrorC))   AS AccuracyRank
FROM Compared
GROUP BY SourceName
ORDER BY AccuracyRank, SourceName;
GO


WITH Daily AS (
    SELECT l.City, d.SummaryDate, d.TotalRainfallMm,
           n.AvgRainfallMm / DAY(EOMONTH(d.SummaryDate)) AS NormalDailyRainMm
    FROM dbo.DailyWeatherSummary AS d
    INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
    INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
    INNER JOIN dbo.ClimateNormals  AS n  ON n.LocationID = st.LocationID
                                        AND n.MonthNumber = MONTH(d.SummaryDate)
)
SELECT City, SummaryDate, TotalRainfallMm,
       CAST(NormalDailyRainMm AS DECIMAL(7,2))                              AS NormalDailyRainMm,
       CAST(TotalRainfallMm / NULLIF(NormalDailyRainMm, 0) AS DECIMAL(7,2)) AS RatioToNormal,
       CASE
           WHEN TotalRainfallMm / NULLIF(NormalDailyRainMm, 0) >= 2   THEN N'Much wetter than normal'
           WHEN TotalRainfallMm / NULLIF(NormalDailyRainMm, 0) >= 1.2 THEN N'Wetter than normal'
           WHEN TotalRainfallMm / NULLIF(NormalDailyRainMm, 0) >= 0.8 THEN N'Near normal'
           ELSE N'Drier than normal'
       END                                                                  AS RainfallClass
FROM Daily
ORDER BY RatioToNormal DESC;
GO


WITH Stats AS (
    SELECT l.Country, st.StationCode, m.MeasuredAt, m.TemperatureC,
           AVG(m.TemperatureC)   OVER (PARTITION BY l.Country) AS MeanTempC,
           STDEV(m.TemperatureC) OVER (PARTITION BY l.Country) AS StdDevTempC
    FROM dbo.WeatherMeasurements AS m
    INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID
    INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
)
SELECT Country, StationCode, MeasuredAt, TemperatureC,
       CAST(MeanTempC AS DECIMAL(5,2))                                AS CountryMeanC,
       CAST((TemperatureC - MeanTempC) / StdDevTempC AS DECIMAL(6,2)) AS ZScore
FROM Stats
WHERE StdDevTempC > 0
  AND ABS((TemperatureC - MeanTempC) / StdDevTempC) >= 1.5
ORDER BY ABS((TemperatureC - MeanTempC) / StdDevTempC) DESC;
GO


SELECT m.MeasurementID, st.StationCode, m.TemperatureC,
       NTILE(4) OVER (ORDER BY m.TemperatureC) AS TempQuartile
FROM dbo.WeatherMeasurements AS m
INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID
ORDER BY TempQuartile, m.TemperatureC;
GO


WITH SeverityLevel AS (
    SELECT Severity, Lvl
    FROM (VALUES (N'Advisory', 1), (N'Watch', 2), (N'Warning', 3), (N'Emergency', 4)) AS v (Severity, Lvl)
),
ActiveSubs AS (
    SELECT sub.LocationID, sl.Lvl AS MinLvl
    FROM dbo.AlertSubscriptions AS sub
    INNER JOIN SeverityLevel AS sl ON sl.Severity = sub.MinimumSeverity
    WHERE sub.IsActive = 1
)
SELECT a.AlertID, l.City, a.AlertType, a.Severity,
       COUNT(s.LocationID) AS NotifiableSubscribers
FROM dbo.WeatherAlerts AS a
INNER JOIN dbo.Locations   AS l  ON l.LocationID = a.LocationID
INNER JOIN SeverityLevel   AS al ON al.Severity  = a.Severity
LEFT JOIN  ActiveSubs      AS s  ON s.LocationID = a.LocationID
                                AND s.MinLvl <= al.Lvl
WHERE a.AlertStatus = N'Active'
GROUP BY a.AlertID, l.City, a.AlertType, a.Severity
ORDER BY NotifiableSubscribers DESC, a.AlertID;
GO


SELECT l.Country,
       COUNT(*)                                                    AS TotalAlerts,
       SUM(CASE WHEN a.Severity = N'Advisory'  THEN 1 ELSE 0 END)  AS Advisory,
       SUM(CASE WHEN a.Severity = N'Watch'     THEN 1 ELSE 0 END)  AS Watch,
       SUM(CASE WHEN a.Severity = N'Warning'   THEN 1 ELSE 0 END)  AS Warning,
       SUM(CASE WHEN a.Severity = N'Emergency' THEN 1 ELSE 0 END)  AS Emergency,
       SUM(CASE WHEN a.AlertStatus = N'Active' THEN 1 ELSE 0 END)  AS ActiveAlerts
FROM dbo.WeatherAlerts AS a
INNER JOIN dbo.Locations AS l ON l.LocationID = a.LocationID
GROUP BY l.Country
ORDER BY TotalAlerts DESC, l.Country;
GO
