# Viva Questions and Answers

Weather Intelligence & Climate Analytics System (`WeatherIntelligenceDB`, SQL Server). The answers refer to the actual files in this repository.

## A. Project and design

**1. What is your project about?**
A relational database for weather observations, forecasts, climate normals and alerts. It has 10 tables in third normal form on Microsoft SQL Server, with diagrams, T-SQL scripts, 45 queries, views, stored procedures, triggers and indexes.

**2. Why did you choose this topic?**
Weather data has several kinds of facts with different grains (a reading, a day, a month, a forecast, an alert), which makes it a good case for normalization, joins, window functions and constraints.

**3. List the tables and group them.**
Reference data: `Locations`, `DataSources`. Observations: `WeatherStations`, `WeatherMeasurements`, `DailyWeatherSummary`. Climate and forecasts: `ClimateNormals`, `WeatherForecasts`. Alerting and users: `WeatherAlerts`, `Users`, `AlertSubscriptions`.

**4. How many relationships are there and of what type?**
Eleven foreign keys, all one-to-many. In the Chen ER diagram they appear as nine 1:N relationships plus one M:N relationship (`SUBSCRIBES_TO` between USER and LOCATION), which is the table `AlertSubscriptions` with its two foreign keys.

**5. Which relationship is many-to-many and how is it resolved?**
Users and Locations. One user can follow many locations and a location can be followed by many users. The associative table `AlertSubscriptions` holds `UserID` and `LocationID` plus the relationship attributes (minimum severity, channel, subscribed-at, active flag).

**6. Why is `Location` separate from `WeatherStation`?**
Several stations can serve one place (Dhaka has two), and forecasts, climate normals and alerts belong to the place, not to an instrument. Keeping them separate avoids repeating coordinates on every station and measurement.

**7. Why does `DataSources` connect to stations, normals and forecasts but not to measurements?**
A measurement's source is its station's source. Storing `SourceID` in `WeatherMeasurements` too would record the same fact twice. The source of a measurement is found with a join.

## B. ER modelling

**8. Explain the notation in your ER diagram.**
Chen notation: rectangle = entity, double rectangle = weak entity, diamond = relationship, double diamond = identifying relationship, ellipse = attribute, underlined = key, dashed underline = partial key, dashed ellipse = derived attribute, ellipse with children = composite attribute, double line = total participation, labels 1/N/M = cardinality.

**9. Which entities are weak and why?**
`WEATHER_MEASUREMENT` (partial key `MeasuredAt`) and `DAILY_WEATHER_SUMMARY` (partial key `SummaryDate`). A measurement or a daily summary has no meaning without its station, and is identified by the station plus a timestamp or date.

**10. What is an identifying relationship?**
The relationship between a weak entity and its owner (`RECORDS` and `SUMMARISES`), drawn as a double diamond. The weak entity's key is the owner's key combined with its partial key.

**11. Which attributes are derived?**
The stored daily aggregates in `DAILY_WEATHER_SUMMARY` (min, max and average temperature, total rainfall, average humidity, maximum wind speed, measurement count). They can be recomputed from the raw measurements.

**12. Which attribute is composite?**
`Coordinates` of LOCATION, made of `Latitude` and `Longitude`. It is stored as two columns.

**13. What does total participation mean in your diagram?**
Every child must be related to a parent: every station is hosted by a location and operated by a source, every measurement belongs to a station, and so on. It matches the foreign-key columns being `NOT NULL`.

**14. Why are foreign-key columns not shown as attributes in the ER diagram?**
In an ER model the relationship itself expresses the link. The foreign key is introduced only when the ER diagram is mapped to tables. The schema diagram shows the foreign-key columns.

**15. How do you map weak entities and the M:N relationship to tables?**
Each becomes a table with its own surrogate primary key (`MeasurementID`, `SummaryID`, `SubscriptionID`), a foreign key to the owner or to both participants, and a UNIQUE constraint that keeps the natural identity (for example `StationID` + `MeasuredAt`).

## C. Normalization

**16. What is normalization and why is it needed?**
Organising data to remove redundancy and anomalies. A flat table that repeated place, station and source details on every reading would have update, insertion and deletion anomalies.

**17. Explain 1NF, 2NF and 3NF with an example from your project.**
1NF: atomic values, no repeating groups, so forecasts and alerts are separate tables. 2NF: no partial dependency on part of a composite key, so station details depend on the station and live in `WeatherStations`, not in each measurement. 3NF: no transitive dependency, so station to location to coordinates is split into `WeatherStations` and `Locations`.

**18. Is your design in BCNF?**
Yes. In every table the only determinants are candidate keys (the surrogate key and the natural unique key).

**19. `DailyWeatherSummary` stores values computed from measurements. Is that a normalization violation?**
It is not a 3NF violation because each value depends on the key (station and date). It is data redundancy, kept on purpose for fast reporting. The risk of inconsistency is handled by CHECK `MinTempC <= AvgTempC <= MaxTempC` and by the procedure `usp_RebuildDailySummary`.

**20. Why is there no `CountryCode` column?**
`Country -> CountryCode` would be a transitive dependency inside `Locations`; fixing it would need an extra table for one attribute.

**21. What is the difference between a primary key and a UNIQUE constraint?**
Both guarantee uniqueness. A table has one primary key and it cannot be NULL; a table can have many UNIQUE constraints (for example `Email`, `StationCode`, `(StationID, MeasuredAt)`). Both create an index.

## D. Constraints and keys

**22. Why did you use surrogate keys?**
`INT IDENTITY` keys are small and fast to join and stay stable if business values change. Natural keys are protected with UNIQUE.

**23. Give three examples of CHECK constraints.**
`TemperatureC BETWEEN -90 AND 60`, `HumidityPct BETWEEN 0 AND 100`, and the table-level rule `ExpiresAt > IssuedAt` on `WeatherAlerts`.

**24. What are your foreign-key delete rules and why?**
`NO ACTION` for all except `AlertSubscriptions -> Users`, which is `CASCADE`. Observations and forecasts are history and must not be erased silently; a subscription has no meaning without its user. Stations are retired with `StationStatus = 'Decommissioned'` instead of being deleted.

**25. Why `DECIMAL` and not `FLOAT` for temperature?**
`DECIMAL` is exact, so values and comparisons are not affected by floating-point rounding, and its precision documents the allowed range.

**26. Why `DATETIME2(0)` instead of `DATETIME`?**
It is the modern type, with a wider date range, and `(0)` stores whole seconds, which is enough for this data.

## E. SQL

**27. What is the difference between WHERE and HAVING?**
WHERE filters rows before grouping; HAVING filters groups after aggregation. Example: query 10 keeps countries with more than one location.

**28. Explain INNER, LEFT and RIGHT JOIN with an example from the project.**
INNER JOIN returns only matches (stations with their cities). LEFT JOIN keeps every row of the left table: query 16 lists all locations with their station counts, and Nairobi appears with 0. RIGHT JOIN keeps every row of the right table: query 17 does the same from the subscriptions side.

**29. What is a correlated subquery? Give an example.**
A subquery that refers to the outer query and is evaluated per outer row. Query 31 finds days whose rainfall is above the average of the same station.

**30. What is a CTE and why use one?**
A named temporary result set defined with `WITH`. It makes complex queries readable, for example query 33 (temperature anomaly) and query 40 (forecast accuracy).

**31. Difference between RANK, DENSE_RANK and ROW_NUMBER?**
ROW_NUMBER gives unique consecutive numbers; RANK gives equal values the same rank and skips numbers after ties; DENSE_RANK gives equal values the same rank without gaps. Query 35 uses RANK (three stations with 0 mm share rank 7), query 36 uses DENSE_RANK per country, query 34 uses ROW_NUMBER.

**32. What does `LAG` do and where did you use it?**
It reads a value from the previous row in a window. Query 38 computes the day-over-day temperature change per station.

**33. How did you calculate a temperature or rainfall anomaly?**
Daily or observed values are joined with `ClimateNormals` for the same location and month. Temperature anomaly = observed minus normal; rainfall is compared with the monthly normal divided by the number of days in the month.

**34. Why `NOT EXISTS` instead of `NOT IN`?**
`NOT IN` returns no rows if the subquery contains a NULL; `NOT EXISTS` is not affected by NULLs.

## F. Views, procedures, triggers, indexes

**35. What is a view and which views did you create?**
A stored query that behaves like a table. `vw_LatestStationMeasurement`, `vw_ActiveAlerts`, `vw_DailyClimateAnomaly`, `vw_ForecastVsActual`.

**36. Why a stored procedure for rebuilding daily summaries?**
It is the single controlled way to recompute `DailyWeatherSummary` from the raw measurements, using one atomic `MERGE`, so the redundant table stays consistent.

**37. Why triggers when you already have CHECK and FOREIGN KEY constraints?**
CHECK constraints cannot read other tables or compare old and new values. The triggers enforce: no measurement for a decommissioned station or before installation, no subscription for an inactive user, no reactivation of an expired alert.

**38. Which indexes did you add and why?**
Indexes on foreign keys that SQL Server does not index automatically, and a few query-driven indexes (alert status and expiry, measurement time, daily summary date, forecast date). Foreign keys that are already the leading column of a unique key are not indexed again.

## G. Honesty and testing

**39. Did you run the project on SQL Server?**
State what is true at the time of the viva. As delivered, the scripts were statically checked and the data and queries were sanity-checked on a stand-in database, but they had not been executed on SQL Server. After you run them, quote the results from `tests/validation_tests.sql` and show screenshots.

**40. How do you test the database?**
`tests/validation_tests.sql` checks existence of tables, keys and foreign keys, constraint counts, row counts, orphan rows, data consistency, rejection of invalid data, views, procedures and triggers, and prints PASS or FAIL per test. Data-changing tests are rolled back.

**41. What are the limitations of your project?**
Small dummy data set, text-based enumerations instead of lookup tables, a redundant summary table that needs rebuilding, one climate-normal period per month assumed, and no user interface.

**42. What would you improve next?**
Run and tune on SQL Server with larger data, add lookup tables with a severity rank, use the `geography` type, add audit and temporal tables, partition the measurements table, and schedule the summary and expiry procedures.
