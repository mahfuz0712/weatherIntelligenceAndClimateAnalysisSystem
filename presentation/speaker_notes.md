# Speaker Notes

## Slide 1: Title
Good morning. My project is the Weather Intelligence and Climate Analytics System, a relational database on Microsoft SQL Server. Today I present the database design: the ER diagram and the schema diagram. The SQL implementation and queries follow in the next presentation.

## Slide 2: Why this database exists
Weather data comes from many sources and places and serves different purposes: observation, reporting, forecasting and warnings. In spreadsheets, place names repeat, units mix and nothing stops impossible values. My three objectives: model the data relationally in third normal form, protect integrity with constraints, and enable climate analytics. I use SQL Server with T-SQL, SSMS, draw.io and VS Code.

## Slide 3: Architecture
Ten tables in four domains, with the same colours as the diagrams. Reference data: Locations and DataSources. Observations: stations, raw measurements and daily summaries. Climate and forecasts: climate normals and forecasts. Alerting and users: alerts, users and subscriptions. In total there are eleven foreign keys, and every table is in 3NF and BCNF.

## Slide 4: ER diagram (switch to VS Code and zoom)
This is Chen notation. Rectangles are entities, diamonds relationships, ellipses attributes. Underlined attributes are keys. The double rectangles are weak entities: a measurement and a daily summary only exist for a station, so they are identified by the station plus a timestamp or date, shown as the dashed-underlined partial key. The double diamonds are the identifying relationships. Dashed ellipses are derived attributes, the daily aggregates, because they can be recomputed from measurements. Coordinates is a composite attribute. A double line is total participation, for example every station must be hosted by a location. Start from LOCATION: it is the hub with five relationships. USER to LOCATION is many-to-many through SUBSCRIBES_TO, which becomes the table AlertSubscriptions.

## Slide 5: Relational view
When the ER diagram is mapped to tables, every 1-to-N relationship becomes a foreign key in the child table. Eleven foreign keys, all NOT NULL, so a child always has exactly one parent, while a parent may have none, for example a location without a station yet. The many-to-many is resolved by AlertSubscriptions, which holds two foreign keys and the relationship attributes.

## Slide 6: Schema diagram (switch to VS Code and zoom)
The physical design: every table with all columns and exact SQL Server types. Identity columns are auto-increment keys. Columns marked NULL are optional; all others are NOT NULL. Footer rows show composite unique constraints, for example one measurement per station and timestamp. Decimal types are used for physical quantities to avoid floating-point rounding.

## Slide 7: Normalization
Start from one flat table. First normal form removes repeating groups. Second normal form removes partial dependencies: station details depend on the station, not on each reading. Third normal form removes transitive dependencies such as station to location to coordinates. Each determinant is a candidate key, so the design is also in BCNF. One honest trade-off: DailyWeatherSummary stores derived values for reporting speed; it is still in 3NF, and a stored procedure rebuilds it from the raw data.

## Slide 8: Integrity rules
The rules are in the database, not in an application: primary keys, UNIQUE (one reading per station and timestamp), CHECK (temperature range, humidity 0 to 100, expiry after issue), foreign keys with NO ACTION so history is not erased, one CASCADE for subscriptions of a deleted user, and defaults.

## Slide 9: Status and next steps
Phases one to three are complete. The SQL scripts, 45 queries, views, procedures, triggers, indexes and validation tests are written; the next step is to run them on SQL Server and show the real results on 15 December. Thank you. Questions are welcome.
