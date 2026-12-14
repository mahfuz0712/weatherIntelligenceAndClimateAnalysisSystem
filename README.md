# Weather Intelligence & Climate Analytics System

University DBMS Lab Final project. Relational database `WeatherIntelligenceDB` on Microsoft SQL Server (T-SQL): 10 tables in 3NF, 11 foreign keys.

## Current status

| Phase | Status |
|-------|--------|
| 1 Requirements and architecture | Done |
| 2 Database design and normalization | Done |
| 3 Editable draw.io diagrams | Done |
| 4-7 SQL scripts 01-11 (database, tables, constraints, data, 45 queries, views, procedures, triggers, indexes) | Written; **not yet executed on SQL Server** |
| 8 Validation tests (`tests/validation_tests.sql`, `tests/run_query_scripts.sql`) | Written; **not yet executed on SQL Server** |
| 9 Report (`documentation/project_report.md`, 22 sections) | Written |
| 10 Presentation (pptx, outline, speaker notes) and 42 viva questions | Written |

## How to run the SQL (SSMS)

Open each file from `database/` in SQL Server Management Studio and execute it, in this order:

| Order | File | What it does |
|-------|------|--------------|
| 1 | `01_create_database.sql` | Creates `WeatherIntelligenceDB` (drops it first if it exists) |
| 2 | `02_create_tables.sql` | 10 tables with columns, IDENTITY and primary keys |
| 3 | `03_constraints.sql` | UNIQUE, DEFAULT, CHECK and FOREIGN KEY constraints |
| 4 | `04_insert_dummy_data.sql` | 10-15 rows per table (run once on empty tables) |
| 5 | `05_basic_queries.sql` | Queries 1-15 |
| 6 | `06_intermediate_queries.sql` | Queries 16-30 |
| 7 | `07_advanced_queries.sql` | Queries 31-45 |
| 8 | `08_views.sql` | 4 views |
| 9 | `09_stored_procedures.sql` | 5 stored procedures with rolled-back examples |
| 10 | `10_triggers.sql` | 3 triggers with examples |
| 11 | `11_indexes.sql` | 10 nonclustered indexes |

Requires SQL Server 2016 SP1 or later (uses `CREATE OR ALTER`, `EOMONTH`, window functions). Scripts 01-04 must be run in order on a fresh database because the dummy data relies on IDENTITY values starting at 1.

## Run the tests

After scripts 01-11 succeed, open `tests/validation_tests.sql` in SSMS and execute it. It prints PASS/FAIL per test and a summary; tests that change data are rolled back. `tests/run_query_scripts.sql` (SQLCMD mode) runs scripts 05-11 and stops at the first error.

## Open the diagrams

1. Install the VS Code extension **Draw.io Integration** (`hediet.vscode-drawio`).
2. Open any file in `diagrams/`: `ER_Diagram.drawio` (Chen notation), `Database_Schema.drawio` (physical schema, crow's foot), `Database_Relationships.drawio` (relationship overview).

## Repository structure

```
database/        T-SQL scripts 01-11
diagrams/        .drawio files + generate_diagrams.py (optional helper)
documentation/   project_report.md, viva_questions.md, phase1_*.md, phase2_*.md, schema_specification.md
presentation/    Weather_Intelligence_Presentation.pptx, presentation_outline.md, speaker_notes.md, images/
screenshots/     real screenshots, added after the scripts are run
tests/           validation_tests.sql, run_query_scripts.sql
```

## Single source of truth

`documentation/schema_specification.md` is the authoritative column-level schema. `02_create_tables.sql`, `03_constraints.sql`, the schema/relationship diagrams and the attribute lists of the ER diagram were produced from the same specification, so table names, column names, types and constraints agree.

## Verification honesty

Nothing here was run on SQL Server. What was checked outside SQL Server: all dummy rows satisfy every CHECK, UNIQUE and FOREIGN KEY rule (checked in Python); the 45 queries and the 4 view bodies were run on a SQLite stand-in with small shims for T-SQL date functions, only to confirm column names and that results look sensible. T-SQL-specific blocks (TRY/CATCH, triggers, procedures, `ALTER TABLE ... DEFAULT`) could not be parsed by the available tooling and still need a real run. Expected results in the query comments describe what the dummy data should produce; they are not captured output.
