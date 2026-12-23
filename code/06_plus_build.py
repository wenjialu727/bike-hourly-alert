from pathlib import Path
import os,json,csv
os.chdir(Path(__file__).resolve().parent.parent)
def read(p):return Path(p).read_text(encoding="utf-8-sig")
def data(p):
 return [{k:float(x) if k not in ('month','model') else x for k,x in r.items()} for r in csv.DictReader(read('results/06-plus-'+p+'.csv').splitlines())]
s=read('index.html')
key="function laboratory(){"
assert s.count(key)==1
s=s.replace(key,"const plusData="+json.dumps({k:data(k) for k in ('monthly','summary')})+";\n"+read("code/ui/plus.js")+"\n"+key+"\n if(lab===4)return plusLab()")
assert "'参数与诊断','预测区间']" in s
s=s.replace("'参数与诊断','预测区间']","'参数与诊断','预测区间','逐月改进实验']")
Path("index-plus.html").write_text(s,encoding="utf8")
