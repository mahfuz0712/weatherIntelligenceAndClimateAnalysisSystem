/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 06_intermediate_queries.sql
   Purpose: Queries 16-30: joins, subqueries, set operations and date functions.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04 (database, tables, constraints, dummy data)
   Status : statically checked only; not yet executed against SQL Server.
            "Expected result" lines describe what the dummy data in
            04_insert_dummy_data.sql should produce; they are not captured output.
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   Q16 (Intermediate 1/15): Station count per location, including locations with none
   Concepts : LEFT JOIN, GROUP BY
   Purpose  : Count the stations at every location, keeping locations that have no station.
   Logic    : LEFT JOIN keeps every Location row; where no station matches, the station columns are NULL and COUNT(s.StationID) counts 0.
   Expected : 12 rows. Dhaka has 2 stations, Nairobi has 0, every other location has 1.
   --------------------------------------------------------------------- */
SELECT l.City, l.Country, COUNT(s.StationID) AS StationCount
FROM dbo.Locations AS l
LEFT JOIN dbo.WeatherStations AS s ON s.LocationID = l.LocationID
GROUP BY l.LocationID, l.City, l.Country
ORDER BY StationCount DESC, l.City;
GO

/* ---------------------------------------------------------------------
   Q17 (Intermediate 2/15): Subscriptions per location using RIGHT JOIN
   Concepts : RIGHT JOIN
   Purpose  : Count alert subscriptions per location, keeping locations nobody follows.
   Logic    : RIGHT JOIN keeps every row of the table on its right side (Locations). It is the mirror image of the LEFT JOIN in the previous query.
   Expected : 12 rows. Dhaka has 3 subscriptions, Cox's Bazar 2, and Khulna, Sydney and Nairobi have 0.
   --------------------------------------------------------------------- */
SELECT l.City, COUNT(sub.SubscriptionID) AS SubscriptionCount
FROM dbo.AlertSubscriptions AS sub
RIGHT JOIN dbo.Locations AS l ON l.LocationID = sub.LocationID
GROUP BY l.LocationID, l.City
ORDER BY SubscriptionCount DESC, l.City;
GO

/* ---------------------------------------------------------------------
   Q18 (Intermediate 3/15): Readings with station, city and data source
   Concepts : Multiple table JOIN (4 tables)
   Purpose  : List the readings of 14 July 2026 together with where and from whom they come.
   Logic    : Measurements join to Stations, Stations to Locations, and Stations to DataSources. The date filter uses a half-open range so it can use an index on MeasuredAt.
   Expected : 14 rows (all readings except the one taken on 15 July), hottest first.
   --------------------------------------------------------------------- */
SELECT l.City, l.Country, st.StationCode, ds.SourceName, m.MeasuredAt, m.TemperatureC, m.HumidityPct
FROM dbo.WeatherMeasurements AS m
INNER JOIN dbo.WeatherStations AS st ON st.StationID  = m.StationID
INNER JOIN dbo.Locations       AS l  ON l.LocationID  = st.LocationID
INNER JOIN dbo.DataSources     AS ds ON ds.SourceID   = st.SourceID
WHERE m.MeasuredAt >= '2026-07-14' AND m.MeasuredAt < '2026-07-15'
ORDER BY m.TemperatureC DESC;
GO

/* ---------------------------------------------------------------------
   Q19 (Intermediate 4/15): Average temperature and peak rainfall per country
   Concepts : JOIN, GROUP BY, aggregates
   Purpose  : Compare countries by their average measured temperature.
   Logic    : Join measurements to locations through stations, then group by Country. Kenya is absent because it has no station.
   Expected : 6 rows. India is warmest (34.50), Australia coolest (14.80); Bangladesh has the most readings (10).
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q20 (Intermediate 5/15): Readings hotter than the overall average
   Concepts : Scalar subquery
   Purpose  : Find readings whose temperature is above the average of all readings.
   Logic    : The inner query returns one number (the overall average) which the outer WHERE compares each row against.
   Expected : 10 rows: the readings above the overall mean of about 29.38 C, hottest first.
   --------------------------------------------------------------------- */
SELECT m.MeasurementID, m.StationID, m.MeasuredAt, m.TemperatureC
FROM dbo.WeatherMeasurements AS m
WHERE m.TemperatureC > (SELECT AVG(TemperatureC) FROM dbo.WeatherMeasurements)
ORDER BY m.TemperatureC DESC;
GO

/* ---------------------------------------------------------------------
   Q21 (Intermediate 6/15): Locations with at least one active alert
   Concepts : Subquery with IN
   Purpose  : Show the locations that currently have an alert with status Active.
   Logic    : The inner query returns the set of LocationIDs having active alerts; IN keeps matching locations.
   Expected : 8 rows: Chattogram, Cox's Bazar, Sylhet, Rajshahi, Delhi, Tokyo, Sydney, Nairobi.
   --------------------------------------------------------------------- */
SELECT l.City, l.Country
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT a.LocationID
                       FROM dbo.WeatherAlerts AS a
                       WHERE a.AlertStatus = N'Active')
ORDER BY l.Country, l.City;
GO

/* ---------------------------------------------------------------------
   Q22 (Intermediate 7/15): Locations without any weather station
   Concepts : NOT EXISTS
   Purpose  : Find places that are in the database but are not covered by a station.
   Logic    : NOT EXISTS is true when the inner query finds no station for the location. It is safe with NULLs, unlike NOT IN.
   Expected : 1 row: Nairobi.
   --------------------------------------------------------------------- */
SELECT l.City, l.Country
FROM dbo.Locations AS l
WHERE NOT EXISTS (SELECT 1
                  FROM dbo.WeatherStations AS st
                  WHERE st.LocationID = l.LocationID);
GO

/* ---------------------------------------------------------------------
   Q23 (Intermediate 8/15): Cities needing attention
   Concepts : UNION
   Purpose  : List cities that either have an active alert or a heavy-rain forecast.
   Logic    : UNION merges two result sets with the same columns and removes duplicates, so a city matching both conditions appears once.
   Expected : 9 rows: the 8 cities with active alerts plus Dhaka (heavy-rain forecast). Cox's Bazar matches both but appears once.
   --------------------------------------------------------------------- */
SELECT l.City
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT LocationID FROM dbo.WeatherAlerts WHERE AlertStatus = N'Active')
UNION
SELECT l.City
FROM dbo.Locations AS l
WHERE l.LocationID IN (SELECT LocationID FROM dbo.WeatherForecasts WHERE WeatherCondition = N'Heavy Rain')
ORDER BY City;
GO

/* ---------------------------------------------------------------------
   Q24 (Intermediate 9/15): Days grouped by rainfall category
   Concepts : CASE inside GROUP BY
   Purpose  : Count how many station-days fall in each rainfall category.
   Logic    : The same CASE expression is used for grouping, so each category becomes one group. ORDER BY MIN(...) sorts categories from driest to wettest.
   Expected : 4 rows: Dry 5 days, Light 4, Moderate 3, Heavy 3 (total 15).
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q25 (Intermediate 10/15): Forecast lead time and weekday
   Concepts : Date functions (DATEDIFF, DATENAME)
   Purpose  : For every forecast show how many days ahead it looks and on which weekday it applies.
   Logic    : DATEDIFF(DAY, ...) between the issue date and the forecast date gives the lead time. CAST(IssuedAt AS DATE) strips the time of day.
   Expected : 15 rows. Forecasts issued on 13 July for 14 July have lead time 1; the 16 July forecast issued on 14 July has lead time 2.
   --------------------------------------------------------------------- */
SELECT f.ForecastID, l.City, f.IssuedAt, f.ForecastDate,
       DATEDIFF(DAY, CAST(f.IssuedAt AS DATE), f.ForecastDate) AS LeadDays,
       DATENAME(WEEKDAY, f.ForecastDate)                       AS ForecastWeekday
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.Locations AS l ON l.LocationID = f.LocationID
ORDER BY f.ForecastDate, l.City;
GO

/* ---------------------------------------------------------------------
   Q26 (Intermediate 11/15): Data sources that issue several forecasts
   Concepts : JOIN, GROUP BY, HAVING
   Purpose  : Find sources with more than one forecast and their average predicted maximum temperature.
   Logic    : Group forecasts by source, then HAVING COUNT(*) > 1 keeps only the sources with repeat issuance.
   Expected : 2 rows: Bangladesh Meteorological Department (8 forecasts) and OpenWeatherMap (2).
   --------------------------------------------------------------------- */
SELECT ds.SourceName,
       COUNT(*)                                        AS ForecastCount,
       CAST(AVG(f.PredictedMaxTempC) AS DECIMAL(5,2))  AS AvgPredictedMaxC
FROM dbo.WeatherForecasts AS f
INNER JOIN dbo.DataSources AS ds ON ds.SourceID = f.SourceID
GROUP BY ds.SourceID, ds.SourceName
HAVING COUNT(*) > 1
ORDER BY ForecastCount DESC;
GO

/* ---------------------------------------------------------------------
   Q27 (Intermediate 12/15): Alert duration in hours
   Concepts : Date functions (DATEDIFF), JOIN
   Purpose  : Show how long each alert is valid for.
   Logic    : DATEDIFF(HOUR, IssuedAt, ExpiresAt) returns whole hours between the two timestamps.
   Expected : 12 rows. The Nairobi drought watch is longest (744 hours); the New York thunderstorm watch is shortest (14 hours).
   --------------------------------------------------------------------- */
SELECT a.AlertID, l.City, a.AlertType, a.Severity, a.AlertStatus,
       DATEDIFF(HOUR, a.IssuedAt, a.ExpiresAt) AS DurationHours
FROM dbo.WeatherAlerts AS a
INNER JOIN dbo.Locations AS l ON l.LocationID = a.LocationID
ORDER BY DurationHours DESC;
GO

/* ---------------------------------------------------------------------
   Q28 (Intermediate 13/15): Daily maximum temperature versus climate normal
   Concepts : Multiple JOIN, temperature comparison
   Purpose  : Compare each day's maximum temperature with the long-term average maximum for that month.
   Logic    : Daily summaries join to stations and locations, then to ClimateNormals on the same location and MONTH(SummaryDate). The difference is the deviation from normal.
   Expected : 15 rows, one per daily summary. Positive Deviation means hotter than normal (Dhaka on 12 July: +1.80).
   --------------------------------------------------------------------- */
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

/* ---------------------------------------------------------------------
   Q29 (Intermediate 14/15): Active subscriptions per user
   Concepts : LEFT JOIN with condition in ON, COUNT DISTINCT
   Purpose  : Count each user's active subscriptions, including users with none.
   Logic    : The IsActive filter is placed in the ON clause, not in WHERE, so users without active subscriptions are kept with a count of 0.
   Expected : 10 rows. Imran, Sadia, Arif, Maliha and Priya have 2; Nusrat has 1; Rafiq, Tanvir, Farhana and Jahid have 0 (Tanvir's only subscription is inactive).
   --------------------------------------------------------------------- */
SELECT u.UserID, u.FullName, u.UserRole,
       COUNT(sub.SubscriptionID)        AS ActiveSubscriptions,
       COUNT(DISTINCT sub.LocationID)   AS LocationsFollowed
FROM dbo.Users AS u
LEFT JOIN dbo.AlertSubscriptions AS sub
       ON sub.UserID = u.UserID AND sub.IsActive = 1
GROUP BY u.UserID, u.FullName, u.UserRole
ORDER BY ActiveSubscriptions DESC, u.FullName;
GO

/* ---------------------------------------------------------------------
   Q30 (Intermediate 15/15): Data source profile by source type
   Concepts : GROUP BY, conditional aggregate
   Purpose  : Summarise the sources per type: how many, how reliable on average, and how many are active.
   Logic    : ReliabilityRating is cast to DECIMAL before AVG so the mean is not truncated to an integer. BIT values are cast to INT to be summed.
   Expected : 5 rows: Government Agency (5 sources), Research Institute (2), and one each for Satellite, Commercial API and Crowdsourced.
   --------------------------------------------------------------------- */
SELECT SourceType,
       COUNT(*)                                                       AS SourceCount,
       CAST(AVG(CAST(ReliabilityRating AS DECIMAL(4,2))) AS DECIMAL(4,2)) AS AvgReliability,
       SUM(CAST(IsActive AS INT))                                     AS ActiveSources
FROM dbo.DataSources
GROUP BY SourceType
ORDER BY AvgReliability DESC, SourceType;
GO
