use schema vendor_lab;
insert into landing values
('e1','A',1,'CREATE','Summit'),
('e2','B',1,'CREATE','River'),
('e3','C',1,'CREATE','Vista');
call ingest();
select * from vendor_kpis;
insert into landing values
('e4','A',3,'UPDATE','Summit Parts'),
('e4','A',3,'UPDATE','Summit Parts'),
('e5','B',2,'INACTIVATE','River'),
('e6','C',3,'DELETE',null),
('e7','A',4,'UPDATE',' ');
call ingest();
insert into landing values
('e8','C',2,'UPDATE','Vista Old'),
('e1','A',1,'CREATE','Summit');
call ingest();
select * from vendor_directory order by vendor_id;
select * from quality_queue;
select * from vendor_kpis;
