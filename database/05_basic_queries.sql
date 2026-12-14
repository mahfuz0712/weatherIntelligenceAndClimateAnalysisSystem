/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 05_basic_queries.sql
   Purpose: Queries 1-15: basic SELECT, filtering, aggregation and joins.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : after 01-04 (database, tables, constraints, dummy data)
   Status : statically checked only; not yet executed against SQL Server.
            "Expected result" lines describe what the dummy data in
            04_insert_dummy_data.sql should produce; they are not captured output.
   ===================================================================== */
USE WeatherIntelligenceDB;
GO

/* ---------------------------------------------------------------------
   Q1 (Basic 1/15): All locations in alphabetical order
   Concepts : SELECT, ORDER BY
   Purpose  : List every location with its coordinates, sorted by country and then city.
   Logic    : A plain SELECT of six columns from Locations. ORDER BY applies Country first, then City as the tie-breaker.
   Expected : 12 rows, starting with Australia (Sydney), then the six Bangladeshi cities, India, Japan, Kenya, United Kingdom and United States.
   --------------------------------------------------------------------- */
SELECT LocationID, City, Region, Country, Latitude, Longitude
FROM dbo.Locations
ORDER BY Country, City;
GO

/* ---------------------------------------------------------------------
   Q2 (Basic 2/15): Active weather stations
   Concepts : SELECT, WHERE, ORDER BY
   Purpose  : Show only the stations that are currently Active.
   Logic    : WHERE filters StationStatus = 'Active'. Stations under maintenance or decommissioned are excluded.
   Expected : 10 rows. RAJ-001 (Maintenance) and KHL-001 (Decommissioned) do not appear.
   --------------------------------------------------------------------- */
SELECT StationCode, StationName, StationType, InstalledDate
FROM dbo.WeatherStations
WHERE StationStatus = N'Active'
ORDER BY StationCode;
GO

/* ---------------------------------------------------------------------
   Q3 (Basic 3/15): Distinct countries
   Concepts : DISTINCT
   Purpose  : List each country that has at least one location, without repeats.
   Logic    : DISTINCT removes duplicate Country values produced by the six Bangladeshi rows.
   Expected : 7 rows: Australia, Bangladesh, India, Japan, Kenya, United Kingdom, United States.
   --------------------------------------------------------------------- */
SELECT DISTINCT Country
FROM dbo.Locations
ORDER BY Country;
GO

/* ---------------------------------------------------------------------
   Q4 (Basic 4/15): Five highest-elevation locations
   Concepts : TOP, ORDER BY DESC
   Purpose  : Find the five locations with the greatest elevation above sea level.
   Logic    : Sort by ElevationM descending and keep only the first five rows with TOP (5).
   Expected : 5 rows in this order: Nairobi, Delhi, Sydney, Tokyo, Sylhet.
   --------------------------------------------------------------------- */
SELECT TOP (5) City, Country, ElevationM
FROM dbo.Locations
ORDER BY ElevationM DESC;
GO

/* ---------------------------------------------------------------------
   Q5 (Basic 5/15): Warm readings between 30 and 35 degrees
   Concepts : BETWEEN
   Purpose  : Find measurements whose temperature lies in the inclusive range 30.00 to 35.00 degrees Celsius.
   Logic    : BETWEEN is inclusive at both ends, so a reading of exactly 35.00 is included.
   Expected : 8 rows, from 35.00 (Rajshahi) down to 30.20 (Chattogram).
   --------------------------------------------------------------------- */
SELECT MeasurementID, StationID, MeasuredAt, TemperatureC
FROM dbo.WeatherMeasurements
WHERE TemperatureC BETWEEN 30.00 AND 35.00
ORDER BY TemperatureC DESC;
GO

/* ---------------------------------------------------------------------
   Q6 (Basic 6/15): Locations in selected countries
   Concepts : IN
   Purpose  : List the cities in Bangladesh, India or Japan.
   Logic    : IN (...) is shorthand for several OR conditions on the same column.
   Expected : 8 rows: the six Bangladeshi cities plus Delhi and Tokyo.
   --------------------------------------------------------------------- */
SELECT City, Country
FROM dbo.Locations
WHERE Country IN (N'Bangladesh', N'India', N'Japan')
ORDER BY Country, City;
GO

/* ---------------------------------------------------------------------
   Q7 (Basic 7/15): Data sources with 'Meteorolog' in the name
   Concepts : LIKE
   Purpose  : Find data sources whose name contains the text 'Meteorolog'.
   Logic    : LIKE with a % wildcard on both sides matches the text anywhere in SourceName.
   Expected : 3 rows: Bangladesh Meteorological Department, India Meteorological Department, Japan Meteorological Agency.
   --------------------------------------------------------------------- */
SELECT SourceID, SourceName, SourceType
FROM dbo.DataSources
WHERE SourceName LIKE N'%Meteorolog%'
ORDER BY SourceName;
GO

/* ---------------------------------------------------------------------
   Q8 (Basic 8/15): Overall measurement statistics
   Concepts : Aggregate functions (COUNT, MIN, MAX, AVG, SUM)
   Purpose  : Summarise all stored measurements in a single row.
   Logic    : Aggregate functions collapse all rows into one. AVG is rounded to two decimals with ROUND.
   Expected : 1 row: 15 readings, minimum 14.80, maximum 35.00, average about 29.38 and total rainfall 115.00 mm.
   --------------------------------------------------------------------- */
SELECT COUNT(*)                          AS ReadingCount,
       MIN(TemperatureC)                 AS MinTempC,
       MAX(TemperatureC)                 AS MaxTempC,
       ROUND(AVG(TemperatureC), 2)       AS AvgTempC,
       SUM(RainfallMm)                   AS TotalRainfallMm
FROM dbo.WeatherMeasurements;
GO

/* ---------------------------------------------------------------------
   Q9 (Basic 9/15): Stations per station type
   Concepts : GROUP BY
   Purpose  : Count how many stations exist of each type.
   Logic    : GROUP BY StationType creates one group per type and COUNT(*) counts the rows in each.
   Expected : 4 rows: Surface 5, Automatic 3, Airport 2, Marine 2.
   --------------------------------------------------------------------- */
SELECT StationType, COUNT(*) AS StationCount
FROM dbo.WeatherStations
GROUP BY StationType
ORDER BY StationCount DESC, StationType;
GO

/* ---------------------------------------------------------------------
   Q10 (Basic 10/15): Countries with more than one location
   Concepts : GROUP BY, HAVING
   Purpose  : Find countries that have several locations in the database.
   Logic    : HAVING filters groups after aggregation, unlike WHERE which filters rows before it.
   Expected : 1 row: Bangladesh with 6 locations.
   --------------------------------------------------------------------- */
SELECT Country, COUNT(*) AS LocationCount
FROM dbo.Locations
GROUP BY Country
HAVING COUNT(*) > 1
ORDER BY LocationCount DESC;
GO

/* ---------------------------------------------------------------------
   Q11 (Basic 11/15): Stations with their city and country
   Concepts : INNER JOIN
   Purpose  : Show each station together with the place it is installed in.
   Logic    : INNER JOIN links WeatherStations to Locations through the foreign key LocationID. Only matching rows are returned.
   Expected : 12 rows, one per station.
   --------------------------------------------------------------------- */
SELECT st.StationCode, st.StationName, l.City, l.Country
FROM dbo.WeatherStations AS st
INNER JOIN dbo.Locations AS l ON l.LocationID = st.LocationID
ORDER BY l.Country, l.City, st.StationCode;
GO

/* ---------------------------------------------------------------------
   Q12 (Basic 12/15): Years in service of older stations
   Concepts : Date functions (DATEDIFF, DATENAME)
   Purpose  : List stations installed before 2015 and how many calendar years they have been installed.
   Logic    : DATEDIFF(YEAR, ...) counts year boundaries crossed between InstalledDate and today; DATENAME(MONTH, ...) returns the month name.
   Expected : 9 rows (the stations installed before 1 January 2015). YearsInService depends on the day the query runs.
   --------------------------------------------------------------------- */
SELECT StationCode,
       InstalledDate,
       DATENAME(MONTH, InstalledDate)                         AS InstallMonth,
       DATEDIFF(YEAR, InstalledDate, CAST(GETDATE() AS DATE)) AS YearsInService
FROM dbo.WeatherStations
WHERE InstalledDate < '20150101'
ORDER BY InstalledDate;
GO

/* ---------------------------------------------------------------------
   Q13 (Basic 13/15): Rainfall category of each reading
   Concepts : CASE
   Purpose  : Label every measurement as No rain, Light, Moderate or Heavy.
   Logic    : A searched CASE expression tests the conditions in order and returns the first match.
   Expected : 15 rows, each with one category. Cox's Bazar readings (34.50 mm and 21.00 mm) fall in the Heavy category.
   --------------------------------------------------------------------- */
SELECT MeasurementID, StationID, RainfallMm,
       CASE
           WHEN RainfallMm = 0  THEN N'No rain'
           WHEN RainfallMm < 5  THEN N'Light'
           WHEN RainfallMm < 20 THEN N'Moderate'
           ELSE N'Heavy'
       END AS RainCategory
FROM dbo.WeatherMeasurements
ORDER BY RainfallMm DESC;
GO

/* ---------------------------------------------------------------------
   Q14 (Basic 14/15): Temperature in Fahrenheit
   Concepts : Computed columns, CAST
   Purpose  : Show each reading in both Celsius and Fahrenheit.
   Logic    : Fahrenheit = Celsius * 9 / 5 + 32. Using 9.0 and 5.0 avoids integer division; CAST fixes the display precision.
   Expected : 15 rows. For example 35.00 C appears as 95.0 F.
   --------------------------------------------------------------------- */
SELECT MeasurementID, StationID, TemperatureC,
       CAST(TemperatureC * 9.0 / 5.0 + 32 AS DECIMAL(5,1)) AS TemperatureF
FROM dbo.WeatherMeasurements
ORDER BY TemperatureC DESC;
GO

/* ---------------------------------------------------------------------
   Q15 (Basic 15/15): Users without a phone number
   Concepts : IS NULL
   Purpose  : Find users who have not provided a phone number.
   Logic    : NULL is not equal to anything, so the test must use IS NULL, not = NULL.
   Expected : 3 rows: Tanvir Hasan, Sadia Rahman, Jahid Karim.
   --------------------------------------------------------------------- */
SELECT UserID, FullName, Email, UserRole
FROM dbo.Users
WHERE PhoneNumber IS NULL
ORDER BY FullName;
GO
