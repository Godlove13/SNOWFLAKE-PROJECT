-- Replace both placeholders. Run in the sandbox database after pipeline.sql.
use schema VENDOR_LAB;
create stage vendor_inbox
 url='s3://YOUR_BUCKET/YOUR_PREFIX/'
 storage_integration=YOUR_STORAGE_INTEGRATION
 file_format=(type=csv skip_header=1 field_optionally_enclosed_by='"' empty_field_as_null=true);
-- Stop on any validation errors.
copy into landing from @vendor_inbox files=('vendors.csv') validation_mode='RETURN_ALL_ERRORS';
copy into landing from @vendor_inbox files=('vendors.csv') on_error='ABORT_STATEMENT';
call ingest();
select * from vendor_kpis;
select * from quality_queue;
