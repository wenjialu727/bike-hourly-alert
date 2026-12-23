"""Check HTML values independently using Python's standard library, no parameter fitting."""
import csv, io, json, re, math, zipfile, hashlib, collections
from datetime import date
from pathlib import Path
from statistics import median,mean
root=Path(__file__).resolve().parents[1]
def read(name):return (root/name).read_text(encoding='utf-8-sig')
def tab(name):return list(csv.DictReader(io.StringIO(read('results/'+name+'.csv'))))
def require(ok,context):
    if not ok:raise ValueError(context)
html=read('index.html')
data=json.loads(html.split('<script id="data" type="application/json">')[1].split('</script>')[0])
require(not re.search(r'(src|href)\s*=\s*["\x27]https?://',html),'external resource')
coeff=collections.defaultdict(list)
for row in tab('03-coefficients'):coeff[row['model']].append(float(row['estimate']))
def dot(model,x):
    require(len(coeff[model])==len(x),model)
    return sum(c*t for c,t in zip(coeff[model],x))
q=float(next(x['scaled'] for x in tab('03-quantiles') if x['model']=='nb'))
limits=(300,400,500,600)
slots=collections.defaultdict(list)
hours={};profiles={};position=0;errors=[];gaps=0
with zipfile.ZipFile(root/'data/bike.zip') as f:
    raw=list(csv.DictReader(io.TextIOWrapper(f.open('hour.csv'),encoding='utf8')))
for a in raw:
    day=a['dteday'];h=int(a['hr']);work=int(a['workingday']);t=date.fromisoformat(day).toordinal()*24+h
    y=int(a['cnt'])
    require(t not in hours,'duplicate hour')
    if day<'2012-07-01':slots[work,h].append(y)
    previous=[hours[t-24*j][0] for j in range(2,30) if t-24*j in hours and hours[t-24*j][1]==work]
    base=median(previous) if previous else None
    if day>='2012-07-01':
        # No actual counts for the current or subsequent timestamps have entered hours.
        row=data['rows'][position];position+=1
        last=hours.get(t-1,(None,))[0];week=hours.get(t-168,(None,))[0]
        require(row[:6]==[day,h,work,last,week,base] and row[9]==y,(day,h,'calendar/history'))
        if None in (last,week,base,profiles.get(t-1)):
            count=median(slots[work,h]) if base is None else base
            probs=[mean(n>=k for n in slots[work,h]) for k in limits]
            bounds=[None,None];gaps+=1
        else:
            delta=last-profiles[t-1]
            change=math.log((last+10)/(profiles[t-1]+10))
            count=math.exp(dot('nb',[1,math.log1p(base),math.log1p(week),change,work,work*change]))
            probs=[1/(1+math.exp(-dot('logit'+str(k),[1,math.sqrt(base),week,delta,work,delta*work]))) for k in limits]
            w=q*math.sqrt(count+1)
            def near_integer(n):return round(n) if abs(n-round(n))<1e-10 else n
            bounds=[max(0,math.floor(near_integer(count-w))),math.ceil(near_integer(count+w))]
        require(row[7:9]==bounds,(day,h,'bounds'))
        errors.append([abs(count-row[6]),max(abs(x-v) for x,v in zip(probs,row[10:]))])
    hours[t]=(y,work);profiles[t]=base
cn,pr=map(max,zip(*errors))
require(position==len(data['rows'])==4376 and gaps==44 and cn<1e-8 and pr<1e-10,'front end mismatch')
cal=data['rows'][:744]
require(cal[-1][0]=='2012-07-31','calibration')
scale=sorted(abs(a[9]-a[6])/math.sqrt(a[6]+1) for a in cal)[math.ceil(.9*745)-1]
require(abs(scale-q)<1e-10,'interval scale')
for rule in data['03-cut']:
    k,r=rule['limit'],rule['ratio']
    for model,grid,col in [('logit',[j/100 for j in range(1,100)],10+limits.index(k)),('reg',[j*k/100 for j in range(50,149)],6)]:
        def obj(c):
            return sum((r if a[9]>=k else 1) for a in cal if (a[col]>=c)!=(a[9]>=k)),-c
        require(min(grid,key=obj)==rule[model],(model,k,r))
size=sum(p.stat().st_size for p in (root/'data').rglob('*') if p.is_file())
with zipfile.ZipFile(root/'data/bike.zip') as f:expanded=sum(i.file_size for i in f.infolist())
require(max(size,expanded)<10_000_000,'size')
broken=[]
for p in root.rglob('*.md'):
    for rel in re.findall(r'\]\(([^)]+)\)',p.read_text('utf-8-sig')):
        if not rel.startswith(('https://','http://','#')) and not (p.parent/rel).exists():broken.append(str(p.name)+' '+rel)
require(not broken,broken)
result=dict(raw_rows=len(raw),checked_hours=position,probability_values=position*4,
            fallback=gaps,regular_intervals=position-gaps,max_count_error=cn,max_probability_error=pr,
            verified_cutoffs=len(data['03-cut'])*2,interval_scale=scale,data_folder_bytes=size,
            archive_expanded_bytes=expanded,broken_links=broken,html_sha256=hashlib.sha256((root/'index.html').read_bytes()).hexdigest())
(root/'results/06-audit.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf8')
print(result)

