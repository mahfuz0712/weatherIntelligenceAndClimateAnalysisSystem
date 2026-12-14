/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 07_advanced_queries.sql
   Purpose: Queries 31-45: correlated subqueries, CTEs, window functions, trend and anomaly analysis.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04 (database, tables, constraints, dummy data)
   Status : statically checked only; not yet executed against SQL Server.
            "Expected result" lines describe what the dummy data in
            04_insert_dummy_data.sql should produce; they are not captured output.
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   Q31 (Advanced 1/15): Days wetter than the station's own average
   Concepts : Correlated subquery
   Purpose  : Find station-days whose rainfall exceeds the average rainfall of the same station.
   Logic    : The inner query refers to d.StationID from the outer query, so it is re-evaluated per outer row and computes that station's own average.
   Expected : 4 rows: Dhaka 13 July (18.60) and 14 July (9.20), Chattogram 13 July (22.40), Cox's Bazar 14 July (71.30).
   --------------------------------------------------------------------- */
SELECT st.StationCode, d.SummaryDate, d.TotalRainfallMm
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
WHERE d.TotalRainfallMm > (SELECT AVG(d2.TotalRainfallMm)
                           FROM dbo.DailyWeatherSummary AS d2
                           WHERE d2.StationID = d.StationID)
ORDER BY st.StationCode, d.SummaryDate;
GO

/* ---------------------------------------------------------------------
   Q32 (Advanced 2/15): Most recently issued forecast per location
   Concepts : Correlated subquery with MAX
   Purpose  : For each location keep only the forecasts from its latest issue time.
   Logic    : The inner MAX(IssuedAt) is computed per location through the correlation f2.LocationID = f.LocationID.
   Expected : 12 rows. Dhaka returns 2 rows (15 and 16 July, issued 14 July); Khulna has no forecasts so it is absent.
   --------------------------------------------------------------------- */
SELECT l.City, f.IssuedAt, f.ForecastDate, f.PredictedMaxTempC, f.WeatherCondition
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.Locations AS l ON l.LocationID = f.LocationID
WHERE f.IssuedAt = (SELECT MAX(f2.IssuedAt)
                    FROM dbo.WeatherForecasts AS f2
                    WHERE f2.LocationID = f.LocationID)
ORDER BY l.City, f.ForecastDate;
GO

/* ---------------------------------------------------------------------
   Q33 (Advanced 3/15): Temperature anomaly against the climate normal
   Concepts : CTE, JOIN, CASE, weather anomaly analysis
   Purpose  : Compare the average observed temperature of each location and day with the monthly normal and classify the anomaly.
   Logic    : The CTE DayAvg averages readings per location and date. The main query joins it to ClimateNormals for the same month and classifies the difference with CASE. Readings are spot values, so this is an illustration, not a full daily mean.
   Expected : 11 rows (Dhaka appears for 14 and 15 July). Classes are Warmer than normal, Near normal or Cooler than normal.
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q34 (Advanced 4/15): Latest measurement per station
   Concepts : ROW_NUMBER, CTE
   Purpose  : Return the most recent reading of every station that has readings.
   Logic    : ROW_NUMBER() numbers each station's readings from newest to oldest; rn = 1 is the latest.
   Expected : 11 rows, one per station with readings. Dhaka Agargaon (station 1) shows its 15 July reading.
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q35 (Advanced 5/15): Rainfall ranking on 14 July 2026
   Concepts : RANK, rainfall analysis
   Purpose  : Rank stations by their total rainfall on one day.
   Logic    : RANK() gives equal values the same rank and skips the following numbers.
   Expected : 9 rows. Cox's Bazar is rank 1 (71.30). London, New York and Sydney (0.00) share rank 7.
   --------------------------------------------------------------------- */
SELECT l.City, d.TotalRainfallMm,
       RANK() OVER (ORDER BY d.TotalRainfallMm DESC) AS RainRank
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
WHERE d.SummaryDate = '2026-07-14'
ORDER BY RainRank, l.City;
GO

/* ---------------------------------------------------------------------
   Q36 (Advanced 6/15): Hottest stations within each country
   Concepts : DENSE_RANK with PARTITION BY, temperature comparison
   Purpose  : Rank stations by daily maximum temperature separately inside each country.
   Logic    : PARTITION BY Country restarts the ranking per country. DENSE_RANK() does not leave gaps after ties.
   Expected : 9 rows. Dhaka ranks 1 in Bangladesh (33.60), then Chattogram, Sylhet and Cox's Bazar; every other country has a single station with rank 1.
   --------------------------------------------------------------------- */
SELECT l.Country, l.City, d.MaxTempC,
       DENSE_RANK() OVER (PARTITION BY l.Country ORDER BY d.MaxTempC DESC) AS CountryHeatRank
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID = st.LocationID
WHERE d.SummaryDate = '2026-07-14'
ORDER BY l.Country, CountryHeatRank;
GO

/* ---------------------------------------------------------------------
   Q37 (Advanced 7/15): Cumulative rainfall per station
   Concepts : Window SUM (running total), rainfall analysis
   Purpose  : Show a running total of rainfall over the days recorded for each station.
   Logic    : SUM() OVER (PARTITION BY station ORDER BY date ROWS UNBOUNDED PRECEDING) adds the current day to all earlier days of the same station.
   Expected : 15 rows. For Dhaka the running total after 14 July is 32.00 mm (4.20 + 0 + 0 + 18.60 + 9.20).
   --------------------------------------------------------------------- */
SELECT st.StationCode, d.SummaryDate, d.TotalRainfallMm,
       SUM(d.TotalRainfallMm) OVER (PARTITION BY d.StationID
                                    ORDER BY d.SummaryDate
                                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeRainfallMm
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO

/* ---------------------------------------------------------------------
   Q38 (Advanced 8/15): Day-over-day temperature change
   Concepts : LAG, climate trend analysis
   Purpose  : Show how the average temperature changed compared with the previous recorded day.
   Logic    : LAG(AvgTempC) reads the previous row of the same station in date order. The first day of each station has no previous value, so the change is NULL.
   Expected : 15 rows. Each station's first row has NULL previous value and change. Dhaka rises from 29.10 to 29.60 between 10 and 11 July (+0.50).
   --------------------------------------------------------------------- */
SELECT st.StationCode, d.SummaryDate, d.AvgTempC,
       LAG(d.AvgTempC) OVER (PARTITION BY d.StationID ORDER BY d.SummaryDate)               AS PrevDayAvgTempC,
       d.AvgTempC - LAG(d.AvgTempC) OVER (PARTITION BY d.StationID ORDER BY d.SummaryDate)  AS DailyChangeC
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO

/* ---------------------------------------------------------------------
   Q39 (Advanced 9/15): Three-day moving average temperature
   Concepts : Window AVG with ROWS frame, climate trend analysis
   Purpose  : Smooth the daily average temperature with a moving average over up to three days.
   Logic    : The frame ROWS BETWEEN 2 PRECEDING AND CURRENT ROW averages the current day and the two previous days of the same station. Early days use fewer rows.
   Expected : 15 rows. For Dhaka on 12 July the value is the mean of 29.10, 29.60 and 30.20.
   --------------------------------------------------------------------- */
SELECT st.StationCode, d.SummaryDate, d.AvgTempC,
       CAST(AVG(d.AvgTempC) OVER (PARTITION BY d.StationID
                                  ORDER BY d.SummaryDate
                                  ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS DECIMAL(5,2)) AS MovingAvg3DayC
FROM dbo.DailyWeatherSummary AS d
INNER JOIN dbo.WeatherStations AS st ON st.StationID = d.StationID
ORDER BY st.StationCode, d.SummaryDate;
GO

/* ---------------------------------------------------------------------
   Q40 (Advanced 10/15): Forecast accuracy by data source
   Concepts : Two CTEs, ABS, RANK over aggregate
   Purpose  : Measure how far each source's maximum-temperature forecast was from the observed daily maximum and rank the sources.
   Logic    : LocationDaily collapses station summaries to one row per location and date. Compared joins each forecast to the actual value for its ForecastDate. The final query averages the absolute error per source and ranks it.
   Expected : 7 rows (one per source that issued a forecast for 14 July). Rank 1 is the source with the smallest mean absolute error.
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q41 (Advanced 11/15): Rainfall anomaly against the monthly normal
   Concepts : CTE, EOMONTH, CASE, rainfall analysis
   Purpose  : Compare each day's rainfall with an average day of that month and classify it.
   Logic    : The normal daily rainfall is the monthly normal divided by the number of days in the month (DAY(EOMONTH(date))). The ratio observed / normal is then classified.
   Expected : 15 rows. Cox's Bazar on 14 July (71.30 mm against about 32.90 mm normal per day, ratio about 2.17) is Much wetter than normal; Delhi on 14 July is Near normal (ratio about 1.00); Tokyo on 14 July is Drier than normal (ratio about 0.28).
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q42 (Advanced 12/15): Unusually warm or cold readings within a country
   Concepts : CTE, window AVG and STDEV, z-score anomaly
   Purpose  : Flag readings that deviate strongly from other readings of the same country.
   Logic    : AVG() OVER and STDEV() OVER (PARTITION BY Country) give each country's mean and standard deviation. The z-score is (value - mean) / standard deviation; |z| of 1.5 or more is flagged. Countries with a single reading have no standard deviation and are never flagged.
   Expected : 1 row: the Rajshahi reading of 35.00 C (z-score about 1.89 against a Bangladeshi mean of about 30.87 C). Other countries have one reading each, so they cannot be flagged.
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q43 (Advanced 13/15): Temperature quartiles
   Concepts : NTILE
   Purpose  : Split all readings into four temperature groups of roughly equal size.
   Logic    : NTILE(4) orders rows by temperature and assigns group numbers 1 (coolest) to 4 (warmest). With 15 rows the groups hold 4, 4, 4 and 3 rows.
   Expected : 15 rows with quartile numbers 1 to 4.
   --------------------------------------------------------------------- */
SELECT m.MeasurementID, st.StationCode, m.TemperatureC,
       NTILE(4) OVER (ORDER BY m.TemperatureC) AS TempQuartile
FROM dbo.WeatherMeasurements AS m
INNER JOIN dbo.WeatherStations AS st ON st.StationID = m.StationID
ORDER BY TempQuartile, m.TemperatureC;
GO

/* ---------------------------------------------------------------------
   Q44 (Advanced 14/15): Subscribers who would be notified per active alert
   Concepts : Two CTEs, severity ranking, LEFT JOIN
   Purpose  : Count, for every active alert, the active subscriptions at that location whose minimum severity is not above the alert's severity.
   Logic    : Severity is stored as text, so a VALUES table maps it to a number (Advisory 1 to Emergency 4). A subscriber is notified when their minimum level is less than or equal to the alert level.
   Expected : 9 rows (one per active alert). The Cox's Bazar warning reaches 2 subscribers, the Cox's Bazar cyclone watch reaches 1, and the Sylhet flood emergency reaches 1.
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q45 (Advanced 15/15): Alert profile per country (cross-tab)
   Concepts : Conditional aggregation
   Purpose  : Build a table of alert counts per country, split by severity.
   Logic    : SUM(CASE WHEN ... THEN 1 ELSE 0 END) counts only the rows matching each condition, turning severity values into columns.
   Expected : 7 rows. Bangladesh has 6 alerts (the other countries have 1 each) and the only Emergency alert.
   --------------------------------------------------------------------- */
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
