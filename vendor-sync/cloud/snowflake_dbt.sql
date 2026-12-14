-- One-time setup after pipeline.sql in VENDOR_PORTFOLIO. Stop on any error.
-- Use a fresh sandbox. The dedicated stage files are overwritten on rerun.
use role sysadmin;
use warehouse compute_wh;
use schema VENDOR_PORTFOLIO.VENDOR_LAB;

create view pipeline_health as
select current_timestamp() as checked_at,system$stream_has_data('VENDOR_PORTFOLIO.VENDOR_LAB.PENDING') as pending_changes,(select count(*) from landing) as raw_events,(select count(*) from ledger) as unique_events,(select count(*) from quality_queue) as needs_review,(select count(*) from vendor_directory where status='ACTIVE') as active_vendors,(select count(*) from vendor_directory where status='INACTIVE') as inactive_vendors;
create schema VENDOR_PORTFOLIO.VENDOR_ANALYTICS;
use schema VENDOR_PORTFOLIO.VENDOR_LAB;
create stage vendor_dbt_src directory=(enable=true) encryption=(type='SNOWFLAKE_SSE');
select * from pipeline_health;
copy into @vendor_dbt_src/project/models/classified.sql from (select $$select *,case when nullif(trim(vendor_id),'') is null or revision is null or revision<1 or operation is null or operation not in ('CREATE','UPDATE','DELETE','INACTIVATE') or (operation<>'DELETE' and nullif(trim(vendor_name),'') is null) then 'REVIEW' else operation end as change_type from {{ source('raw_vendor','LEDGER') }}$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/models/latest_state.sql from (select $$select vendor_id,vendor_name,revision,change_type,event_id from (select *,row_number() over(partition by vendor_id order by revision desc,event_id desc) as rn from {{ ref('classified') }} where change_type<>'REVIEW') ranked where rn=1$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/models/vendor_directory.sql from (select $$select vendor_id,vendor_name,revision,case when change_type='INACTIVATE' then 'INACTIVE' else 'ACTIVE' end as status from {{ ref('latest_state') }} where change_type<>'DELETE'$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/models/quality_queue.sql from (select $$select * from {{ ref('classified') }} where change_type='REVIEW'$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/models/vendor_kpis.sql from (select $$select status,count(*) as vendors from {{ ref('vendor_directory') }} group by status$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/dbt_project.yml from (select $${"name":"vendor_dbt","version":"1.0.0","config-version":2,"profile":"vendor_dbt","models":{"vendor_dbt":{"+materialized":"view"}}}$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/profiles.yml from (select $${"vendor_dbt":{"target":"dev","outputs":{"dev":{"type":"snowflake","account":"","user":"","role":"SYSADMIN","warehouse":"COMPUTE_WH","database":"VENDOR_PORTFOLIO","schema":"VENDOR_ANALYTICS","threads":2}}}}$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/models/schema.yml from (select $${"version":2,"sources":[{"name":"raw_vendor","schema":"VENDOR_LAB","tables":[{"name":"LEDGER","columns":[{"name":"EVENT_ID","tests":["unique","not_null"]}]}]}],"models":[{"name":"vendor_directory","columns":[{"name":"VENDOR_ID","tests":["unique","not_null"]},{"name":"STATUS","tests":["not_null"]}]},{"name":"vendor_kpis","columns":[{"name":"STATUS","tests":["unique","not_null"]}]}]}$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
copy into @vendor_dbt_src/project/tests/status_domain.sql from (select $$select * from {{ ref('vendor_directory') }} where status not in ('ACTIVE','INACTIVE')$$) file_format=(type=csv compression=none field_delimiter=none escape_unenclosed_field=none) single=true overwrite=true;
create dbt project vendor_dbt from '@VENDOR_PORTFOLIO.VENDOR_LAB.VENDOR_DBT_SRC/project';
-- For subsequent builds run only the context statements above and the following commands.
execute dbt project vendor_dbt args='build';
select h.*, (select sum(vendors) from vendor_portfolio.vendor_analytics.vendor_kpis) as reporting_total,
  (select count(*) from vendor_portfolio.vendor_analytics.vendor_directory where vendor_id='C') as deleted_vendor_returned
from pipeline_health h;
show tasks like 'CONSUME_EVENTS' in schema VENDOR_PORTFOLIO.VENDOR_LAB;
select "name", "state", "schedule" from table(result_scan(last_query_id()));
