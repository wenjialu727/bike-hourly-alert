"""Rebuild in an isolated new directory. No existing model, test snapshot or plots are inputs."""
import argparse,csv,hashlib,json,os,pathlib,shutil,subprocess,sys,tempfile,time
P=pathlib.Path
base=P(__file__).resolve().parents[1]
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def records(p):
    with p.open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def verify(root,phase):
    entries=records(base/f'results/{phase}-manifest.csv')
    for e in entries:
        p=root/e['path']
        if digest(p)!=e['sha256']:raise ValueError('Hash mismatch: '+str(p))
    print('Verified',phase,len(entries),flush=True)
def main():
    args=argparse.ArgumentParser()
    args.add_argument('--browser',action='store_true',help='also run the offline Chrome smoke tests with Node + Playwright')
    args.add_argument('--output',type=P,help='new, non-existing output folder; default is a fresh temp folder')
    args=args.parse_args()
    if args.output:
        dst=args.output.resolve()
        dst.mkdir(parents=True,exist_ok=False)
    else:dst=P(tempfile.mkdtemp(prefix='bike-qa-'))
    print('Rebuild:',dst,flush=True)
    for n in ['data','figures','reports','results']: (dst/n).mkdir()
    shutil.copytree(base/'code',dst/'code',ignore=shutil.ignore_patterns('__pycache__','node_modules'))
    shutil.copyfile(base/'data/bike.zip',dst/'data/bike.zip')
    log=[]
    def run(name,*cmd):
        now=time.monotonic()
        proc=subprocess.run(cmd,cwd=dst,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        (dst/(name+'.log')).write_bytes(proc.stdout)
        if proc.returncode:
            print(proc.stdout.decode('utf8','replace')[-2000:])
            raise RuntimeError('Failed '+name)
        log.append({'step':name,'seconds':round(time.monotonic()-now,2),'exit':0})
        print(name,'OK',flush=True)
    def R(name,*args):run(name,'Rscript','code/'+name+'.R',*args)
    for n in ['01_audit','02_eda','03_models','03_charts']:R(n)
    verify(dst,'03')
    run('dry','Rscript','code/04_score.R','--dry')
    for n in ['04_score','04_metrics','04_check','04_charts']:R(n)
    # The existing builder also checks provenance files; copy them only after reconstruction.
    for phase in ['03','04']:
        shutil.copyfile(base/f'results/{phase}-manifest.csv',dst/f'results/{phase}-manifest.csv')
    for phase in ['04','05']:
        for e in records(base/f'results/{phase}-manifest.csv'):
            if e['path'].startswith('reports/'):shutil.copyfile(base/e['path'],dst/e['path'])
    verify(dst,'04')
    run('05_build',sys.executable,'code/05_build.py')
    verify(dst,'05')
    if args.browser:run('05_test','node','code/05_test.cjs')
    files=[P('index.html')]+sorted(p.relative_to(dst) for n in ('results','figures') for p in (dst/n).glob('*') if 'manifest' not in p.name)
    comp=[{'file':str(p.as_posix()),'sha256':digest(dst/p),'same':digest(dst/p)==digest(base/p)} for p in files]
    if not all(e['same'] for e in comp):raise ValueError([e['file'] for e in comp if not e['same']])
    for name,rows in [('steps',log),('hashes',comp)]:
        with (dst/f'06-{name}.csv').open('w',encoding='utf8',newline='') as fh:
            w=csv.DictWriter(fh,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    print(len(comp),'generated files identical. Original project unchanged.')
if __name__=='__main__':main()
