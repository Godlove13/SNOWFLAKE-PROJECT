-- Select a sandbox database and warehouse first. Fail if the schema exists.
create schema vendor_lab;
use schema vendor_lab;
create table landing (
 event_id varchar not null, vendor_id varchar, revision integer,
 operation varchar, vendor_name varchar
);
create stream pending on table landing append_only=true;
create table ledger like landing;
create procedure ingest() returns varchar language sql as
$$
begin
 merge into ledger t using (
  select event_id,vendor_id,revision,operation,vendor_name from pending
  qualify row_number() over(partition by event_id order by revision desc, vendor_id, operation, vendor_name)=1
 ) s on t.event_id=s.event_id
 when not matched then insert all by name;
 return 'Batch processed';
end;
$$;
-- shared models
create view classified as
select *, case
 when nullif(trim(vendor_id),'') is null or revision is null or revision<1
   or operation is null or operation not in ('CREATE','UPDATE','DELETE','INACTIVATE')
   or (operation <> 'DELETE' and nullif(trim(vendor_name),'') is null)
 then 'REVIEW' else operation end as change_type
from ledger;

create view latest_state as
select vendor_id, vendor_name, revision, change_type,event_id from (
 select *,row_number() over(partition by vendor_id order by revision desc,event_id desc) as rn
 from classified where change_type <> 'REVIEW'
) ranked where rn=1;

create view vendor_directory as
select vendor_id,vendor_name,revision,
 case when change_type='INACTIVATE' then 'INACTIVE' else 'ACTIVE' end as status
from latest_state where change_type <> 'DELETE';

create view quality_queue as select * from classified where change_type='REVIEW';
create view vendor_kpis as select status,count(*) as vendors from vendor_directory group by status;
-- end models
