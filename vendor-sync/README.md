# Vendor sync | Snowflake data engineering

A purchasing team needs a reliable supplier directory even when ERP events arrive twice or out of order. This project uses synthetic data throughout.

```mermaid
flowchart TD
 A[ERP events] --> B[Landing table]
 B --> C[Append-only stream]
 C --> D[Scheduled or manual MERGE]
 D --> E[Event ledger]
 E --> F[Classified events]
 F --> G[Quality queue]
 F --> H[Latest valid revision]
 H --> I[Vendor directory]
 I --> J[Status KPIs]
```

## Try it locally

From this folder run **python3 test.py** with Python 3.10+. SQLite runs the shared SQL views and checks twice, emulating event deduplication. Use Snowflake to validate the procedure, task and stream.

## Run in Snowflake

1. Select a sandbox database and warehouse in Snowsight with a role that can create schemas and objects. Compute can incur charges.
2. Run **pipeline.sql** once. Stop if VENDOR_LAB already exists. Keep the same database and session throughout.
3. Run **demo.sql** with scheduling off. The first batch creates three active vendors. Summit Parts ends active, River inactive and Vista deleted. Event e7 needs review.
4. Run **checks.sql** and expect zero rows. Repeat the demo and checks to verify the ledger still contains eight unique events.
5. For automation, replace LAB_WH in **task.sql** and run with task creation privileges. The owner needs EXECUTE TASK. Resume only when ready, insert another event and check the ledger after five minutes. Suspend when finished. Avoid concurrent manual calls.
6. Connect Power BI to VENDOR_KPIS for counts by status and VENDOR_DIRECTORY for drill-through. Give reporting roles usage on parent objects and SELECT on those two views only.

## Why late events are safe

Each immutable event ID identifies one payload. Each revision is a full snapshot or deletion. The source supplies the operation. Repeated IDs collapse during ingestion. Reconcile conflicting payloads upstream. Same-revision ties use descending event ID.

Validation precedes ranking so a blank update cannot hide a valid record. Correct rejected events with a new ID and higher revision. Keeping deletion markers in LATEST_STATE prevents late updates from restoring deleted vendors.

For troubleshooting check task history and stream staleness. If stale, suspend scheduling and reconcile landing history against the ledger before rebuilding the stream and resuming. No external API is called.
