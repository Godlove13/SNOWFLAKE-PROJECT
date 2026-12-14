use schema vendor_lab;
-- Replace LAB_WH with your sandbox warehouse. Created suspended.
create task consume_events warehouse=LAB_WH schedule='5 MINUTE'
when system$stream_has_data('PENDING')
as call ingest();
-- alter task consume_events resume;
-- alter task consume_events suspend;
