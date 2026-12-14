"""Generate a dbt project from the pipeline's canonical view definitions."""
from pathlib import Path
import re, sqlite3

base = Path(__file__).resolve().parent
sql = (base.parent / 'pipeline.sql').read_text()
models = dict(re.findall(r'create view (\w+) as\s*(.*?);', sql, re.S))
assert set(models)=={'classified','latest_state','vendor_directory','quality_queue','vendor_kpis'}
root = base / 'vendor_dbt'
out = root / 'models'
out.mkdir(parents=True, exist_ok=True)
(root/'dbt_project.yml').write_text("""name: vendor_dbt
version: '1.0.0'
config-version: 2
profile: vendor_dbt
models:
  vendor_dbt:
    +materialized: view
""")
(out/'schema.yml').write_text("""version: 2
sources:
  - name: raw_vendor
    schema: VENDOR_LAB
    tables:
      - name: LEDGER
        columns:
          - name: EVENT_ID
            tests: [unique, not_null]
models:
  - name: vendor_directory
    columns:
      - name: VENDOR_ID
        tests: [unique, not_null]
      - name: STATUS
        tests:
          - not_null
          - accepted_values:
              arguments:
                values: ['ACTIVE', 'INACTIVE']
  - name: vendor_kpis
    columns:
      - name: STATUS
        tests: [unique, not_null]
""")
db=sqlite3.connect(':memory:')
db.execute('create table ledger(event_id text primary key,vendor_id text,revision integer,operation text,vendor_name text)')
import csv
with (base/'vendors.csv').open() as f:
    rows=list(csv.reader(f))[1:]
db.executemany('insert or ignore into ledger values(?,?,?,?,?)', rows*2)
for name, query in models.items():
    def link(match):
        table=match[1]
        target="source('raw_vendor','LEDGER')" if table=='ledger' else "ref('%s')"%table
        assert table=='ledger' or table in models
        return 'from {{ '+target+' }}'
    template=re.sub(r'from (\w+)',link,query)
    (out/(name+'.sql')).write_text(template+'\n')
    db.execute('create view '+name+' as '+query)
failures=db.execute((base.parent/'checks.sql').read_text()).fetchall()
if failures:
    raise RuntimeError(failures)
print('Generated five models. Local fixture replay passed.')
