# Phase 1 — Requirement Analysis and Architecture

**Project:** Weather Intelligence & Climate Analytics System
**Database:** `WeatherIntelligenceDB` (Microsoft SQL Server, T-SQL)
**Status:** Phase 1 complete. Awaiting approval before Phase 4 onward.

---

## 1. Purpose

A university DBMS Lab Final project. The goal is to demonstrate relational design, ER modelling, normalization, SQL implementation, analytical queries and database management concepts. It is a database project, not an application: there is no frontend and no backend service.

## 2. Problem statement

Weather and climate data comes from many sources (agencies, satellites, commercial APIs), covers many places, and is used for several different purposes: raw observation, daily reporting, comparison with long-term climate, forecasting and public warnings. Without a structured database, this data ends up in disconnected spreadsheets with duplicated place names, inconsistent units and no way to compare observations against forecasts or climate baselines.

The system must store observations, forecasts, climate baselines and alerts in one consistent, constraint-protected schema so that analysts can run queries such as rainfall totals, temperature anomalies against climate normals, and forecast-versus-actual comparison.

## 3. Functional requirements

| ID | Requirement | Satisfied by |
|----|-------------|--------------|
| FR1 | Store places with coordinates, elevation and time zone | `Locations` |
| FR2 | Record which organisation supplies each dataset and how reliable it is | `DataSources` |
| FR3 | Register observation stations at places, operated by a source | `WeatherStations` |
| FR4 | Store raw time-stamped observations (temperature, humidity, pressure, wind, rain, visibility, UV) | `WeatherMeasurements` |
| FR5 | Store per-day aggregates per station | `DailyWeatherSummary` |
| FR6 | Store long-term monthly climate averages per place | `ClimateNormals` |
| FR7 | Store forecasts issued by a source for a place and date | `WeatherForecasts` |
| FR8 | Store severe-weather alerts with type, severity and validity window | `WeatherAlerts` |
| FR9 | Store system users and their roles | `Users` |
| FR10 | Let users subscribe to alerts for places with a minimum severity and channel | `AlertSubscriptions` |

## 4. Non-functional (academic) requirements

- 3NF preferred; any deviation must be justified in writing (see Phase 2 document).
- Full constraint set: PK, FK, UNIQUE, CHECK, DEFAULT, referential integrity.
- The database is the single source of truth. Diagrams, SQL and documentation must agree.
- Diagrams are native, editable draw.io XML (`.drawio`), not images.
- No fabricated execution results anywhere.

## 5. Scope

**In scope:** schema design, normalization analysis, three draw.io diagrams (Phase 1–3 deliverables); later phases add T-SQL scripts, dummy data, 45 queries, views, procedures, triggers, indexes, tests, report, presentation and viva material.

**Out of scope:** any application layer, real-time ingestion, user authentication logic (the `PasswordHash` column exists only to make `Users` a realistic entity), spatial data types, and any non-SQL-Server technology.

## 6. Technology stack

| Concern | Choice |
|---------|--------|
| DBMS | Microsoft SQL Server |
| Language | T-SQL |
| Management tool | SQL Server Management Studio |
| Editor | Visual Studio Code on Windows |
| Diagrams | draw.io VS Code extension (`.drawio`), Mermaid for supplementary diagrams |
| Repository | Single monorepo, `Weather-Intelligence-System/` |

## 7. Repository architecture

```
Weather-Intelligence-System/
├── database/        T-SQL scripts 01–11 (Phase 4–7; empty for now)
├── diagrams/        ER_Diagram.drawio, Database_Schema.drawio, Database_Relationships.drawio,
│                    generate_diagrams.py (optional helper, see below)
├── documentation/   phase1_*.md, phase2_*.md, schema_specification.md (later: report, viva)
├── presentation/    (Phase 10)
├── screenshots/     (to be filled with real screenshots after you run the scripts)
├── tests/           (Phase 8)
├── README.md
└── .gitignore
```

`diagrams/generate_diagrams.py` holds the schema once and writes the three `.drawio` files plus `documentation/schema_specification.md` from it. It exists so the diagrams and the specification cannot contradict each other. You do not need to run it to open or present the diagrams.

## 8. Entity identification

Ten entities were identified directly from the requirements above. They are grouped into four domains (the colours used in the diagrams):

| Domain | Entities |
|--------|----------|
| Reference data (blue) | `Locations`, `DataSources` |
| Observations (green) | `WeatherStations`, `WeatherMeasurements`, `DailyWeatherSummary` |
| Climate and forecasts (orange) | `ClimateNormals`, `WeatherForecasts` |
| Alerting and users (purple) | `WeatherAlerts`, `Users`, `AlertSubscriptions` |

The ten tables requested in the brief are all present with the same names. The improvements are: `DataSources` is connected to stations, normals and forecasts (so source reliability is queryable per dataset), and `AlertSubscriptions` carries the relationship attributes of the Users–Locations many-to-many.

## 9. Relationships and cardinality

All 11 relationships are one-to-many. Every foreign key is `NOT NULL`, so a child row always has exactly one parent; a parent may have zero children.

| # | Parent (1) | Child (N) | FK | Meaning |
|---|-----------|-----------|----|---------|
| R1 | Locations | WeatherStations | LocationID | a place hosts stations |
| R2 | DataSources | WeatherStations | SourceID | a source operates stations |
| R3 | WeatherStations | WeatherMeasurements | StationID | a station records measurements |
| R4 | WeatherStations | DailyWeatherSummary | StationID | a station has daily summaries |
| R5 | Locations | ClimateNormals | LocationID | a place has climate normals |
| R6 | DataSources | ClimateNormals | SourceID | a source publishes normals |
| R7 | Locations | WeatherForecasts | LocationID | a place receives forecasts |
| R8 | DataSources | WeatherForecasts | SourceID | a source issues forecasts |
| R9 | Locations | WeatherAlerts | LocationID | alerts are issued for a place |
| R10 | Users | AlertSubscriptions | UserID | a user makes subscriptions |
| R11 | Locations | AlertSubscriptions | LocationID | a place is monitored via subscriptions |

**Many-to-many:** Users ↔ Locations is M:N and is resolved by `AlertSubscriptions` (R10 + R11).

There are no one-to-one and no recursive relationships. None were added artificially.

## 10. Key architectural decisions (summary)

Full reasoning is in the Phase 2 document; the headline decisions are:

1. **Surrogate integer keys (`IDENTITY`)** for every table; natural keys (`StationCode`, `Email`, `SourceName`) are protected with `UNIQUE`. `BIGINT` is used only for `WeatherMeasurements`, the table expected to grow fastest.
2. **Location is separate from station.** Several stations can serve one place; forecasts, normals and alerts refer to the place, not a device.
3. **Measurements, summaries, normals and forecasts are four separate tables** because they have different grain (a timestamp, a station-day, a location-month-period, an issue-date pair) and different owners.
4. **Controlled derived data:** `DailyWeatherSummary` stores aggregates that could be recomputed. This is a deliberate, documented trade-off (read performance for reporting) and is the only intentional departure from a "no derived data" ideal.
5. **Domain rules in the database** via `CHECK` constraints (physical ranges, enumerated values, date ordering), so invalid data is rejected by SQL Server and not left to applications.
6. **Referential actions are conservative:** `NO ACTION` everywhere except `AlertSubscriptions → Users`, which uses `CASCADE` (deleting a user removes their subscriptions; no history is lost because subscriptions are not historical records).

## 11. Risks and mitigations

| Risk | Mitigation |
|------|-----------|
| Diagram and SQL drift apart | Single specification file drives diagrams; SQL in Phase 4 must be written from `schema_specification.md` |
| draw.io rendering differences | Files use only standard draw.io shapes and styles; see the verification note in the Phase 3 summary |
| Unrealistic dummy data (Phase 5) | Use real cities and plausible climatological values; validate against CHECK constraints before delivery |
| Claiming results that were not run | No SQL has been executed in this phase; none is claimed |

## 12. Phase plan and status

| Phase | Scope | Status |
|-------|-------|--------|
| 1 | Requirement analysis and architecture | Done (this document) |
| 2 | Database design and normalization | Done (`phase2_design_and_normalization.md`) |
| 3 | Three editable draw.io diagrams | Done (`diagrams/`) |
| 4–10 | SQL, data, queries, objects, tests, report, presentation | Not started (awaiting approval) |
