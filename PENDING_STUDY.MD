# dbt Production Scenarios — Study Backlog

Use this as a slow, hands-on learning plan. Pick one unchecked scenario at a time, create a feature branch, and work against a disposable dev database. Do not use the local `prod` target for experiments.

## Current project baseline

- The project has raw seeds, staging and intermediate views, table-based marts/reporting, data tests, and a product snapshot.
- The sales fact model is currently a full table build; there is no incremental model yet.
- Sales from Austria, India, and Germany are combined in staging with `UNION ALL`.
- The CI workflow uses a temporary DuckDB database and loads seeds before building models.
- The `prod` target is a DuckDB file on this PC. It is useful for learning, but it is not a shared, hosted, highly available production database.
- `target/` contains generated artifacts (manifest, catalog, compiled SQL, and docs); it is not the database.

For every lab, record: expected result, command/selector used, tests run, what changed in the database, and how to recover if it fails.

## 1. DAG, dependencies, and safe rebuild scope

- [ ] Trace one source-to-report path: raw sales seed → `stg_sales` → `int_sales_enriched` → `fct_sales` → monthly/product report. Use the dbt docs lineage graph and explain each edge.
- [ ] Learn `source()` versus `ref()`. Identify why dbt does not infer a build dependency from a model's `source()` reference to a seed that happens to create the raw table.
- [ ] Reproduce a clean-database first run. Verify why the workflow seeds first, then builds, and decide how to make fresh-environment setup repeatable.
- [ ] Add a new downstream column to `fct_sales`, then rebuild and test only the fact and its descendants. Verify that unrelated models are not rebuilt.
- [ ] Practice selectors: list upstream nodes, downstream nodes, and the complete dependency slice before executing it (for example, inspect `+fct_sales`, `fct_sales+`, and `+fct_sales+` with `dbt ls`).
- [ ] Break a `ref()` temporarily in a feature branch. Observe compile/build errors and use the manifest/lineage graph to find the dependency problem.
- [ ] Learn when a source freshness check is useful and what it does *not* prove (a recently updated source can still be incomplete).

## 2. Schema evolution and downstream contract changes

- [ ] Add a nullable `discount_amount` column to every country sales seed. Carry it through staging, intermediate, `fct_sales`, and the reporting model that needs it.
- [ ] Add the new field to only one country's seed. Observe the `UNION ALL` column-count/order problem; learn why a canonical explicit column list is safer than `SELECT *`.
- [ ] Add the field to all seeds but in a different column order in one CSV. Confirm whether the query is position-based and fix the source alignment.
- [ ] Rename a source column. Identify every model, test, snapshot, and consumer that depends on the old name; plan a compatibility period instead of changing all consumers blindly.
- [ ] Change a column from integer to text, or from floating point to a precise decimal. Test valid values, nulls, invalid strings, rounding, and downstream comparisons.
- [ ] Remove a column used by a report. Learn how to identify downstream impact before the change and how to coordinate a breaking change with consumers.
- [ ] Change a model's output schema (column name/type). Check what happens when the relation already exists as a table or view, and what needs rebuilding.
- [ ] Add documentation and tests for a new column. Regenerate the catalog/docs and confirm the lineage and column metadata describe the new contract.

## 3. Relation lifecycle, DDL, and materializations

- [ ] Compare the project's view and table models: what is recomputed at query time, and what is physically stored?
- [ ] Manually drop a **dev** view, then a **dev** table. Rebuild each model and observe how dbt recreates its managed relation.
- [ ] Manually pre-create a conflicting table/view in **dev**. Learn how dbt handles an existing relation of the wrong type and how to diagnose relation conflicts.
- [ ] Change a model from view to table, and then table to view, in a disposable database. Inspect whether dependent relations still work and which nodes must be rebuilt.
- [ ] Fail a build after some models succeeded. Inspect which relations were updated and which were not; understand that a multi-model dbt run is not automatically one atomic release.
- [ ] Distinguish dropping a relation, `dbt clean` (generated project artifacts/packages), and deleting a DuckDB database file. Learn the impact of each before using cleanup commands.
- [ ] Learn which tables dbt owns versus externally managed relations. Avoid manually pre-creating production objects that dbt is expected to manage.

## 4. Ingestion completeness, partial loads, and data validation

- [ ] Simulate a missing country file, an empty file, and a truncated file. Decide how the pipeline detects that a batch is incomplete before publishing it.
- [ ] Simulate a batch that has only some expected rows. Add a reconciliation check using expected files, row counts, batches, or control metadata; do not assume a successful seed command means a complete business load.
- [ ] Load the same file/batch twice. Check for duplicate facts and design a repeatable, idempotent load/replay approach.
- [ ] Add duplicate business keys and duplicate file rows. Define the grain and a test that catches the duplicate at the correct layer.
- [ ] Add malformed dates, empty strings, unexpected country codes, negative quantities, and invalid amounts. Decide which values should fail the run, be quarantined, or be accepted with documented rules.
- [ ] Simulate a late-arriving file and a corrected historical file. Define how to identify the affected period and how to recalculate downstream aggregates.
- [ ] Simulate a source delivery with a valid new optional column and one with an unexpected required-column removal. Distinguish compatible schema drift from a breaking change.
- [ ] Add a source freshness check using the appropriate source-load timestamp. Learn freshness thresholds, timezone handling, and what to alert on.

## 5. Incremental processing, replay, and backfills

- [ ] Convert a copy of `fct_sales` to an incremental model. First define the fact grain, stable unique key, and the source watermark.
- [ ] Run it twice with unchanged input. Verify the second run does not duplicate rows and produces the same result.
- [ ] Add one new batch and verify only eligible new/changed rows are processed.
- [ ] Correct an old batch and test how the incremental model notices and replaces the affected records.
- [ ] Simulate a late-arriving record whose sale date is old but whose ingestion timestamp is new. Compare event-time and ingestion-time watermarks.
- [ ] Backfill a bounded date range. Verify the resulting totals against a full rebuild before using the technique operationally.
- [ ] Test a retry after a failed incremental run. Confirm the retry is idempotent and does not lose or duplicate data.
- [ ] Learn the adapter's incremental strategies and schema-change behavior. Do not assume every warehouse/adapter supports the same merge semantics.
- [ ] Compare the incremental result with a full-refresh result using reconciliation queries and tests.

## 6. Tests, contracts, and business reconciliation

- [ ] Add uniqueness tests for the declared grain of `fct_sales` and the product dimension. First decide what makes each row unique.
- [ ] Add relationship tests for fact-to-product keys. Decide how legitimate unknown or late-arriving product keys are represented.
- [ ] Add accepted-values and range tests for country, quantity, dates, and monetary fields.
- [ ] Write a singular reconciliation test: for example, compare total sales in the fact table with the sum of the reporting grain, accounting for filters and rounding.
- [ ] Learn the difference between a test that returns failing rows, a warning, and an error. Decide which conditions must block a release.
- [ ] Add unit tests for a transformation with tricky edge cases (casts, null handling, or business rules).
- [ ] Learn model contracts and when enforced output-column names/types are worth the maintenance cost.
- [ ] Test a join that multiplies rows. Verify grain and totals before and after the join.
- [ ] Learn how tests behave on selected nodes versus the full DAG, and ensure the production release command actually runs the required tests.

## 7. Snapshots, history, and corrections

- [ ] Change a checked product attribute and run the snapshot. Verify the old and new versions and the validity timestamps.
- [ ] Delete a product from the source and verify the configured hard-delete behavior. Decide whether a source omission means deletion or merely an incomplete delivery.
- [ ] Add a product attribute to `check_cols`. Verify whether historical changes to that field should create a new version.
- [ ] Compare the current check strategy with a timestamp strategy. Decide which source timestamp is trustworthy and monotonic enough.
- [ ] Change a historical product row retroactively. Define whether to preserve the original history, restate it, or record a correction event.
- [ ] Test duplicate/null snapshot unique keys and verify they cannot silently create ambiguous history.
- [ ] Learn how snapshot schema changes and snapshot configuration changes affect existing history; never casually drop a production snapshot to “fix” it.

## 8. Production release, environments, and rollback

- [ ] Trace how `target: dev` and `--target prod` select different connection outputs. Verify the resolved database path with `dbt debug` before every deployment.
- [ ] Learn why the local DuckDB `prod` file is not reachable by GitHub-hosted CI. Identify the persistent hosted target and authentication model needed for automated deployment.
- [ ] Design a release flow: pull request validation → approval → production deployment after merge. Keep CI's temporary database separate from production.
- [ ] Learn how secrets are stored in GitHub Environments and how to prevent credentials from appearing in logs, manifests, or command output.
- [ ] Add environment protection/approval for production and restrict which branch can deploy.
- [ ] Create a backup/restore exercise before a destructive or full-refresh operation. Verify a restore, not just that a backup file exists.
- [ ] Practice a failed production release: decide how to stop promotion, diagnose it, and restore or rebuild the last known-good state.
- [ ] Learn how concurrent deployments and database file locks behave. Define a single-writer rule or deployment lock.
- [ ] Define who can run `--full-refresh`, how it is approved, and how its effects are checked before execution.
- [ ] Learn state-based selection (`state:modified+`) and deferral (`--defer`) for faster CI, including which artifacts and prior manifest are required.

## 9. CI/CD pipeline mechanics with GitHub Actions

- [ ] Read `.github/workflows/dbt-ci.yml` from top to bottom. Explain the triggers, jobs, runner, steps, conditions, permissions, and environment without relying on guesswork.
- [ ] Trace a feature change: create branch → commit/push → pull request → CI run → review/merge → main-branch run. Identify which event starts each workflow path.
- [ ] Learn the difference between **CI** (validate changes) and **CD** (publish/deploy an approved result). In this project, dbt build/tests are CI; GitHub Pages is a docs-site deployment, not a database deployment.
- [ ] Follow the runner setup: checkout, Python setup, dependency installation from `requirements.txt`, dbt profile creation, and environment variables. Identify what exists only for one runner job.
- [ ] Explain why CI uses a temporary DuckDB file and why it cannot write to the local `sales_analytics_prod.duckdb` on this PC.
- [ ] Explain why the workflow runs `dbt seed --full-refresh` before `dbt build` on a clean database. Test the behavior in a disposable environment, not by deleting the prod file.
- [ ] Intentionally fail a test on a feature branch. Find the failing step and logs, confirm docs deployment is skipped, fix it, and rerun CI.
- [ ] Learn how exit codes and job dependencies gate later steps. Verify `deploy-pages` waits for a successful dbt build and runs only for pushes to `main`.
- [ ] Trace the docs delivery: `dbt docs generate` → `target/` → Pages artifact upload → deployment job → reader-facing Pages URL.
- [ ] Learn GitHub Actions permissions. Explain why the Pages deployment job needs `pages: write` and `id-token: write`, and keep unrelated permissions read-only.
- [ ] Configure branch protection so a pull request cannot merge until required dbt checks pass. Practice requesting a change, fixing it, and merging only after checks are green.
- [ ] Learn how GitHub Environments can require approval before a future database deployment. Do not put credentials in the workflow YAML or repository.
- [ ] Add a manual `workflow_dispatch` trigger in a branch and decide what inputs are safe. Manual dispatch must not accidentally expose a prod target or permit an unsafe full refresh.
- [ ] Practice rerunning a failed workflow and distinguish rerunning all jobs from rerunning only failed jobs. Check whether each rerun uses the same commit.
- [ ] Add an artifact/reporting exercise: retain useful run results and logs for diagnosis while avoiding unnecessary copies of sensitive data.
- [ ] Learn action/dependency update practices: review action version changes and dbt package upgrades in a branch, run CI, and inspect the resulting diff before merge.

## 10. Observability, audit, and recovery

- [ ] Read `run_results.json`, `manifest.json`, dbt logs, and the docs catalog. Learn which one answers each operational question.
- [ ] Add run-level metrics: invocation ID, start/end time, status, rows processed, source batch/file IDs, and failure context.
- [ ] Decide what to alert on: failed build, stale source, failed quality test, unexpectedly low/high row count, or missing batch.
- [ ] Simulate a partial run and identify exactly which models completed, failed, or were skipped.
- [ ] Create a runbook with first checks, safe retry steps, owner/escalation, and restore procedure.
- [ ] Learn how to retain and compare artifacts across runs without exposing sensitive row data.
- [ ] Document a business incident: incorrect sales total reached a report. Trace lineage backward, identify affected dates/models, correct, rebuild, reconcile, and communicate impact.

## 11. Performance and maintainability

- [ ] Measure a representative query before optimizing it. Use DuckDB profiling/`EXPLAIN ANALYZE` to identify the expensive step.
- [ ] Compare a view with a persisted table for a repeatedly used transformation. Record refresh cost, query latency, and freshness trade-off.
- [ ] Avoid carrying unused columns through intermediate models. Measure whether projection/filter pushdown helps.
- [ ] Review join keys, casts, and date filters for correctness and performance.
- [ ] Learn when to use a macro versus a normal model, and how to test changes to shared macros across all dependents.
- [ ] Pin and update dbt/adapter versions deliberately. Run the full CI build and docs generation when upgrading.

## Suggested learning order

1. DAG and selectors; schema evolution.
2. Incomplete/duplicate loads and data tests.
3. Relation lifecycle and recovery.
4. Incremental facts and backfills.
5. Snapshots and historical corrections.
6. CI/CD pipeline mechanics, then production safety.
7. Observability and performance.

Finish a category by writing a short runbook for the scenario, not just by getting a green build. In real production, a passing command is not proof that the data is complete, correct, recoverable, or safe to publish.
