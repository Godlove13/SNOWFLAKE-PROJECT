# Vendor reporting from Amazon S3 to Power BI

This sandbox example uses a synthetic CSV. The Snowflake stream consumes landing inserts. dbt publishes five views from the event ledger in a separate analytics schema. Power BI reads the current directory.

## 1. Load the sample

Select a development database and warehouse. Run [pipeline.sql](../pipeline.sql) once in a fresh sandbox. Skip setup if already installed. Keep scheduling off during the demo.

Upload vendors.csv to a dedicated private S3 prefix using a new object key. Use an existing Snowflake storage integration restricted to reading that prefix. In load_s3.sql replace the URL and integration name locally. Create the stage once, run validation, then proceed only if validation returns no errors. Execute COPY and ingest. For subsequent batches change the file name in both COPY statements. Keep file names immutable.

Without S3 use [demo.sql](../demo.sql) instead. For either sample run [checks.sql](../checks.sql) in VENDOR_LAB and expect no rows. Nine CSV rows produce eight unique events, one review and two current vendors. These fixture checks assume no other events.

## 2. Build analytics

From this folder use Python 3.11 in a virtual environment. Set SF_ACCOUNT (organization-account), SF_USER, SF_ROLE, SF_DATABASE and SF_WAREHOUSE in your shell. Use a role with warehouse usage, read access to the ledger and permission to build views in VENDOR_ANALYTICS. Create that schema first or provide schema creation rights in the sandbox. Sign in via browser SSO.

```sh
python build.py
python -m pip install 'dbt-snowflake>=1.10,<2'
dbt debug --project-dir vendor_dbt --profiles-dir .
dbt build --project-dir vendor_dbt --profiles-dir .
```

The generator recreates the models from pipeline.sql and exercises the original view queries locally using SQLite. Edit the source SQL instead of generated files. Only dbt build validates the models in Snowflake.

## 3. Assemble the report

In Power BI Desktop create a blank query named Vendors. Paste VendorDashboard.pq into Advanced Editor after replacing host, warehouse and database. Use the Snowflake server hostname, excluding the browser URL scheme and path. Authenticate using a reporting role with access to the directory view. Apply the query. Create each measure in Measures.dax separately.

Use cards for total, active, inactive and active share. Format share as a percentage. Add a table with vendor ID, name, status and revision. Expect 2 total, 1 active, 1 inactive and 50% active. Publish only to an approved workspace and configure refresh for imported data. No credentials belong in this repository.
