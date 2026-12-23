"""Build the single-file app from R snapshots, tables and plots. Python standard library only."""
import csv, json, base64, pathlib, tempfile, subprocess, hashlib, os
P=pathlib.Path
os.chdir(P(__file__).resolve().parent.parent)
def read(p):
    return P(p).read_text(encoding='utf-8-sig')
def val(v):
    if v in ('NA',''): return None
    try: return int(v)
    except ValueError:
        try: return float(v)
        except ValueError: return v
def table(path):
    return [{k:val(v) for k,v in row.items()} for row in csv.DictReader(read(path).splitlines())]
for phase in ['03','04']:
    for r in table('results/'+phase+'-manifest.csv'):
        if hashlib.sha256(P(r['path']).read_bytes()).hexdigest()!=r['sha256']:raise ValueError(r['path'])
with tempfile.TemporaryDirectory() as td:
    subprocess.run(['Rscript','code/05_export.R',td],check=True)
    rows=table(P(td)/'rows.csv')
D={'rows':[list(r.values()) for r in rows]}
for name in ['02-hours','02-lags','03-cut','03-regression','03-metrics','03-coefficients','03-diagnostics','04-regression','04-classification','04-intervals','04-budget','audit','high-tail','gaps']:
    D[name]=table('results/'+name+'.csv')
D['img']={n:'data:image/png;base64,'+base64.b64encode(P('figures/'+n+'.png').read_bytes()).decode() for n in ('02-calendar','02-deviation','02-lags','03-gain','03-calibration','04-coverage','04-cost')}
html=read('code/ui/index.html').replace('/*STYLE*/',read('code/ui/theme.css')).replace('/*DATA*/',json.dumps(D,separators=(',',':'),allow_nan=False).replace('</','<\\/')).replace('/*APP*/',read('code/ui/app.js'))
P('index.html').write_text(html,encoding='utf8')
print('index.html',len(rows),'hours,',P('index.html').stat().st_size,'bytes')
