# Weather Intelligence & Climate Analytics System

University DBMS Lab Final project. Relational database `WeatherIntelligenceDB` on Microsoft SQL Server (T-SQL): 10 tables in 3NF, 11 foreign keys.

## Current status

| Phase | Status |
|-------|--------|
| 1 Requirements and architecture | Done |
| 2 Database design and normalization | Done |
| 3 Editable draw.io diagrams | Done |
| 4-10 SQL scripts, data, 45 queries, views/procedures/triggers/indexes, tests, report, presentation, viva | Not started |

Nothing in this repository has been executed against SQL Server yet. No SQL scripts exist yet.

## Open the diagrams

1. Install the VS Code extension **Draw.io Integration** (`hediet.vscode-drawio`).
2. Open any file in `diagrams/` (`ER_Diagram.drawio`, `Database_Schema.drawio`, `Database_Relationships.drawio`). They are editable.

## Repository structure

```
database/        T-SQL scripts (Phase 4-7)
diagrams/        .drawio files + generate_diagrams.py (optional helper)
documentation/   phase1_*.md, phase2_*.md, schema_specification.md
presentation/    Phase 10
screenshots/     real screenshots, added after scripts are run
tests/           Phase 8
```

## Single source of truth

`documentation/schema_specification.md` is the authoritative column-level schema. The diagrams are generated from the same specification by `diagrams/generate_diagrams.py` (`python diagrams/generate_diagrams.py`). The SQL scripts in Phase 4 must be written to match it.

The full README (setup, execution order, testing, reproduction) is completed in Phase 10.
