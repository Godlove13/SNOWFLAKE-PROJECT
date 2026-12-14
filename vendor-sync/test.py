"""Run shared SQL locally. Emulate stream batches using a unique event key."""
from pathlib import Path
import sqlite3

db = sqlite3.connect(':memory:')
db.execute('create table ledger(event_id text primary key,vendor_id text,revision integer,operation text,vendor_name text)')
db.executescript(Path('pipeline.sql').read_text().split('-- shared models')[1].split('-- end models')[0])
for replay in range(2):
    for statement in Path('demo.sql').read_text().split(';'):
        if statement.strip().startswith('insert into landing'):
            db.execute(statement.replace('insert into landing','insert or ignore into ledger'))
    failures = db.execute(Path('checks.sql').read_text()).fetchall()
    assert not failures, failures
    print('Pass', replay+1, db.execute('select * from vendor_kpis order by status').fetchall())
