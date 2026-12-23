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
s=s.replace("</style>",read("code/ui/print.css")+"\n</style>",1)
s=s.replace("离线运行</span>","2011–2012</span>").replace("下一小时</div>","共享单车值班记录</div>")
s=s.replace("全网值班总览","全网租借量预报").replace("从原始小时到可用特征","小时记录与特征核查").replace("多少风险值得提醒？","提醒线与误报代价")
# Edit visible copy only, preserving the frozen scoring scripts and data.
head,ui=s.rsplit('<script>',1)
for line in read("code/ui/wording.txt").splitlines():
 old,new=line.split('|',1)
 if old not in ui:print('Missing:',old)
 ui=ui.replace(old,new)
s=head+'<script>'+ui
import base64
for image in Path('figures/print').glob('*.png'):
 original=Path('figures')/image.name
 s=s.replace(base64.b64encode(original.read_bytes()).decode(),base64.b64encode(image.read_bytes()).decode())
Path("index-plus.html").write_text(s,encoding="utf8")
