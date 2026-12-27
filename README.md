# Sales Analytics — DuckDB + dbt

A local, hands-on sales data engineering project for Windows, using DuckDB and dbt. It mirrors the layered Snowflake/dbt design but deliberately excludes orchestration. **There is no LANDING schema. RAW is the first persisted layer.**

**[Browse the live dbt documentation and lineage](https://ss61933.github.io/sales-analytics-duckdb-dbt/)**

## Architecture and naming

- Database file: `sales_analytics.duckdb`
- Logical database name: `SALES_ANALYTICS` (the filename identifies the DuckDB database)
- Schemas: `raw`, `staging`, `intermediate`, `dm`, `reporting`, `analytical`

| Layer | What it contains | Materialisation |
|---|---|---|
| `raw` | Source-aligned CSV seed tables; first persisted layer | Tables (dbt seeds) |
| `staging` | Type casting, standardisation, unions and basic quality rules | Views |
| `intermediate` | Reusable business joins and enrichment | Views |
| `dm` | Fact/dimension models and SCD2 snapshot history | Tables / snapshot |
| `reporting` | KPI and reporting aggregates | Tables |
| `analytical` | Feature-style datasets for analytics/data science | Tables |

DuckDB folds unquoted identifiers to lowercase; use the schema names above when querying. There is no separate internal database-name property to configure: `sales_analytics.duckdb` is the database file.

## Metadata and audit design

All raw seed tables carry `source_file_name`, `batch_id`, `source_loaded_at`, `ingested_at`, and `record_source`. The sales files retain their original file and batch identifiers. The transformation models preserve source lineage and add:

- `dbt_loaded_at`: timestamp when the model SQL ran
- `dbt_invocation_id`: dbt execution identifier
- `dbt_model_name`: model that generated the row

DM models additionally expose `dm_refreshed_at`; dimensions include `valid_from`, `valid_to`, and `is_current` for the current-state dimension. Reporting and analytical aggregates include their own refresh timestamp, source-file and batch counts, and latest source-load timestamp. Snapshot history includes dbt's `dbt_valid_from` and `dbt_valid_to` columns.

These are row-level lineage and refresh metadata, not a central run-control audit framework. A production audit framework would add a dedicated run/batch control table, statuses, row counts, error details and orchestration identifiers.

## Requirements

- Windows 10/11
- Python 3.11+
- dbt Core and `dbt-duckdb`
- VS Code terminal

Create the project environment and install its pinned dependencies:

```powershell
cd F:\GitHub\sales_analytics_duckdb_dbt
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

## Configure the profile

Copy `profiles.yml.example` to `%USERPROFILE%\.dbt\profiles.yml`. If the file already exists, merge the `sales_analytics_dbt` profile; do not overwrite other profiles. The default database path is `sales_analytics.duckdb` in the project directory. Set `DUCKDB_PATH` to use a different location.

## GitHub CI

The GitHub Actions workflow runs `dbt build` for pull requests targeting `main` and pushes to `main`. On pushes to `main`, it also generates and publishes the docs site using the sample seeds and a temporary DuckDB file on the runner. It does not deploy to or retain the local production database.

## First run

Run from the project root:

```powershell
dbt debug
dbt seed --full-refresh
dbt build
dbt snapshot
dbt test
dbt docs generate
```

`dbt build` builds seeds, models, snapshots and tests according to dependencies. Close DBeaver or other processes holding the DuckDB file if dbt reports a file lock.

## dbt docs and lineage

Generate and view the documentation for the local production database:

```powershell
dbt docs generate --target prod
dbt docs serve --target prod
```

The docs site shows model and source descriptions, columns, and the lineage graph: upstream inputs and downstream dependencies described by dbt `source()` and `ref()` relationships. `dbt docs generate` writes `target/index.html`, `target/catalog.json`, and `target/manifest.json`.

These are generated artifacts and `target/` is ignored by Git, so the HTML is not committed to the source repository. On each push to `main`, GitHub Actions rebuilds and publishes the docs site to the link at the top of this README. This keeps the reader-facing docs current without checking in stale generated files.

## Local production target

The `prod` target uses a separate `sales_analytics_prod.duckdb` file on this PC. It uses the same project models and schemas as `dev`, but it is not a hosted or highly available production database. To deploy the sample project locally:

```powershell
dbt debug --target prod
dbt seed --full-refresh --target prod
dbt build --target prod
```

The production database file is ignored by Git. GitHub Actions uses its own temporary CI database and does not deploy to this local production file.

## Source files

`seeds/` contains sample source deliveries for Austria (`AT`), India (`IN`) and Germany (`DE`). Country-specific files are retained: Austria brand and Germany ATC. The seed files are the local source-file simulation; dbt loads them directly into `raw`. They are not a separate landing layer.

## Practice exercises

For a broader, scenario-based production learning plan, see [PENDING_STUDY.MD](./PENDING_STUDY.MD).

### 1. Trace data through layers

After the first run, inspect `raw`, `staging`, `intermediate`, `dm`, `reporting` and `analytical`. Example DuckDB SQL:

```sql
show all tables;
select * from raw.fact_sales_austria;
select * from staging.stg_sales;
select * from dm.fct_sales;
```

### 2. Fact-file correction / resend

Edit a source sales CSV under `seeds/<country>/`, correcting a row while retaining the appropriate source file and batch identifiers. Run:

```powershell
dbt seed --full-refresh
dbt build
```

The current fact model is rebuilt from the complete seed set, so corrected source rows flow through deterministically. This starter demonstrates full rebuild, not yet a period-scoped rolling 24-month replacement.

### 3. SCD Type 2 product history

1. Run `dbt build` and `dbt snapshot` once.
2. Change a product attribute in a SKU master CSV while retaining its country and SKU key.
3. Run `dbt seed --full-refresh`, `dbt build`, then `dbt snapshot`.
4. Query `dm.snap_product` and inspect `dbt_valid_from` / `dbt_valid_to`.

Do not drop the snapshot relation between runs. `dm.dim_product_current` is a current-state model; `dm.snap_product` holds the historical versions. The snapshot detects attribute changes, but a corrected historical source file needs a deliberate replay policy if the correction should rewrite prior history rather than create a new version.

## Useful commands

```powershell
dbt ls
dbt ls --resource-type model
dbt run --select staging
dbt run --select fct_sales
dbt snapshot
dbt test
dbt build
dbt docs generate
dbt clean
```

## Scope and limitations

- No orchestration is included.
- `raw` is populated by dbt seeds as a local CSV-ingestion simulation. In a real pipeline, an external ingestion process would load source files into raw and record the actual file/batch metadata.
- All models are illustrative and use small synthetic data. Full fact rebuilds are used for clarity; period-level incremental replacement can be a later exercise.
- The snapshot provides SCD Type 2 history; the current dimension model is not itself a historised dimension.
