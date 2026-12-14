# Phase 2 — Database Design and Normalization

**Database:** `WeatherIntelligenceDB` · **Tables:** 10 · **Foreign keys:** 11 · **Target normal form:** 3NF

The complete column-level specification (types, nullability, keys, defaults, CHECK rules, FK actions) is in [`schema_specification.md`](schema_specification.md). This document explains *why* the design looks the way it does and proves its normal form.

---

## 1. Normalization walk-through

### 1.1 Starting point: one flat table (UNF)

A naive design stores everything in a single spreadsheet-like table:

```
WeatherRecord(RecordID, City, Region, Country, Latitude, Longitude, ElevationM, TimeZone,
              StationCode, StationName, StationType, InstalledDate,
              SourceName, SourceType, SourceReliability,
              MeasuredAt, TemperatureC, HumidityPct, PressureHPa, WindSpeedKmh, RainfallMm, ...,
              Forecasts{ForecastDate, MinTemp, MaxTemp, ...},      -- repeating group
              Alerts{AlertType, Severity, ...})                    -- repeating group
```

Problems: place and station details repeat on every measurement (update anomaly), a station cannot exist before its first measurement (insertion anomaly), deleting the last measurement of a station loses the station (deletion anomaly), and forecasts and alerts are repeating groups.

### 1.2 First Normal Form (1NF)

- Remove repeating groups: forecasts and alerts become their own relations.
- Ensure every attribute is atomic (one temperature value, one timestamp, no comma-separated lists).
- Every relation gets a primary key.

### 1.3 Second Normal Form (2NF)

The measurement relation has the natural key `(StationCode, MeasuredAt)`. Station attributes (`StationName`, `StationType`, place and source details) depend on `StationCode` alone, a partial dependency. They move to `WeatherStations`; `WeatherMeasurements` keeps only attributes that depend on the whole key.

The same step gives `DailyWeatherSummary` (key: station + date), `ClimateNormals` (key: place + month + period) and `WeatherForecasts` (key: place + source + issue time + forecast date).

### 1.4 Third Normal Form (3NF)

Transitive dependencies are removed:

- `StationCode → City → Latitude, Longitude, ElevationM, TimeZone`: place attributes move to `Locations`; the station keeps only `LocationID`.
- `StationCode → SourceName → SourceType, ReliabilityRating`: source attributes move to `DataSources`; the station keeps only `SourceID`.
- `UserID → (user attributes)` and the user–place relationship are separated, with `AlertSubscriptions` holding the relationship.

## 2. Functional dependencies and normal-form proof per table

Notation: `A → B` means A determines B. "Key" means every non-key attribute depends on the key, the whole key, and nothing but the key.

| Table | Candidate keys | Determinants (all are keys) | Normal form |
|-------|----------------|-----------------------------|-------------|
| `DataSources` | `SourceID`; `SourceName` | `SourceID → all`; `SourceName → all` | 3NF (BCNF) |
| `Locations` | `LocationID`; `(City, Region, Country)` | both keys determine all other columns | 3NF (BCNF) |
| `Users` | `UserID`; `Email` | both keys determine all other columns | 3NF (BCNF) |
| `WeatherStations` | `StationID`; `StationCode` | both keys determine all other columns | 3NF (BCNF) |
| `WeatherMeasurements` | `MeasurementID`; `(StationID, MeasuredAt)` | both keys determine all measurement columns | 3NF (BCNF) |
| `DailyWeatherSummary` | `SummaryID`; `(StationID, SummaryDate)` | both keys determine all aggregate columns | 3NF (BCNF) — see 3.1 |
| `ClimateNormals` | `NormalID`; `(LocationID, MonthNumber, PeriodStartYear, PeriodEndYear)` | both keys determine all other columns | 3NF (BCNF) |
| `WeatherForecasts` | `ForecastID`; `(LocationID, SourceID, IssuedAt, ForecastDate)` | both keys determine all other columns | 3NF (BCNF) |
| `WeatherAlerts` | `AlertID` | `AlertID → all` | 3NF (BCNF) |
| `AlertSubscriptions` | `SubscriptionID`; `(UserID, LocationID, NotificationChannel)` | both keys determine all other columns | 3NF (BCNF) |

Because every non-trivial determinant in every table is a candidate key, each table is also in BCNF.

## 3. Deliberate decisions and honest trade-offs

### 3.1 `DailyWeatherSummary` stores derived values

`MinTempC`, `MaxTempC`, `AvgTempC`, `TotalRainfallMm`, `AvgHumidityPct`, `MaxWindSpeedKmh` and `MeasurementCount` can be recomputed from `WeatherMeasurements`. This does **not** violate 3NF (each value depends on the key `(StationID, SummaryDate)`), but it is data-level redundancy: the summary could disagree with the raw rows if they are edited separately.

Reason for keeping it: daily reporting, climate-trend and anomaly queries over many years are far cheaper against one row per station-day than against raw observations. Mitigation: a `CHECK` enforces `MinTempC <= AvgTempC <= MaxTempC`, and a Phase 7 stored procedure will be the single way to (re)build summaries from measurements.

### 3.2 No `CountryCode` column

`Country → CountryCode` would be a transitive dependency inside `Locations`. A separate `Countries` table would fix it but add an eleventh table for one attribute. The design stores `Country` only.

### 3.3 `TimeZone` stays in `Locations`

Time zone is not determined by country alone (many countries have several), so it depends on the place and belongs in `Locations`.

### 3.4 Enumerated values as `CHECK` lists, not lookup tables

`AlertType`, `Severity`, `StationType`, `UserRole` and similar columns use `CHECK ... IN (...)`. A lookup table per enumeration would be the stricter option but would multiply small tables. Known consequence: `Severity` has an order (Advisory < Watch < Warning < Emergency) that text cannot express, so queries comparing severity will use a `CASE` expression to map it to a rank. This is stated here so it is not mistaken for an oversight.

### 3.5 `WeatherAlerts.AlertStatus` is partly derivable

`Expired` could be inferred from `ExpiresAt`, but `Cancelled` cannot, so the status is stored. A Phase 7 trigger or procedure will keep `Expired` consistent.

### 3.6 `DataSources` links to stations, normals and forecasts, not to measurements

A measurement's source is its station's source. Adding `SourceID` to `WeatherMeasurements` would store the same fact twice, so it is deliberately absent. Source reliability per measurement is obtained through a join.

### 3.7 `Users.PasswordHash`

Present only so `Users` is a realistic entity. No authentication logic is implemented. Dummy rows will contain placeholder strings, not real hashes.

## 4. Data-type rationale

| Choice | Reason |
|--------|--------|
| `INT IDENTITY` surrogate keys | Small, fast joins, stable even if natural keys change |
| `BIGINT` for `MeasurementID` | Largest table; avoids future key exhaustion |
| `DECIMAL(p,s)` for all physical quantities | Exact, no floating-point rounding; precision fits the CHECK range (e.g. `DECIMAL(5,2)` holds −90.00…60.00 °C) |
| `DECIMAL(9,6)` for latitude/longitude | About 0.1 m resolution; range −180…180 fits |
| `DATETIME2(0)` for timestamps | Second precision, no fractional-second storage; modern replacement for `DATETIME` |
| `DATE` for calendar facts | Installed date, summary date and forecast date have no time component |
| `NVARCHAR` for names and text | Place and organisation names may contain non-ASCII characters |
| `BIT` for flags | `IsActive` |
| `TINYINT` / `SMALLINT` | Ratings, month numbers, percentages, years, counts: smallest type that fits |

## 5. Constraint strategy

| Kind | Where | Purpose |
|------|-------|---------|
| Primary key | every table | entity integrity |
| Foreign key (11) | see below | referential integrity |
| `UNIQUE` | natural keys and business keys (e.g. one measurement per station and timestamp) | prevent duplicates |
| `CHECK` | physical ranges, enumerations, date ordering, min ≤ avg ≤ max | domain integrity |
| `DEFAULT` | `IsActive`, `CreatedAt`, `StationStatus`, `AlertStatus`, `RainfallMm`, … | sensible initial values |
| `NOT NULL` | everything except genuinely optional attributes (marked `NULL` in the schema diagram) | no hidden missing data |

### Foreign-key actions

| FK | ON DELETE | ON UPDATE | Reason |
|----|-----------|-----------|--------|
| all except below | `NO ACTION` | `NO ACTION` | Observations and forecasts are history; deleting a parent must be refused, not silently erase data. Stations are retired with `StationStatus = 'Decommissioned'`, not deleted. |
| `AlertSubscriptions → Users` | `CASCADE` | `NO ACTION` | A subscription has no meaning without its user. SQL Server's multiple-cascade-path restriction is not triggered because `Users` and `Locations` are independent roots. |

## 6. Indexing notes for later phases

SQL Server creates an index for each `PRIMARY KEY` and `UNIQUE` constraint automatically but **not** for foreign-key columns. Phase 7 will add indexes only where a query needs them, with the intended candidates being FK columns used in joins (`WeatherStations.LocationID`, `WeatherForecasts.LocationID`, `WeatherAlerts.LocationID`, `AlertSubscriptions.LocationID`) and time-range access on `WeatherAlerts(IssuedAt, ExpiresAt)`. The composite unique key on `WeatherMeasurements(StationID, MeasuredAt)` already supports per-station time-range scans. Index benefit will be explained from the schema, not from invented timings.

## 7. Notes on the Phase 3 diagrams

| File | Shows | Notation |
|------|-------|----------|
| `diagrams/ER_Diagram.drawio` | Chen notation: 9 entities (2 weak), 10 relationships (1 M:N), 76 attribute ellipses with key, partial-key, derived and composite attributes, total participation and 1/N/M cardinality | Chen (rectangles, diamonds, ellipses) |
| `diagrams/Database_Schema.drawio` | every table with all columns, SQL Server types, `IDENTITY`, `NULL`, PK/FK/UQ markers, composite `UNIQUE` footers, FK connectors | Same connector notation |
| `diagrams/Database_Relationships.drawio` | key columns only (PK and FK) per table, 11 labelled FK connectors, relationship table with ON DELETE actions | Same connector notation |

Design of the layout: tables sit in four columns so that every connector runs only between neighbouring columns. Connectors are fixed orthogonal polylines starting at the exact foreign-key row of the child table. Parent ends are spread slightly apart inside the primary-key row when several connectors arrive on the same side, so no two connectors overlap. Colours mark the four domains.

**Verification performed (static, in this session):** every `.drawio` file is well-formed XML; entity names, column names, column order, SQL types and the 11 source→target relationships were parsed back out of each file and compared with the single specification, with zero mismatches; a geometry check found no crossing connectors, no connector passing through a table, and no overlapping tables.

**Not verified:** the files were not opened in the draw.io application in this session, so on-screen rendering has not been seen. Open each file once in VS Code before presenting.
