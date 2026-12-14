# Weather Intelligence & Climate Analytics System

**Database Management Systems Lab: Final Project Report**

Author: Mohammad Mahfuz Rahman  
Database: `WeatherIntelligenceDB` (Microsoft SQL Server, T-SQL)  
Repository: `Weather-Intelligence-System`

> **Verification statement.** The SQL scripts in `database/` and `tests/` were written and statically checked (see Section 19) but were **not executed against Microsoft SQL Server** while preparing this report. Where a result is described, it is the result expected from the dummy data, not captured output. Run the scripts in SSMS and attach real screenshots to `screenshots/` before submission.

---

## 1. Introduction

Weather and climate data is produced continuously by agencies, satellites and commercial services. To be useful it must be stored in a way that keeps places, instruments and sources consistent and lets analysts compare what was observed with what was forecast and with long-term climate averages. This project designs and implements such a database, the *Weather Intelligence & Climate Analytics System*, using a relational model, normalization to third normal form and Microsoft SQL Server.

The project is a database project. It contains no application layer; its purpose is to demonstrate relational design, ER modelling, normalization, SQL implementation, analytical queries and database objects (views, stored procedures, triggers, indexes).

## 2. Problem Statement

Weather data is collected by many organisations for many places and serves several purposes: raw observation, daily reporting, forecasting, long-term climate comparison and public warnings. When this data is kept in separate spreadsheets, place names and station details are repeated, units are mixed, and it is difficult to compare observations with forecasts or climate baselines. There is no protection against impossible values (for example a humidity of 150 percent), and no way to guarantee that every reading belongs to a real station.

The problem is therefore to design a database that stores observations, forecasts, climate baselines and alerts consistently, rejects invalid data by itself, and supports analytical questions such as rainfall totals, temperature anomalies and forecast accuracy.

## 3. Objectives

- Design a normalized relational schema (3NF) of about ten meaningful tables with full referential integrity.
- Model the system with an Entity-Relationship diagram in Chen notation and a physical schema diagram.
- Implement the schema in T-SQL with primary keys, foreign keys, UNIQUE, CHECK and DEFAULT constraints.
- Populate every table with 10 to 15 realistic dummy records in dependency order.
- Write 45 different analytical queries (15 basic, 15 intermediate, 15 advanced).
- Provide views, stored procedures, triggers and indexes with execution examples.
- Provide validation scripts, and document honestly what was and was not verified.

## 4. Scope

**In scope:** database design, normalization analysis, two kinds of diagrams (ER and schema) plus a relationship overview, T-SQL scripts, dummy data, queries, views, procedures, triggers, indexes, validation scripts, documentation, presentation and viva material.

**Out of scope:** any user interface or web service, real-time data ingestion, real authentication (the `PasswordHash` column exists only to make `Users` a realistic entity and holds placeholder text), spatial data types, and any non-SQL-Server technology.

## 5. Technology Stack

| Concern | Technology |
|---|---|
| DBMS | Microsoft SQL Server (2016 SP1 or later required for `CREATE OR ALTER`) |
| Language | T-SQL |
| Administration | SQL Server Management Studio (SSMS) |
| Editor | Visual Studio Code on Windows |
| Diagrams | draw.io (VS Code extension), editable `.drawio` files; Mermaid for supplementary diagrams |
| Version control | Git, single monorepo |

## 6. Database Architecture

The database has **10 tables** and **11 foreign keys**, grouped into four domains:

| Domain | Tables |
|---|---|
| Reference data | `DataSources`, `Locations` |
| Observations | `WeatherStations`, `WeatherMeasurements`, `DailyWeatherSummary` |
| Climate & forecasts | `ClimateNormals`, `WeatherForecasts` |
| Alerting & users | `Users`, `WeatherAlerts`, `AlertSubscriptions` |

Key design decisions (full reasoning in `phase2_design_and_normalization.md`):

- **Surrogate integer keys** (`INT IDENTITY`; `BIGINT` for the largest table, `WeatherMeasurements`). Natural keys such as `StationCode` and `Email` are protected by `UNIQUE`.
- **Location is separate from station.** Several stations can serve one place, and forecasts, normals and alerts refer to the place.
- **Four grains of weather data in four tables:** raw measurement (timestamp), daily summary (station and day), climate normal (location, month and period) and forecast (location, source, issue time and date).
- **`DataSources` links to stations, normals and forecasts**, so the reliability of every dataset can be queried. It is deliberately not linked to measurements, because a measurement's source is its station's source.
- **Domain rules live in the database** as CHECK constraints (physical ranges, allowed values, date ordering).
- **Conservative referential actions:** `NO ACTION` everywhere except `AlertSubscriptions -> Users`, which cascades.
- **Controlled redundancy:** `DailyWeatherSummary` stores derived aggregates for reporting speed; this is documented as the one deliberate trade-off.

## 7. ER Diagram

File: `diagrams/ER_Diagram.drawio` (editable draw.io, **Chen notation**).

| Symbol | Meaning in this diagram |
|---|---|
| Rectangle | Entity (9 entities) |
| Double rectangle | Weak entity: `WEATHER_MEASUREMENT` and `DAILY_WEATHER_SUMMARY` depend on their station |
| Diamond | Relationship (10 relationships) |
| Double diamond | Identifying relationship of a weak entity (`RECORDS`, `SUMMARISES`) |
| Ellipse | Attribute |
| Underlined ellipse | Key attribute |
| Dashed-underlined ellipse | Partial key of a weak entity (`MeasuredAt`, `SummaryDate`) |
| Dashed ellipse | Derived attribute (the stored daily aggregates) |
| Ellipse with child ellipses | Composite attribute (`Coordinates` = `Latitude` + `Longitude`) |
| Double line | Total participation (the child must have a parent) |
| 1 / N / M | Cardinality ratio |

**Mapping from the Chen diagram to the tables:**

| Chen element | Becomes |
|---|---|
| LOCATION | table `Locations` |
| DATA_SOURCE | table `DataSources` |
| WEATHER_STATION | table `WeatherStations` |
| WEATHER_MEASUREMENT (weak) | table `WeatherMeasurements` |
| DAILY_WEATHER_SUMMARY (weak) | table `DailyWeatherSummary` |
| CLIMATE_NORMAL | table `ClimateNormals` |
| WEATHER_FORECAST | table `WeatherForecasts` |
| WEATHER_ALERT | table `WeatherAlerts` |
| USER | table `Users` |
| SUBSCRIBES_TO (M:N relationship with attributes) | table `AlertSubscriptions` |

In the relational mapping every 1:N relationship becomes a foreign key in the child table; weak entities and the M:N relationship receive a surrogate primary key (`MeasurementID`, `SummaryID`, `SubscriptionID`) and keep their natural identity as a UNIQUE constraint. Foreign-key columns are therefore not drawn as attributes in the ER diagram.

## 8. Schema Diagram

File: `diagrams/Database_Schema.drawio` shows every table with all columns, SQL Server data types, `IDENTITY`, `NULL`, PK/FK/UQ markers, composite UNIQUE constraints and the 11 foreign-key connectors (crow's foot). `diagrams/Database_Relationships.drawio` gives a relationship-focused overview with the FK column, cardinality and ON DELETE action of each relationship. Column-level detail is also in `documentation/schema_specification.md`.

## 9. Table Descriptions

| Table | Rows in dummy data | Purpose |
|---|---|---|
| `DataSources` | 10 | Organisations or systems that supply weather data (agencies, satellites, APIs). |
| `Locations` | 12 | Geographic places (city level) that stations, forecasts, normals and alerts refer to. |
| `Users` | 10 | People who use the system (administrators, analysts, alert subscribers). |
| `WeatherStations` | 12 | Physical or virtual observation stations installed at a location and run by a data source. |
| `WeatherMeasurements` | 15 | Raw time-stamped observations recorded by a station (the fact table). |
| `DailyWeatherSummary` | 15 | Per-station, per-day aggregates of measurements (controlled, documented derived data). |
| `ClimateNormals` | 12 | Long-term monthly climate averages per location (baseline for anomaly analysis). |
| `WeatherForecasts` | 15 | Daily forecasts issued by a data source for a location. |
| `WeatherAlerts` | 12 | Severe-weather alerts issued for a location, with severity and validity window. |
| `AlertSubscriptions` | 12 | Associative table: which user follows which location, at what minimum severity, via which channel. |

## 10. Data Dictionary

### DataSources

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `SourceID` | INT IDENTITY | NOT NULL | PK |  |  |
| `SourceName` | NVARCHAR(100) | NOT NULL | UQ |  |  |
| `SourceType` | NVARCHAR(30) | NOT NULL |  |  | `IN ('Government Agency','Satellite','Research Institute','Commercial API','Crowdsourced')` |
| `WebsiteUrl` | NVARCHAR(255) | NULL |  |  |  |
| `ReliabilityRating` | TINYINT | NOT NULL |  | `3` | `BETWEEN 1 AND 5` |
| `IsActive` | BIT | NOT NULL |  | `1` |  |
| `CreatedAt` | DATETIME2(0) | NOT NULL |  | `SYSDATETIME()` |  |

### Locations

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `LocationID` | INT IDENTITY | NOT NULL | PK |  |  |
| `City` | NVARCHAR(100) | NOT NULL |  |  |  |
| `Region` | NVARCHAR(100) | NOT NULL |  |  |  |
| `Country` | NVARCHAR(100) | NOT NULL |  |  |  |
| `Latitude` | DECIMAL(9,6) | NOT NULL |  |  | `BETWEEN -90 AND 90` |
| `Longitude` | DECIMAL(9,6) | NOT NULL |  |  | `BETWEEN -180 AND 180` |
| `ElevationM` | DECIMAL(7,2) | NOT NULL |  | `0` | `BETWEEN -450 AND 9000` |
| `TimeZone` | NVARCHAR(50) | NOT NULL |  |  |  |

Additional constraints: UNIQUE (City, Region, Country).

### Users

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `UserID` | INT IDENTITY | NOT NULL | PK |  |  |
| `FullName` | NVARCHAR(100) | NOT NULL |  |  |  |
| `Email` | NVARCHAR(150) | NOT NULL | UQ |  | `LIKE '%_@_%._%'` |
| `PasswordHash` | VARCHAR(255) | NOT NULL |  |  |  |
| `UserRole` | NVARCHAR(20) | NOT NULL |  | `'Subscriber'` | `IN ('Admin','Analyst','Subscriber')` |
| `PhoneNumber` | NVARCHAR(20) | NULL |  |  |  |
| `IsActive` | BIT | NOT NULL |  | `1` |  |
| `CreatedAt` | DATETIME2(0) | NOT NULL |  | `SYSDATETIME()` |  |

### WeatherStations

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `StationID` | INT IDENTITY | NOT NULL | PK |  |  |
| `LocationID` | INT | NOT NULL | FK |  |  |
| `SourceID` | INT | NOT NULL | FK |  |  |
| `StationCode` | NVARCHAR(20) | NOT NULL | UQ |  |  |
| `StationName` | NVARCHAR(150) | NOT NULL |  |  |  |
| `StationType` | NVARCHAR(20) | NOT NULL |  |  | `IN ('Surface','Automatic','Airport','Marine','Mountain')` |
| `InstalledDate` | DATE | NOT NULL |  |  |  |
| `StationStatus` | NVARCHAR(20) | NOT NULL |  | `'Active'` | `IN ('Active','Inactive','Maintenance','Decommissioned')` |

Additional constraints: FK LocationID -> Locations (ON DELETE NO ACTION); FK SourceID -> DataSources (ON DELETE NO ACTION).

### WeatherMeasurements

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `MeasurementID` | BIGINT IDENTITY | NOT NULL | PK |  |  |
| `StationID` | INT | NOT NULL | FK |  |  |
| `MeasuredAt` | DATETIME2(0) | NOT NULL |  |  |  |
| `TemperatureC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `HumidityPct` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN 0 AND 100` |
| `PressureHPa` | DECIMAL(6,2) | NOT NULL |  |  | `BETWEEN 850 AND 1090` |
| `WindSpeedKmh` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN 0 AND 400` |
| `WindDirectionDeg` | SMALLINT | NULL |  |  | `BETWEEN 0 AND 360` |
| `RainfallMm` | DECIMAL(6,2) | NOT NULL |  | `0` | `>= 0` |
| `VisibilityKm` | DECIMAL(5,2) | NULL |  |  | `>= 0` |
| `UVIndex` | DECIMAL(3,1) | NULL |  |  | `BETWEEN 0 AND 16` |

Additional constraints: UNIQUE (StationID, MeasuredAt); FK StationID -> WeatherStations (ON DELETE NO ACTION).

### DailyWeatherSummary

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `SummaryID` | INT IDENTITY | NOT NULL | PK |  |  |
| `StationID` | INT | NOT NULL | FK |  |  |
| `SummaryDate` | DATE | NOT NULL |  |  |  |
| `MinTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `MaxTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `AvgTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `TotalRainfallMm` | DECIMAL(7,2) | NOT NULL |  | `0` | `>= 0` |
| `AvgHumidityPct` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN 0 AND 100` |
| `MaxWindSpeedKmh` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN 0 AND 400` |
| `MeasurementCount` | SMALLINT | NOT NULL |  |  | `BETWEEN 1 AND 1440` |

Additional constraints: UNIQUE (StationID, SummaryDate); CHECK (MinTempC <= AvgTempC AND AvgTempC <= MaxTempC); FK StationID -> WeatherStations (ON DELETE NO ACTION).

### ClimateNormals

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `NormalID` | INT IDENTITY | NOT NULL | PK |  |  |
| `LocationID` | INT | NOT NULL | FK |  |  |
| `SourceID` | INT | NOT NULL | FK |  |  |
| `MonthNumber` | TINYINT | NOT NULL |  |  | `BETWEEN 1 AND 12` |
| `PeriodStartYear` | SMALLINT | NOT NULL |  |  | `>= 1850` |
| `PeriodEndYear` | SMALLINT | NOT NULL |  |  | `<= 2100` |
| `AvgTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `AvgMaxTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `AvgMinTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `AvgRainfallMm` | DECIMAL(7,2) | NOT NULL |  |  | `>= 0` |
| `AvgHumidityPct` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN 0 AND 100` |

Additional constraints: UNIQUE (LocationID, MonthNumber, PeriodStartYear, PeriodEndYear); CHECK (PeriodEndYear >= PeriodStartYear); CHECK (AvgMinTempC <= AvgTempC AND AvgTempC <= AvgMaxTempC); FK LocationID -> Locations (ON DELETE NO ACTION); FK SourceID -> DataSources (ON DELETE NO ACTION).

### WeatherForecasts

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `ForecastID` | INT IDENTITY | NOT NULL | PK |  |  |
| `LocationID` | INT | NOT NULL | FK |  |  |
| `SourceID` | INT | NOT NULL | FK |  |  |
| `IssuedAt` | DATETIME2(0) | NOT NULL |  |  |  |
| `ForecastDate` | DATE | NOT NULL |  |  |  |
| `PredictedMinTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `PredictedMaxTempC` | DECIMAL(5,2) | NOT NULL |  |  | `BETWEEN -90 AND 60` |
| `PrecipProbabilityPct` | TINYINT | NOT NULL |  |  | `BETWEEN 0 AND 100` |
| `PredictedRainfallMm` | DECIMAL(6,2) | NOT NULL |  | `0` | `>= 0` |
| `WeatherCondition` | NVARCHAR(30) | NOT NULL |  |  | `IN ('Clear','Partly Cloudy','Cloudy','Rain','Heavy Rain','Thunderstorm','Fog','Haze','Windy')` |

Additional constraints: UNIQUE (LocationID, SourceID, IssuedAt, ForecastDate); CHECK (PredictedMinTempC <= PredictedMaxTempC); CHECK (ForecastDate >= CONVERT(DATE, IssuedAt)); FK LocationID -> Locations (ON DELETE NO ACTION); FK SourceID -> DataSources (ON DELETE NO ACTION).

### WeatherAlerts

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `AlertID` | INT IDENTITY | NOT NULL | PK |  |  |
| `LocationID` | INT | NOT NULL | FK |  |  |
| `AlertType` | NVARCHAR(30) | NOT NULL |  |  | `IN ('Heatwave','Cold Wave','Heavy Rainfall','Flood','Cyclone','Thunderstorm','Drought','High Wind')` |
| `Severity` | NVARCHAR(15) | NOT NULL |  |  | `IN ('Advisory','Watch','Warning','Emergency')` |
| `Title` | NVARCHAR(150) | NOT NULL |  |  |  |
| `Description` | NVARCHAR(500) | NULL |  |  |  |
| `IssuedAt` | DATETIME2(0) | NOT NULL |  | `SYSDATETIME()` |  |
| `ExpiresAt` | DATETIME2(0) | NOT NULL |  |  |  |
| `AlertStatus` | NVARCHAR(15) | NOT NULL |  | `'Active'` | `IN ('Active','Expired','Cancelled')` |

Additional constraints: CHECK (ExpiresAt > IssuedAt); FK LocationID -> Locations (ON DELETE NO ACTION).

### AlertSubscriptions

| Column | Type | Null | Key | Default | Rule (CHECK) |
|---|---|---|---|---|---|
| `SubscriptionID` | INT IDENTITY | NOT NULL | PK |  |  |
| `UserID` | INT | NOT NULL | FK |  |  |
| `LocationID` | INT | NOT NULL | FK |  |  |
| `MinimumSeverity` | NVARCHAR(15) | NOT NULL |  | `'Warning'` | `IN ('Advisory','Watch','Warning','Emergency')` |
| `NotificationChannel` | NVARCHAR(10) | NOT NULL |  |  | `IN ('Email','SMS','Push')` |
| `SubscribedAt` | DATETIME2(0) | NOT NULL |  | `SYSDATETIME()` |  |
| `IsActive` | BIT | NOT NULL |  | `1` |  |

Additional constraints: UNIQUE (UserID, LocationID, NotificationChannel); FK UserID -> Users (ON DELETE CASCADE); FK LocationID -> Locations (ON DELETE NO ACTION).

## 11. Normalization

**Starting point.** A single flat table holding place, station, source, measurement, forecast and alert data suffers from update, insertion and deletion anomalies and contains repeating groups.

- **1NF:** repeating groups (forecasts, alerts) become separate tables; all values are atomic.
- **2NF:** station attributes depend on the station only, not on each measurement, so they move to `WeatherStations`; the same step produces the daily-summary, normal and forecast tables, each with its own composite natural key.
- **3NF:** transitive dependencies are removed: `StationCode -> City -> coordinates` gives `Locations`, and `StationCode -> SourceName -> SourceType, ReliabilityRating` gives `DataSources`.

In every table each determinant is a candidate key, so all ten tables are also in **BCNF**. A table-by-table functional-dependency analysis is in `phase2_design_and_normalization.md`.

**Deliberate trade-offs, stated openly:**

- `DailyWeatherSummary` stores values derivable from `WeatherMeasurements`. It satisfies 3NF (each value depends on the key station + date) but is data-level redundancy kept for reporting speed. Procedure `usp_RebuildDailySummary` is the supported way to rebuild it.
- `Country -> CountryCode` would be a transitive dependency, so `CountryCode` is not stored.
- Enumerated values (alert type, severity, user role) use CHECK lists instead of lookup tables. Severity has an order that text cannot express, so queries that compare severities map it to a number with CASE.
- `WeatherAlerts.AlertStatus` is partly derivable from `ExpiresAt` (but `Cancelled` is not), so it is stored and kept consistent by `usp_ExpireAlerts` and a trigger.

## 12. SQL Implementation

| Script | Content |
|---|---|
| `01_create_database.sql` | Creates `WeatherIntelligenceDB` (drops it first if it exists) |
| `02_create_tables.sql` | 10 tables: columns, types, IDENTITY, NOT NULL, PRIMARY KEY |
| `03_constraints.sql` | 9 UNIQUE, 16 DEFAULT, 48 CHECK and 11 FOREIGN KEY constraints, all named |
| `04_insert_dummy_data.sql` | 10 to 15 rows per table in dependency order |
| `05_basic_queries.sql` | Queries 1 to 15 |
| `06_intermediate_queries.sql` | Queries 16 to 30 |
| `07_advanced_queries.sql` | Queries 31 to 45 |
| `08_views.sql` | 4 views |
| `09_stored_procedures.sql` | 5 stored procedures |
| `10_triggers.sql` | 3 triggers |
| `11_indexes.sql` | 10 nonclustered indexes |

Scripts 02 and 03 were generated from the same specification as the schema diagram, so names, types and constraints agree. Scripts must be run in order on a fresh database because the dummy data relies on IDENTITY values starting at 1.

## 13. Dummy Data

| Table | Rows |
|---|---|
| `DataSources` | 10 |
| `Locations` | 12 |
| `Users` | 10 |
| `WeatherStations` | 12 |
| `WeatherMeasurements` | 15 |
| `DailyWeatherSummary` | 15 |
| `ClimateNormals` | 12 |
| `WeatherForecasts` | 15 |
| `WeatherAlerts` | 12 |
| `AlertSubscriptions` | 12 |

The data uses real city and organisation names for realism, but the readings, ratings, normals, forecasts, alerts and users are **illustrative, not official**. The data was designed so that it exercises the queries: Nairobi has no station (outer joins, `NOT EXISTS`), Khulna's station is decommissioned (trigger demonstration), one user is inactive, the Cox's Bazar readings show heavy rain, Dhaka has five consecutive daily summaries (window functions), and forecasts issued on 13 July can be compared with the daily summaries of 14 July. `DailyWeatherSummary` rows are a sample: `MeasurementCount` is the number of readings at the source for that day, not the number of rows in `WeatherMeasurements`.

Before delivery the data was checked outside SQL Server: every value satisfies every CHECK, UNIQUE and FOREIGN KEY rule, there are no NULLs in NOT NULL columns, and each daily summary's temperature range and rainfall cover the raw readings of the same station and day.

## 14. Query Collection

Forty-five queries, each with a comment block giving the concepts used, purpose, logic and expected result. Row counts in the comments are derived from the dummy data.

| # | Level | Title | Concepts |
|---|---|---|---|
| 1 | Basic | All locations in alphabetical order | SELECT, ORDER BY |
| 2 | Basic | Active weather stations | SELECT, WHERE, ORDER BY |
| 3 | Basic | Distinct countries | DISTINCT |
| 4 | Basic | Five highest-elevation locations | TOP, ORDER BY DESC |
| 5 | Basic | Warm readings between 30 and 35 degrees | BETWEEN |
| 6 | Basic | Locations in selected countries | IN |
| 7 | Basic | Data sources with 'Meteorolog' in the name | LIKE |
| 8 | Basic | Overall measurement statistics | Aggregate functions (COUNT, MIN, MAX, AVG, SUM) |
| 9 | Basic | Stations per station type | GROUP BY |
| 10 | Basic | Countries with more than one location | GROUP BY, HAVING |
| 11 | Basic | Stations with their city and country | INNER JOIN |
| 12 | Basic | Years in service of older stations | Date functions (DATEDIFF, DATENAME) |
| 13 | Basic | Rainfall category of each reading | CASE |
| 14 | Basic | Temperature in Fahrenheit | Computed columns, CAST |
| 15 | Basic | Users without a phone number | IS NULL |
| 16 | Intermediate | Station count per location, including locations with none | LEFT JOIN, GROUP BY |
| 17 | Intermediate | Subscriptions per location using RIGHT JOIN | RIGHT JOIN |
| 18 | Intermediate | Readings with station, city and data source | Multiple table JOIN (4 tables) |
| 19 | Intermediate | Average temperature and peak rainfall per country | JOIN, GROUP BY, aggregates |
| 20 | Intermediate | Readings hotter than the overall average | Scalar subquery |
| 21 | Intermediate | Locations with at least one active alert | Subquery with IN |
| 22 | Intermediate | Locations without any weather station | NOT EXISTS |
| 23 | Intermediate | Cities needing attention | UNION |
| 24 | Intermediate | Days grouped by rainfall category | CASE inside GROUP BY |
| 25 | Intermediate | Forecast lead time and weekday | Date functions (DATEDIFF, DATENAME) |
| 26 | Intermediate | Data sources that issue several forecasts | JOIN, GROUP BY, HAVING |
| 27 | Intermediate | Alert duration in hours | Date functions (DATEDIFF), JOIN |
| 28 | Intermediate | Daily maximum temperature versus climate normal | Multiple JOIN, temperature comparison |
| 29 | Intermediate | Active subscriptions per user | LEFT JOIN with condition in ON, COUNT DISTINCT |
| 30 | Intermediate | Data source profile by source type | GROUP BY, conditional aggregate |
| 31 | Advanced | Days wetter than the station's own average | Correlated subquery |
| 32 | Advanced | Most recently issued forecast per location | Correlated subquery with MAX |
| 33 | Advanced | Temperature anomaly against the climate normal | CTE, JOIN, CASE, weather anomaly analysis |
| 34 | Advanced | Latest measurement per station | ROW_NUMBER, CTE |
| 35 | Advanced | Rainfall ranking on 14 July 2026 | RANK, rainfall analysis |
| 36 | Advanced | Hottest stations within each country | DENSE_RANK with PARTITION BY, temperature comparison |
| 37 | Advanced | Cumulative rainfall per station | Window SUM (running total), rainfall analysis |
| 38 | Advanced | Day-over-day temperature change | LAG, climate trend analysis |
| 39 | Advanced | Three-day moving average temperature | Window AVG with ROWS frame, climate trend analysis |
| 40 | Advanced | Forecast accuracy by data source | Two CTEs, ABS, RANK over aggregate |
| 41 | Advanced | Rainfall anomaly against the monthly normal | CTE, EOMONTH, CASE, rainfall analysis |
| 42 | Advanced | Unusually warm or cold readings within a country | CTE, window AVG and STDEV, z-score anomaly |
| 43 | Advanced | Temperature quartiles | NTILE |
| 44 | Advanced | Subscribers who would be notified per active alert | Two CTEs, severity ranking, LEFT JOIN |
| 45 | Advanced | Alert profile per country (cross-tab) | Conditional aggregation |

Topics covered: SELECT/WHERE/ORDER BY, DISTINCT, TOP, BETWEEN, IN, LIKE, aggregates, GROUP BY/HAVING, INNER/LEFT/RIGHT JOIN, multi-table joins, subqueries, correlated subqueries, CASE, UNION, date functions, CTEs, window functions (ROW_NUMBER, RANK, DENSE_RANK, NTILE, LAG, running and moving aggregates), climate trend analysis, anomaly analysis, rainfall analysis and temperature comparison.

## 15. Views

| View | Purpose |
|---|---|
| `vw_LatestStationMeasurement` | Most recent reading of every station with its place |
| `vw_ActiveAlerts` | Active alerts with numeric severity level and a flag for alerts past their expiry time |
| `vw_DailyClimateAnomaly` | Daily summaries next to the monthly climate normal, with temperature and rainfall comparison |
| `vw_ForecastVsActual` | Every forecast with the observed values for its date when available (LEFT JOIN) |

## 16. Stored Procedures

| Procedure | Purpose | Notable error numbers |
|---|---|---|
| `usp_GetStationWeatherHistory` | Readings of a station between two dates | 50010, 50011 |
| `usp_RebuildDailySummary` | Recompute one station-day summary from raw measurements with MERGE | 50012, 50013 |
| `usp_IssueAlert` | Create an active alert of a given duration, return its ID | 50020, 50021 |
| `usp_SubscribeUser` | Add a subscription; duplicate key translated to a clear message | 50030, 50031, 50032 |
| `usp_ExpireAlerts` | Mark Active alerts past their expiry as Expired | |

Examples that change data are wrapped in transactions that are rolled back.

## 17. Triggers

| Trigger | Table / event | Rule |
|---|---|---|
| `trg_WeatherMeasurements_ValidateStation` | `WeatherMeasurements` AFTER INSERT | No measurement for a decommissioned station or dated before installation (error 50101) |
| `trg_AlertSubscriptions_ActiveUserOnly` | `AlertSubscriptions` AFTER INSERT | Only active users can subscribe (50102) |
| `trg_WeatherAlerts_NoReactivation` | `WeatherAlerts` AFTER UPDATE | An Expired or Cancelled alert cannot become Active again (50103) |

These rules need information from another table or from the old and new row, which CHECK constraints cannot see. On violation the trigger rolls back the transaction and raises the error with `THROW`.

## 18. Indexes

Every PRIMARY KEY and UNIQUE constraint already creates an index; because several composite unique keys start with a foreign-key column, joins on `WeatherMeasurements.StationID`, `DailyWeatherSummary.StationID`, `ClimateNormals.LocationID`, `WeatherForecasts.LocationID` and `AlertSubscriptions.UserID` are already supported. SQL Server does not index foreign keys automatically, so `11_indexes.sql` adds indexes for the remaining foreign keys (`WeatherStations.LocationID` and `.SourceID`, `ClimateNormals.SourceID`, `WeatherForecasts.SourceID`, `AlertSubscriptions.LocationID`) and query-driven indexes: `WeatherAlerts (LocationID, AlertStatus)`, `WeatherAlerts (AlertStatus, ExpiresAt)`, `WeatherMeasurements (MeasuredAt)`, `DailyWeatherSummary (SummaryDate)` and `WeatherForecasts (ForecastDate)`, the last three with included columns. No performance figures are claimed; the effect should be compared with execution plans in SSMS on a larger data set.

## 19. Testing

**Written:** `tests/validation_tests.sql` is a self-reporting script (PASS/FAIL per test, then a summary) covering table and key existence, the 11 foreign keys, constraint counts, row counts, orphan rows, data consistency, rejection of invalid data by constraints, views, stored procedures and triggers. Tests that change data are rolled back. `tests/run_query_scripts.sql` runs scripts 05 to 11 in SQLCMD mode and stops at the first error.

**Verified outside SQL Server:**

- All dummy rows satisfy every CHECK, UNIQUE and FOREIGN KEY rule (Python check).
- The number of constraints in `03_constraints.sql` matches the counts asserted by the tests (9 UNIQUE, 48 CHECK, 16 DEFAULT, 11 FOREIGN KEY).
- The 45 queries and the 4 view bodies were executed on a SQLite stand-in with small shims for T-SQL date functions, only to confirm column names and plausible row counts. The z-score query (Q42) could not run there and its expectation was computed in Python.
- The data-consistency and orphan-row test queries return zero violations on the same stand-in.

**Not verified (must be run in SSMS):** the T-SQL-specific parts (TRY/CATCH, THROW, MERGE, triggers, procedures, `ALTER TABLE ... DEFAULT`), actual SQL Server output of every query, execution plans, and the behaviour of the rolled-back examples. No SQL Server result is claimed in this report.

## 20. Limitations

- Not executed on SQL Server by the author of the scripts; expect to fix small syntax or version issues on first run.
- Dummy data is small (10 to 15 rows per table), so trend and anomaly queries are illustrations, not statistics; spot readings are not true daily means.
- Severity and other enumerations are text CHECK lists, not lookup tables.
- `DailyWeatherSummary` can disagree with raw measurements if edited by hand; it must be rebuilt with `usp_RebuildDailySummary`.
- One climate-normal period per location and month is assumed by `vw_DailyClimateAnomaly`.
- No user interface, authentication, auditing table or time-zone conversion; all timestamps are stored as given.
- Index choices are reasoned from the schema, not measured.

## 21. Future Improvements

- Run the scripts on SQL Server, fix any issues, and add real screenshots of results.
- Load larger public data sets and measure index benefit with execution plans.
- Add lookup tables for alert type, severity and condition, with a severity rank column.
- Add an audit table and temporal tables for alert and station history.
- Use the `geography` type for coordinates and spatial queries such as nearest station.
- Partition `WeatherMeasurements` by month; add scheduled jobs for `usp_RebuildDailySummary` and `usp_ExpireAlerts`.
- Add a thin API or dashboard on top of the views.

## 22. Conclusion

The project delivers a normalized (3NF, BCNF) ten-table relational design for weather observation, forecasting, climate baselines and alerting, together with a Chen-notation ER diagram, a physical schema diagram, a relationship overview, a complete T-SQL implementation (tables, constraints, data, 45 queries, four views, five procedures, three triggers, ten indexes), validation scripts and documentation. The diagrams, SQL scripts and documentation were produced from one specification to keep them consistent. The main remaining step is to execute the scripts on SQL Server and record the real results.
