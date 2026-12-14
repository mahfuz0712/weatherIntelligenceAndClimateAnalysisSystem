# Presentation Outline

Weather Intelligence & Climate Analytics System. About 12 to 15 minutes. The slide deck is `Weather_Intelligence_Presentation.pptx`.

| # | Slide | Key points | Time |
|---|-------|-----------|------|
| 1 | Title | Project name, author, course, date | 0:30 |
| 2 | Why this database exists | Problem (scattered weather data), three objectives, technology stack | 1:30 |
| 3 | Architecture | 10 tables in 4 domains, 11 foreign keys, 3NF/BCNF | 1:30 |
| 4 | ER diagram (Chen notation) | Entities, weak entities, relationships, key and derived attributes, cardinality; open the `.drawio` in VS Code and zoom | 3:00 |
| 5 | Relational view | The 11 foreign keys in a table, the M:N resolved by `AlertSubscriptions`, mandatory participation | 1:30 |
| 6 | Database schema | All columns and SQL Server types, constraints, composite UNIQUE keys; open `Database_Schema.drawio` | 2:30 |
| 7 | Normalization | UNF to 1NF, 2NF, 3NF; the deliberate trade-off in `DailyWeatherSummary` | 1:30 |
| 8 | Integrity rules | PK, UNIQUE, CHECK, FK, CASCADE exception, DEFAULT with real examples | 1:30 |
| 9 | Status and next steps | What is done; what comes next (SQL run, 45 queries, views, procedures, triggers, indexes, tests); questions | 1:00 |

## For the 15 December presentation (add or replace slides)

| Slide | Content |
|-------|---------|
| Implementation | The 11 scripts and run order; screenshot of tables created in SSMS |
| Dummy data | Row counts per table; the design choices that make queries interesting |
| Query highlights | One query per level with its result screenshot: Q16 (LEFT JOIN), Q33 (CTE anomaly), Q35 (RANK), Q38 (LAG) |
| Views, procedures, triggers | Example call and result for each |
| Testing | Output of `tests/validation_tests.sql` (Passed/Failed totals) |

Take screenshots only from a real run in SSMS and save them in `screenshots/`.
