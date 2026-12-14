/* =====================================================================
   Weather Intelligence & Climate Analytics System
   File   : 04_insert_dummy_data.sql
   Purpose: Insert 10-15 realistic dummy rows into every table, in foreign-key dependency order.
   Target : Microsoft SQL Server 2016 SP1 or later (T-SQL)
   Run    : SSMS or sqlcmd, in numeric order (01 -> 11)
   Status : statically checked only; not yet executed against SQL Server
   ===================================================================== */

/*  NOTES
    - Values are illustrative dummy data. Organisation and city names are real for realism;
      ratings, readings, normals, forecasts, alerts and users are NOT official data.
    - Surrogate keys are IDENTITY values 1..n, so this script must run on EMPTY tables
      (a fresh database from scripts 01-03). The guard below stops it otherwise.
    - DailyWeatherSummary rows are a sample: MeasurementCount is the number of readings at the
      source for that day, not the number of rows in WeatherMeasurements.
*/
USE WeatherIntelligenceDB;
GO
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.Locations) OR EXISTS (SELECT 1 FROM dbo.DataSources) OR EXISTS (SELECT 1 FROM dbo.Users)
    THROW 50000, N'Tables are not empty. Re-run 01_create_database.sql to 03_constraints.sql first.', 1;
GO

-- DataSources (10 rows)
INSERT INTO dbo.DataSources (SourceName, SourceType, WebsiteUrl, ReliabilityRating, IsActive, CreatedAt)
VALUES
    (N'Bangladesh Meteorological Department', N'Government Agency', N'https://www.bmd.gov.bd', 5, 1, '2026-01-05 09:00:00'),
    (N'India Meteorological Department', N'Government Agency', N'https://mausam.imd.gov.in', 5, 1, '2026-01-05 09:05:00'),
    (N'NOAA National Weather Service', N'Government Agency', N'https://www.weather.gov', 5, 1, '2026-01-05 09:10:00'),
    (N'UK Met Office', N'Government Agency', N'https://www.metoffice.gov.uk', 5, 1, '2026-01-05 09:15:00'),
    (N'Japan Meteorological Agency', N'Government Agency', N'https://www.jma.go.jp', 5, 1, '2026-01-05 09:20:00'),
    (N'NASA GPM Rainfall Satellite', N'Satellite', N'https://gpm.nasa.gov', 4, 1, '2026-01-06 10:00:00'),
    (N'ECMWF', N'Research Institute', N'https://www.ecmwf.int', 5, 1, '2026-01-06 10:05:00'),
    (N'OpenWeatherMap', N'Commercial API', N'https://openweathermap.org', 4, 1, '2026-01-06 10:10:00'),
    (N'Weather Underground PWS Network', N'Crowdsourced', N'https://www.wunderground.com', 3, 1, '2026-01-07 11:00:00'),
    (N'SPARRSO Bangladesh', N'Research Institute', NULL, 4, 0, '2026-01-07 11:05:00');
GO

-- Locations (12 rows)
INSERT INTO dbo.Locations (City, Region, Country, Latitude, Longitude, ElevationM, TimeZone)
VALUES
    (N'Dhaka', N'Dhaka Division', N'Bangladesh', 23.810332, 90.412518, 4.00, N'Asia/Dhaka'),
    (N'Chattogram', N'Chattogram Division', N'Bangladesh', 22.356851, 91.783182, 6.00, N'Asia/Dhaka'),
    (N'Cox''s Bazar', N'Chattogram Division', N'Bangladesh', 21.427200, 92.005800, 2.00, N'Asia/Dhaka'),
    (N'Sylhet', N'Sylhet Division', N'Bangladesh', 24.894930, 91.868850, 35.00, N'Asia/Dhaka'),
    (N'Rajshahi', N'Rajshahi Division', N'Bangladesh', 24.374500, 88.604200, 20.00, N'Asia/Dhaka'),
    (N'Khulna', N'Khulna Division', N'Bangladesh', 22.845600, 89.540300, 4.00, N'Asia/Dhaka'),
    (N'Delhi', N'Delhi', N'India', 28.613900, 77.209000, 216.00, N'Asia/Kolkata'),
    (N'London', N'England', N'United Kingdom', 51.507400, -0.127800, 11.00, N'Europe/London'),
    (N'New York', N'New York', N'United States', 40.712800, -74.006000, 10.00, N'America/New_York'),
    (N'Tokyo', N'Tokyo', N'Japan', 35.689500, 139.691700, 40.00, N'Asia/Tokyo'),
    (N'Sydney', N'New South Wales', N'Australia', -33.868800, 151.209300, 58.00, N'Australia/Sydney'),
    (N'Nairobi', N'Nairobi County', N'Kenya', -1.286400, 36.817200, 1795.00, N'Africa/Nairobi');
GO

-- Users (10 rows)
INSERT INTO dbo.Users (FullName, Email, PasswordHash, UserRole, PhoneNumber, IsActive, CreatedAt)
VALUES
    (N'Rafiq Ahmed', N'rafiq.ahmed@example.com', 'dummy_hash_001', N'Admin', N'+8801711000001', 1, '2026-01-10 08:00:00'),
    (N'Nusrat Jahan', N'nusrat.jahan@example.com', 'dummy_hash_002', N'Analyst', N'+8801711000002', 1, '2026-01-12 09:30:00'),
    (N'Tanvir Hasan', N'tanvir.hasan@example.com', 'dummy_hash_003', N'Analyst', NULL, 1, '2026-01-15 10:15:00'),
    (N'Farhana Akter', N'farhana.akter@example.com', 'dummy_hash_004', N'Analyst', N'+8801711000004', 1, '2026-02-01 11:00:00'),
    (N'Imran Hossain', N'imran.hossain@example.com', 'dummy_hash_005', N'Subscriber', N'+8801711000005', 1, '2026-02-10 14:20:00'),
    (N'Sadia Rahman', N'sadia.rahman@example.com', 'dummy_hash_006', N'Subscriber', NULL, 1, '2026-02-18 16:45:00'),
    (N'Arif Chowdhury', N'arif.chowdhury@example.com', 'dummy_hash_007', N'Subscriber', N'+8801711000007', 1, '2026-03-03 09:10:00'),
    (N'Maliha Khan', N'maliha.khan@example.com', 'dummy_hash_008', N'Subscriber', N'+8801711000008', 1, '2026-03-20 13:00:00'),
    (N'Jahid Karim', N'jahid.karim@example.com', 'dummy_hash_009', N'Subscriber', NULL, 0, '2026-04-02 12:30:00'),
    (N'Priya Sen', N'priya.sen@example.com', 'dummy_hash_010', N'Subscriber', N'+8801711000010', 1, '2026-04-15 17:00:00');
GO

-- WeatherStations (12 rows)
INSERT INTO dbo.WeatherStations (LocationID, SourceID, StationCode, StationName, StationType, InstalledDate, StationStatus)
VALUES
    (1, 1, N'DHK-001', N'Dhaka Agargaon Observatory', N'Surface', '2009-03-15', N'Active'),
    (1, 9, N'DHK-002', N'Dhaka Dhanmondi Community Station', N'Automatic', '2021-08-01', N'Active'),
    (2, 1, N'CTG-001', N'Chattogram Patenga Station', N'Surface', '2008-06-20', N'Active'),
    (3, 1, N'CXB-001', N'Cox''s Bazar Coastal Marine Station', N'Marine', '2012-11-05', N'Active'),
    (4, 1, N'SYL-001', N'Sylhet Airport Station', N'Airport', '2010-01-12', N'Active'),
    (5, 1, N'RAJ-001', N'Rajshahi Surface Station', N'Surface', '2011-09-09', N'Maintenance'),
    (6, 1, N'KHL-001', N'Khulna Mongla Port Station', N'Marine', '2013-04-18', N'Decommissioned'),
    (7, 2, N'DEL-001', N'Delhi Safdarjung Observatory', N'Surface', '2005-02-01', N'Active'),
    (8, 4, N'LON-001', N'London Heathrow Airport Station', N'Airport', '2002-05-10', N'Active'),
    (9, 3, N'NYC-001', N'New York Central Park Station', N'Surface', '2003-07-21', N'Active'),
    (10, 5, N'TYO-001', N'Tokyo Automatic Station', N'Automatic', '2015-10-30', N'Active'),
    (11, 8, N'SYD-001', N'Sydney Harbour Automatic Station', N'Automatic', '2019-02-14', N'Active');
GO

-- WeatherMeasurements (15 rows)
INSERT INTO dbo.WeatherMeasurements (StationID, MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh, WindDirectionDeg, RainfallMm, VisibilityKm, UVIndex)
VALUES
    (1, '2026-07-14 06:00:00', 29.80, 88.00, 1004.20, 9.50, 190, 0.00, 6.00, 1.5),
    (1, '2026-07-14 12:00:00', 33.10, 74.00, 1002.80, 14.20, 200, 2.40, 7.50, 8.5),
    (1, '2026-07-14 18:00:00', 30.40, 83.00, 1003.50, 11.00, 210, 6.80, 5.00, 0.8),
    (2, '2026-07-14 12:00:00', 32.60, 76.00, 1003.00, 12.80, NULL, 1.60, NULL, NULL),
    (3, '2026-07-14 12:00:00', 30.20, 86.00, 1001.40, 22.50, 180, 12.60, 4.50, 3.2),
    (4, '2026-07-14 12:00:00', 28.70, 92.00, 998.60, 38.40, 170, 34.50, 2.00, 1.2),
    (4, '2026-07-14 18:00:00', 27.90, 94.00, 997.90, 41.00, 165, 21.00, 1.50, NULL),
    (5, '2026-07-14 12:00:00', 29.40, 90.00, 1000.20, 18.60, 150, 22.40, 3.50, 2.0),
    (6, '2026-07-14 12:00:00', 35.00, 58.00, 1000.90, 10.40, 220, 0.00, 8.00, 10.2),
    (8, '2026-07-14 12:00:00', 34.50, 66.00, 998.30, 16.20, 120, 4.20, 5.50, 9.0),
    (9, '2026-07-14 12:00:00', 22.40, 55.00, 1015.60, 14.00, 250, 0.00, 18.00, 6.0),
    (10, '2026-07-14 12:00:00', 29.10, 62.00, 1013.20, 15.50, 230, 0.00, 16.00, 8.0),
    (11, '2026-07-14 12:00:00', 31.20, 70.00, 1008.40, 12.00, 160, 0.20, 12.00, 8.5),
    (12, '2026-07-14 12:00:00', 14.80, 65.00, 1019.30, 20.50, 260, 0.00, 20.00, 3.0),
    (1, '2026-07-15 12:00:00', 31.60, 79.00, 1003.90, 13.00, 205, 9.30, 6.50, 7.0);
GO

-- DailyWeatherSummary (15 rows)
INSERT INTO dbo.DailyWeatherSummary (StationID, SummaryDate, MinTempC, MaxTempC, AvgTempC, TotalRainfallMm, AvgHumidityPct, MaxWindSpeedKmh, MeasurementCount)
VALUES
    (1, '2026-07-10', 26.80, 32.40, 29.10, 4.20, 82.00, 15.00, 24),
    (1, '2026-07-11', 27.10, 33.00, 29.60, 0.00, 78.00, 12.50, 24),
    (1, '2026-07-12', 27.40, 33.90, 30.20, 0.00, 75.00, 13.00, 24),
    (1, '2026-07-13', 26.90, 32.10, 29.00, 18.60, 85.00, 22.00, 24),
    (1, '2026-07-14', 27.60, 33.60, 30.30, 9.20, 82.00, 16.50, 24),
    (3, '2026-07-13', 26.50, 31.20, 28.70, 22.40, 88.00, 28.00, 24),
    (3, '2026-07-14', 26.90, 31.50, 29.00, 15.10, 86.00, 26.00, 24),
    (4, '2026-07-13', 26.20, 29.80, 27.90, 48.60, 91.00, 44.00, 24),
    (4, '2026-07-14', 26.00, 29.40, 27.80, 71.30, 93.00, 46.50, 24),
    (5, '2026-07-14', 25.80, 30.60, 28.40, 38.70, 90.00, 24.00, 24),
    (8, '2026-07-14', 28.90, 36.20, 32.50, 6.80, 68.00, 20.00, 24),
    (9, '2026-07-14', 14.60, 23.10, 18.90, 0.00, 62.00, 18.00, 24),
    (10, '2026-07-14', 22.30, 30.40, 26.40, 0.00, 58.00, 19.00, 24),
    (11, '2026-07-14', 25.00, 32.00, 28.30, 1.40, 72.00, 15.00, 24),
    (12, '2026-07-14', 8.90, 17.20, 12.60, 0.00, 63.00, 26.00, 24);
GO

-- ClimateNormals (12 rows)
INSERT INTO dbo.ClimateNormals (LocationID, SourceID, MonthNumber, PeriodStartYear, PeriodEndYear, AvgTempC, AvgMaxTempC, AvgMinTempC, AvgRainfallMm, AvgHumidityPct)
VALUES
    (1, 1, 7, 1991, 2020, 29.00, 32.10, 26.20, 330.00, 81.00),
    (2, 1, 7, 1991, 2020, 28.30, 31.00, 25.80, 780.00, 85.00),
    (3, 1, 7, 1991, 2020, 27.80, 30.40, 25.90, 1020.00, 87.00),
    (4, 1, 7, 1991, 2020, 28.20, 31.50, 25.50, 790.00, 85.00),
    (5, 1, 7, 1991, 2020, 29.20, 33.00, 26.40, 300.00, 80.00),
    (6, 1, 7, 1991, 2020, 29.00, 32.50, 26.60, 330.00, 83.00),
    (7, 2, 7, 1991, 2020, 31.00, 35.00, 27.60, 210.00, 72.00),
    (8, 4, 7, 1991, 2020, 18.90, 23.20, 14.60, 45.00, 70.00),
    (9, 3, 7, 1991, 2020, 25.60, 29.50, 21.70, 112.00, 65.00),
    (10, 5, 7, 1991, 2020, 25.40, 28.80, 22.10, 156.00, 78.00),
    (11, 7, 7, 1991, 2020, 12.20, 17.00, 8.00, 98.00, 62.00),
    (1, 1, 1, 1991, 2020, 19.40, 25.10, 13.70, 8.00, 72.00);
GO

-- WeatherForecasts (15 rows)
INSERT INTO dbo.WeatherForecasts (LocationID, SourceID, IssuedAt, ForecastDate, PredictedMinTempC, PredictedMaxTempC, PrecipProbabilityPct, PredictedRainfallMm, WeatherCondition)
VALUES
    (1, 1, '2026-07-13 06:00:00', '2026-07-14', 27.00, 32.50, 80, 8.00, N'Rain'),
    (1, 8, '2026-07-13 06:00:00', '2026-07-14', 26.50, 33.00, 70, 5.00, N'Cloudy'),
    (2, 1, '2026-07-13 06:00:00', '2026-07-14', 26.00, 31.00, 85, 14.00, N'Rain'),
    (3, 1, '2026-07-13 06:00:00', '2026-07-14', 26.00, 29.50, 95, 60.00, N'Heavy Rain'),
    (4, 1, '2026-07-13 06:00:00', '2026-07-14', 25.50, 30.00, 90, 35.00, N'Thunderstorm'),
    (7, 2, '2026-07-13 06:00:00', '2026-07-14', 28.50, 36.00, 55, 5.00, N'Rain'),
    (8, 4, '2026-07-13 06:00:00', '2026-07-14', 14.00, 23.00, 20, 0.00, N'Partly Cloudy'),
    (9, 3, '2026-07-13 06:00:00', '2026-07-14', 22.00, 30.00, 10, 0.00, N'Clear'),
    (10, 5, '2026-07-13 06:00:00', '2026-07-14', 25.00, 31.50, 40, 2.00, N'Cloudy'),
    (11, 7, '2026-07-13 06:00:00', '2026-07-14', 9.00, 17.50, 5, 0.00, N'Clear'),
    (1, 1, '2026-07-14 06:00:00', '2026-07-15', 27.50, 33.00, 75, 6.00, N'Rain'),
    (1, 1, '2026-07-14 06:00:00', '2026-07-16', 27.00, 32.00, 85, 15.00, N'Heavy Rain'),
    (3, 1, '2026-07-14 06:00:00', '2026-07-15', 26.00, 29.00, 92, 45.00, N'Heavy Rain'),
    (12, 8, '2026-07-14 06:00:00', '2026-07-15', 11.00, 24.00, 15, 0.00, N'Partly Cloudy'),
    (5, 1, '2026-07-14 06:00:00', '2026-07-15', 27.50, 35.50, 30, 1.00, N'Haze');
GO

-- WeatherAlerts (12 rows)
INSERT INTO dbo.WeatherAlerts (LocationID, AlertType, Severity, Title, Description, IssuedAt, ExpiresAt, AlertStatus)
VALUES
    (3, N'Heavy Rainfall', N'Warning', N'Heavy rainfall warning for Cox''s Bazar', N'More than 60 mm of rain expected within 24 hours; low-lying areas may flood.', '2026-07-13 12:00:00', '2026-07-15 12:00:00', N'Active'),
    (3, N'Cyclone', N'Watch', N'Cyclone watch: Bay of Bengal depression', N'A depression over the northern Bay of Bengal may intensify.', '2026-07-14 06:00:00', '2026-07-16 06:00:00', N'Active'),
    (4, N'Flood', N'Emergency', N'Flash flood emergency for Sylhet', N'Rapidly rising river levels after sustained heavy rainfall upstream.', '2026-07-14 03:00:00', '2026-07-17 03:00:00', N'Active'),
    (1, N'Heavy Rainfall', N'Advisory', N'Heavy rainfall advisory for Dhaka', N'Intermittent heavy showers likely; expect traffic disruption.', '2026-07-13 18:00:00', '2026-07-14 18:00:00', N'Expired'),
    (2, N'Thunderstorm', N'Watch', N'Thunderstorm watch for Chattogram', N'Thunderstorms with gusty winds possible during the afternoon.', '2026-07-14 05:00:00', '2026-07-15 05:00:00', N'Active'),
    (5, N'Heatwave', N'Warning', N'Heatwave warning for Rajshahi', N'Temperatures above 35 C expected for three consecutive days.', '2026-07-12 09:00:00', '2026-07-15 09:00:00', N'Active'),
    (7, N'Heatwave', N'Watch', N'Heatwave watch for Delhi', N'Hot and humid conditions expected ahead of monsoon rainfall.', '2026-07-13 10:00:00', '2026-07-15 10:00:00', N'Active'),
    (8, N'High Wind', N'Advisory', N'Strong wind advisory for London', N'Gusts of up to 60 km/h possible in exposed areas.', '2026-07-13 21:00:00', '2026-07-14 21:00:00', N'Expired'),
    (9, N'Thunderstorm', N'Watch', N'Thunderstorm watch for New York', N'Afternoon thunderstorms possible.', '2026-07-14 09:00:00', '2026-07-14 23:00:00', N'Cancelled'),
    (10, N'Cyclone', N'Warning', N'Typhoon warning for Tokyo', N'Strong winds and heavy rain expected as a typhoon approaches.', '2026-07-14 00:00:00', '2026-07-15 12:00:00', N'Active'),
    (11, N'Cold Wave', N'Advisory', N'Cold morning advisory for Sydney', N'Overnight temperatures close to 5 C in outer suburbs.', '2026-07-14 04:00:00', '2026-07-15 08:00:00', N'Active'),
    (12, N'Drought', N'Watch', N'Drought watch for Nairobi', N'Rainfall has been below average for three months.', '2026-07-01 08:00:00', '2026-08-01 08:00:00', N'Active');
GO

-- AlertSubscriptions (12 rows)
INSERT INTO dbo.AlertSubscriptions (UserID, LocationID, MinimumSeverity, NotificationChannel, SubscribedAt, IsActive)
VALUES
    (5, 1, N'Advisory', N'Email', '2026-06-01 10:00:00', 1),
    (5, 3, N'Warning', N'SMS', '2026-06-01 10:05:00', 1),
    (6, 1, N'Watch', N'Push', '2026-06-03 08:30:00', 1),
    (6, 4, N'Warning', N'Email', '2026-06-03 08:35:00', 1),
    (7, 2, N'Advisory', N'Email', '2026-06-05 12:00:00', 1),
    (7, 3, N'Watch', N'SMS', '2026-06-05 12:10:00', 1),
    (8, 7, N'Warning', N'Email', '2026-06-10 15:00:00', 1),
    (8, 8, N'Advisory', N'Push', '2026-06-10 15:05:00', 1),
    (10, 9, N'Watch', N'Email', '2026-06-12 18:00:00', 1),
    (10, 10, N'Warning', N'SMS', '2026-06-12 18:05:00', 1),
    (2, 1, N'Advisory', N'Email', '2026-06-15 09:00:00', 1),
    (3, 5, N'Warning', N'Email', '2026-06-15 09:30:00', 0);
GO

-- Row counts (each table should show between 10 and 15)
SELECT N'DataSources' AS TableName, COUNT(*) AS TotalRows FROM dbo.DataSources
UNION ALL
SELECT N'Locations' AS TableName, COUNT(*) AS TotalRows FROM dbo.Locations
UNION ALL
SELECT N'Users' AS TableName, COUNT(*) AS TotalRows FROM dbo.Users
UNION ALL
SELECT N'WeatherStations' AS TableName, COUNT(*) AS TotalRows FROM dbo.WeatherStations
UNION ALL
SELECT N'WeatherMeasurements' AS TableName, COUNT(*) AS TotalRows FROM dbo.WeatherMeasurements
UNION ALL
SELECT N'DailyWeatherSummary' AS TableName, COUNT(*) AS TotalRows FROM dbo.DailyWeatherSummary
UNION ALL
SELECT N'ClimateNormals' AS TableName, COUNT(*) AS TotalRows FROM dbo.ClimateNormals
UNION ALL
SELECT N'WeatherForecasts' AS TableName, COUNT(*) AS TotalRows FROM dbo.WeatherForecasts
UNION ALL
SELECT N'WeatherAlerts' AS TableName, COUNT(*) AS TotalRows FROM dbo.WeatherAlerts
UNION ALL
SELECT N'AlertSubscriptions' AS TableName, COUNT(*) AS TotalRows FROM dbo.AlertSubscriptions;
GO
