-- Expect zero failures after demo.sql
select 'ledger' as failure where (select count(*) from ledger)<>8
union all select 'review' where (select count(*) from quality_queue)<>1
or not exists(select 1 from quality_queue where event_id='e7')
union all select 'active' where not exists(select 1 from vendor_directory where vendor_id='A' and vendor_name='Summit Parts' and status='ACTIVE')
union all select 'inactive' where not exists(select 1 from vendor_directory where vendor_id='B' and status='INACTIVE')
union all select 'deleted' where exists(select 1 from vendor_directory where vendor_id='C')
union all select 'total' where (select sum(vendors) from vendor_kpis)<>2;
