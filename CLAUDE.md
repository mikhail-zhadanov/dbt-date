# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

`dbt-date` is a dbt package that provides cross-database date and time manipulation macros. It abstracts database-specific date/time SQL functions behind a unified interface using dbt's adapter dispatch pattern.

## Architecture

### Adapter Dispatch Pattern

This package uses dbt's adapter dispatch mechanism to provide database-specific implementations:

1. **Default implementation**: `default__macro_name()` provides the base implementation
2. **Adapter-specific overrides**: `<adapter>__macro_name()` (e.g., `bigquery__convert_timezone()`, `postgres__day_of_week()`)
3. **Dispatch call**: Public macros use `adapter.dispatch("macro_name", "dbt_date")` to route to the appropriate implementation

Example structure:
```sql
{% macro convert_timezone(column, target_tz, source_tz) %}
    {{ adapter.dispatch("convert_timezone", "dbt_date")(column, target_tz, source_tz) }}
{% endmacro %}

{% macro default__convert_timezone(column, target_tz, source_tz) %}
    -- Default implementation
{% endmacro %}

{% macro bigquery__convert_timezone(column, target_tz, source_tz) %}
    -- BigQuery-specific implementation
{% endmacro %}
```

### Macro Organization

- `macros/calendar_date/`: Date/time manipulation functions (convert_timezone, day_of_week, etc.)
- `macros/fiscal_date/`: Fiscal calendar functions (4-5-4 retail calendar)
- `macros/_utils/`: Utility macros (generate_series, localized names, datetime helpers)
- `macros/get_date_dimension.sql`: Main date dimension generator
- `macros/get_base_dates.sql`: Date spine wrapper around dbt_utils

### Integration Tests Structure

The `integration_tests/` directory is a separate dbt project that:
- Uses the parent package as a dependency
- Defines test models that exercise all macros
- Supports dispatch override pattern for testing (see `integration_tests/dbt_project.yml` dispatch config)
- Contains adapter profiles in `profiles.yml`

## Development Commands

### Setup

```bash
# Install development dependencies
make setup

# This will:
# - Install Python dependencies from dev-requirements.txt
# - Start Docker containers for test databases
```

### Running Tests

All tests use `tox` from the project root:

```bash
# Run all adapter tests in parallel
tox -p all

# Run all tests in series
tox

# Run tests for a specific adapter
tox -e dbt_integration_bigquery
tox -e dbt_integration_databricks
tox -e dbt_integration_duckdb
tox -e dbt_integration_postgres
tox -e dbt_integration_spark
tox -e dbt_integration_trino
```

### Debugging Adapter Issues

```bash
# From integration_tests directory
cd integration_tests

# Debug connection to specific adapter
dbt debug --target <adapter>

# Install dependencies
dbt deps

# Run models for specific adapter
dbt run --target <adapter>

# Test for specific adapter
dbt test --target <adapter>
```

### Teardown

```bash
# Stop Docker containers
make teardown
```

## Adding Support for New Adapters

When adding a new database adapter:

1. **Research the adapter's date/time functions**: Check documentation for equivalent functions to those used in existing adapters
2. **Implement adapter-specific macros**: Add `<adapter>__` prefixed macros in relevant files under `macros/calendar_date/`
3. **Key macros to implement**:
   - `convert_timezone`: Timezone conversion
   - `date_part`: Extract date parts (year, month, day, etc.)
   - `day_of_week`: Day of week number (handle ISO vs non-ISO)
   - `day_of_year`: Day number in year
   - `from_unixtimestamp`: Convert epoch to timestamp
   - `to_unixtimestamp`: Convert timestamp to epoch
   - `iso_week_of_year`: ISO week number
4. **Update README.md**: Add adapter to "Supported Adapters" table (Full or Partial Support)
5. **Consider adding integration tests**: Add tox environment and profiles.yml configuration

## Configuration

### Required Variables

The package requires a timezone variable in `dbt_project.yml`:

```yaml
vars:
  "dbt_date:time_zone": "America/Los_Angeles"
```

### Adapter Support Levels

- **Full Support**: Tested on every PR/merge (BigQuery, Databricks, DuckDB, Postgres, Spark, Trino)
- **Partial Support**: Supported but not tested in CI (Exasol, Snowflake)

## Important Implementation Notes

### ISO Week vs Standard Week

Many macros support both ISO week (Monday=1, Sunday=7) and standard US week (Sunday=1, Saturday=7) formats via the `isoweek` parameter. When implementing for new adapters, ensure both formats work correctly.

### Timezone Handling

Several macros accept optional `tz` parameter to override the default timezone. The default comes from `var("dbt_date:time_zone")`.

### Date Spine Generation

`get_base_dates()` wraps `dbt_utils.date_spine` and allows either:
- Explicit date range: `start_date` and `end_date`
- Relative range: `n_dateparts` periods back from today

### Localized Date Names

Day and month names support localization via the `get_localized_datepart_names` macro in `macros/_utils/`. Supported languages: en, nl, de, fr, es, it, pt, pl, da, sv, tr, cs, fi.

## Testing Environment Variables

Tests require adapter-specific environment variables set in `.env`:

- BigQuery: `BIGQUERY_KEYFILE_JSON`, `BIGQUERY_PROJECT`, `BIGQUERY_SCHEMA`
- Databricks: `DBT_ENV_SECRET_DATABRICKS_TOKEN`, `DATABRICKS_HTTP_PATH`, `DATABRICKS_HOST`, `DATABRICKS_SCHEMA`
- Postgres: `DBT_ENV_SECRET_POSTGRES_PASS`, `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, `POSTGRES_DATABASE`, `POSTGRES_SCHEMA`
- Spark: `SPARK_HOST`, `SPARK_METHOD`, `SPARK_PORT`, `SPARK_SCHEMA`, `SPARK_USER`
- Trino: `DBT_ENV_SECRET_TRINO_PASS`, `TRINO_HOST`, `TRINO_PORT`, `TRINO_CATALOG`, `TRINO_SCHEMA`, `TRINO_USER`, `TRINO_METHOD`, `TRINO_TIMEZONE`

Copy `.env_example` to `.env` and fill in values before running tests.
