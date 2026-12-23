'use strict';
const $=id=>document.getElementById(id),D=JSON.parse($('data').textContent);
const rows=D.rows.map(([day,h,w,last,week,base,n,lo,hi,y,...p])=>({day,h,w,last,week,base,n,lo,hi,y,p,t:Date.parse(day)/3600000+h}));
const limits=[300,400,500,600],ratios=[1,2,5,10],dev=rows.filter(a=>a.day>='2012-08-01'&&a.day<'2012-10-01'),test=rows.filter(a=>a.day>='2012-10-01'&&a.lo!=null);
const names=['运营总览','数据探索','数据处理','模型实验室','历史回放','策略模拟'];
let page=0,k=500,r=5,at=rows.findIndex(a=>a.day=='2012-08-05'&&a.h==13),view=0,hour=8,work=1,audit=0,lab=0,period=1,model='nb',trial=0,slider=28;
const num=(v,d=0)=>v==null||!Number.isFinite(+v)?'—':(+v).toFixed(d),pc=(v,d=1)=>v==null||!Number.isFinite(v)?'—':num(v*100,d)+'%',pad=x=>String(x).padStart(2,'0'),clock=a=>pad(a.h)+':00',stamp=a=>a.day.slice(5)+'　'+clock(a);
const cut=()=>D['03-cut'].find(x=>x.limit===k&&x.ratio===r),prob=a=>a.p[limits.indexOf(k)];
const btn=(text,fn,c='')=>`<button class="${c}" onclick="${fn}">${text}</button>`;
function select(label,values,value,fn,display=x=>x){return `<label>${label}<select aria-label="${label}" onchange="${fn}">${values.map(x=>`<option value="${x}" ${x===value?'selected':''}>${display(x)}</option>`).join('')}</select></label>`}
const tabs=(values,idx,f)=>`<div class="tabs">${values.map((t,i)=>btn(t,f+'('+i+')',idx===i?'active':'')).join('')}</div>`;
const intro=(title,sub,controls='',over=names[page])=>`<div class="row intro"><div><div class="kicker">${over}</div><h1>${title}</h1><div class="hint">${sub}</div></div><div class="filters">${controls}</div></div>`;
const card=(title,x,unit,detail,c='')=>`<section class="${c}"><small>${title}</small><div class="metric">${x}<small>${unit}</small></div><div class="hint">${detail}</div></section>`;
const row=(a,b)=>`<div class="row rule"><span>${a}</span><strong>${b}</strong></div>`;
const table=(heads,body,focus=-1)=>`<div class="scroll"><table><thead><tr>${heads.map(x=>'<th>'+x+'</th>').join('')}</tr></thead><tbody>${body.map((a,i)=>`<tr class="${i===focus?'focus':''}">${a.map(x=>'<td>'+x+'</td>').join('')}</tr>`).join('')}</tbody></table></div>`;
const legend=(label,c)=>`<span class="legend" style="--c:var(--${c})">${label}</span>`;
const img=(name,alt)=>`<img src="${D.img[name]}" alt="${alt}">`;
const cfg=()=>select('高负荷门槛',limits,k,'setCfg(+this.value,r)',x=>x+' 单')+select('漏报代价',ratios,r,'setCfg(k,+this.value)',x=>x+' 倍');
function setCfg(a,b){k=a;r=b;slider=Math.round(100*cut().logit);draw()}
const riskNote=()=>k==600?'<p class="warn">600 单模型曾出现极端概率警告，仅作敏感性分析。</p>':'';
function chart(labels,series,chosen,limit=null,band=null){
 const X=i=>60+596*i/(labels.length-1),top=Math.max(100,Math.ceil(Math.max(...series.flatMap(a=>a.v),limit,band?.hi||0)/100)*100),Y=v=>230-202*v/top;
 let s='<div class="plot"><svg class="chart" role="img" aria-label="逐小时租借量，单位为单" viewBox="0 0 690 266">';
 for(let i=0;i<=4;i++){let y=Y(top*i/4);s+=`<line x1="50" x2="660" y1="${y}" y2="${y}" stroke="var(--line)"/><text x="52" y="${y+5}" text-anchor="end">${top*i/4}</text>`}
 s+=`<line x1="${X(chosen)}" x2="${X(chosen)}" y1="20" y2="230" stroke="var(--sub)" stroke-dasharray="3 4"/>`;
 if(limit)s+=`<line x1="50" x2="665" y1="${Y(limit)}" y2="${Y(limit)}" stroke="var(--alt)" stroke-dasharray="6 5"/>`;
 if(band?.lo!=null)s+=`<rect x="${X(chosen)-9}" width="18" y="${Y(band.hi)}" height="${Y(band.lo)-Y(band.hi)}" rx="6" fill="var(--a)" opacity=".27"/>`;
 labels.forEach((t,i)=>{if(innerWidth<600?((i%(labels.length<15?2:4)===0&&i<labels.length-2)||i===labels.length-1):(labels.length<15||i%2===0))s+=`<text x="${X(i)}" y="254" text-anchor="middle">${t}</text>`});
 for(const a of series){let line='',dots='';a.v.forEach((v,i)=>{if(v==null)return;line+=(i&&a.v[i-1]!=null?'L':'M')+X(i)+' '+Y(v)+' ';dots+=`<circle cx="${X(i)}" cy="${Y(v)}" r="${i===chosen?6:3}" fill="var(--${a.c})" stroke="var(--card)" stroke-width="1.4"><title>${labels[i]} 时 · ${a.name} ${num(v,1)} 单</title></circle>`});s+=`<path d="${line}" fill="none" stroke="var(--${a.c})" stroke-width="2.8" stroke-linejoin="round"/>${dots}`}
 return s+'</svg></div>'
}
function chooseDate(day,h){
 let idx=rows.findIndex(x=>x.day===day&&x.h===h);
 if(idx<0)idx=rows.findIndex(x=>x.day===day);
 if(idx>=0)at=idx;draw()
}
const dates=[...new Set(rows.map(a=>a.day))].filter(x=>x>='2012-08-01');
function overview(){
 const a=rows[at],t=cut(),p=prob(a),flag=p>=t.logit,other=a.n>=t.reg,back=a.lo==null;
 const history=Array.from({length:12},(_,i)=>rows.slice(Math.max(at-11,0),at+1).find(b=>b.t===a.t-11+i));
 const controls=select('历史日期',dates,a.day,'chooseDate(this.value,rows[at].h)')+select('整点',rows.filter(b=>b.day===a.day).map(x=>x.h),a.h,'chooseDate(rows[at].day,+this.value)',x=>pad(x)+':00')+cfg();
 return intro('全网值班总览',a.day+'　'+clock(a)+' – '+pad((a.h+1)%24)+':00　·　'+(a.w?'工作日':'休息日')+'　·　'+(back?'历史不足，已回退':a.day<'2012-10-01'?'开发复核期':'末季独立测试'),controls,'CAPITAL BIKESHARE　/　历史模拟')+
 `<div class="grid">${card('本小时预计租借量',num(a.n),'单',back?'历史常态回退':'负二项回归　·　上小时实际 '+(a.last??'缺失')+' 单','feature')}
 ${card('90% 预测区间',back?'未提供':a.lo+' – '+a.hi,back?'':'单',back?'回退时段未单独校准':'末季覆盖 90.9%　·　通勤时段 83.3%')}
 ${card('达到 '+k+' 单的概率',pc(p),'',back?'训练期同类时段频率':'Logistic 回归　·　提醒线 '+pc(t.logit,0))}</div>
 <div class="grid wide"><section><div class="row"><h2>近 12 小时租借量</h2><div class="split">${legend('已结束小时','blue')}${legend('本小时预测','a')}${legend(k+' 单','alt')}</div></div>
 ${chart(history.map((_,i)=>pad((a.h+13+i)%24)),[{name:'实际',c:'blue',v:history.map((b,i)=>i<11?b?.y??null:null)},{name:'预测',c:'a',v:history.map((b,i)=>i===11?a.n:null)}],11,k,a)}
 <div class="hint">横轴为小时起点，单位为单。断点表示缺少记录。${back?'':'末端色带为本小时预测区间。'}</div></section>
 <section><div class="row"><h2>值班建议</h2><span class="badge">${flag===other?'两条规则一致':'两条规则有分歧'}</span></div>
 <div class="metric ${flag?'warn':'accent'}">${flag?'提前关注':'常规观察'}</div>
 <small>按概率策略判断　·　漏报代价为误报的 ${r} 倍</small>
 <div class="bar"><i style="width:${pc(p,4)}"></i><em style="left:${pc(t.logit)}"></em></div>
 ${row('概率提醒线 '+pc(t.logit,0),flag?'提醒':'不提醒')}${row('单量提醒线 '+num(t.reg)+' 单',other?'提醒':'不提醒')}
 ${row('同类时段常态',(a.base??'—')+' 单')}${row('上周同一小时',a.week==null?'无记录':a.week+' 单')}
 <div class="buttons pad">${btn('比较策略 →','trial=rows[at].day.slice(5,7)*1>=10?1:0;go(5)','cta')}${btn('模拟值班','go(4)')}</div>${riskNote()}</section></div>
 <div class="row"><small>按完整精度判断。日期与小时仅列出有记录的时段。此处模拟全网租借量，无法推断单站库存。</small><div class="buttons">${btn('查看回退案例',"chooseDate('2012-10-30',13)")}${btn('返回示例',"chooseDate('2012-08-05',13)")}</div></div>`
}
function explore(){
 const g=D['02-hours'].filter(a=>a.work===work),a=g[hour],top=g.reduce((l,v)=>l.median>v.median?l:v);
 return intro('什么时候最忙？','训练期　·　2011 年 1 月至 2012 年 6 月　·　13,003 小时',tabs(['典型日','日历热图','偏差延续'],view,'setView'))+
 (view===0?`<div class="grid wide"><section><div class="row"><h2>每小时租借量中位数</h2><div class="split">${legend('工作日','a')}${legend('休息日','alt')}</div></div>
 ${chart(g.map(b=>pad(b.hour)),[1,0].map(w=>({name:w?'工作日':'休息日',c:w?'a':'alt',v:D['02-hours'].filter(x=>x.work===w).map(b=>b.median)})),hour)}
 <div class="hint">横轴为小时，纵轴为租借量（单）。虚线标出选中时段。</div></section>
 <section><div class="row">${select('日期类型',[1,0],work,'work=+this.value;draw()',v=>v?'工作日':'休息日')}${select('小时',g.map(z=>z.hour),hour,'hour=+this.value;draw()',v=>pad(v)+':00')}</div>
 <div class="metric">${a.median}<small>单 · 中位数</small></div>${row('记录数',a.n)}${row('中间 50% 的范围',a.q25+' – '+a.q75+' 单')}${row('至少 500 单',pc(a.high/a.n))}${row('典型高峰',pad(top.hour)+':00 · '+top.median+' 单')}</section></div>
 <section><h2>周内配对比较</h2>${table(['工作日减休息日','平均差（单 / 小时）','按周重抽样 95% 区间','工作日更忙'],[['早间 07–09','+197.2','+182.8 至 +211.2','77 / 77 周'],['午间 12–14','−168.1','−191.1 至 −145.6','3 / 77 周'],['傍晚 16–18','+77.7','+59.6 至 +96.5','67 / 77 周']])}<p>77 个完整周中，早间差值都大于午间差值。四周合并的 19 组也同方向，双侧符号检验 p &lt; 0.001。相邻周仍可能相关，不能据此认定因果关系。</p></section>`:
 view===1?`<section>${img('02-calendar','小时租借量日历热图')}<p>训练期高负荷仅占 5.05%。始终不提醒也能得到 94.95% 的准确率，却会漏掉全部 657 个高负荷小时。后续比较需看召回和损失。</p></section>`:
 `<div class="stack"><section>${img('02-deviation','相邻小时偏差散点图')}<p>2012 年 4 月 16 日 9 点，比例延续预测 1,104 单，实际 297 单。方向相同也可能高估变化幅度。</p></section><section>${img('02-lags','滞后相关与分块区间')}${table(['间隔','有效配对','Pearson','Spearman'],D['02-lags'].map(x=>[x.lag+' 小时',x.pairs,num(x.r,3),num(x.rho,3)]))}</section></div>`)
}
function setView(i){view=i;draw()}
function setAudit(i){audit=i;draw()}
function cleaning(){
 const a=rows.find(x=>x.day==='2012-08-05'&&x.h===13);
 return intro('从原始小时到可用特征','训练、校准与开发复核　·　2011 年 1 月至 2012 年 9 月',tabs(['审计台账','时间缺口','异常记录','特征追溯'],audit,'setAudit'))+
 `<div class="grid">${card('日历小时标签','15,336','小时','639 天 × 24 个小时标签')}${card('实际记录','15,211','行','缺口 125 个　·　重复时间键 0 个')}${card('核心特征完整','14,885','行','326 行历史不足　·　保留原始记录')}</div>`+
 [`<section><h2>按用途划分数据</h2>${table(['用途','原始记录','特征完整','历史不足','缺上小时','缺上周同期'],D.audit.map((b,i)=>[['训练','7 月校准','8–9 月复核'][i],b.rows,b.complete,b.fallback,b.no_last,b.no_week]))}<p>缺失原因可以重叠。原表没有空字段，639 天的日合计均与小时表一致。临时及注册用户数只用于核对总量，实测天气、日总量和当小时分项均不进入预测。</p></section>`,
 `<section><h2>125 个缺口中，95 个发生在凌晨 0–5 点</h2><p>例如 2011 年 1 月 2 日缺少 05:00。06:00 的上一行是 04:00，不能充当上小时。按时钟精确查找，缺口保留未知，历史信息不足时回退。</p><div style="max-height:350px;overflow:auto">${table(['缺少的日期','起始小时','处理'],D.gaps.map(a=>[a.date,pad(a.hour)+':00','不填零']))}</div></section>`,
 `<section><h2>17 个训练期异常高值全部保留</h2><p>按工作日状态与小时分组，标出超过上四分位数加三倍四分位距的记录。分项相加与日汇总吻合，缺少判错依据。</p>${table(['日期','小时','日期类型','实际单量'],D['high-tail'].map(a=>[a.dteday,pad(a.hr)+':00',a.workingday?'工作日':'休息日',a.cnt]))}</section>`,
 `<div class="grid two"><section><h2>2012 年 8 月 5 日 13 点 · 预测前</h2>${row('12 点实际租借量',a.last+' 单')}${row('7 月 29 日 13 点',a.week+' 单')}${row('同类时段常态',a.base+' 单')}${row('工作日标志','0 · 休息日')}<p>常态取目标日前第 2–29 天、同小时同类日期的中位数。实际量须在小时结束后才可用。</p></section><section><h2>缺少历史怎么办？</h2><p>单量先回退到近期常态，再取训练期同类时段中位数。概率回退到训练期同类时段的达线频率。回退记录不显示预测区间。</p><div class="note">独立测试中有 44 个回退小时，平均绝对误差为 53.19 单。另有 40 个小时没有实际记录，不填零、不计分。</div></section></div>`][audit]
}
const labels={median:'训练中位数',week:'上周同期',typical:'滚动中位数',profile:'滚动中位数',carry:'全额延续',ratio:'比例延续',linear0:'线性 · 初版',linear:'线性回归',poisson0:'Poisson · 初版',nb0:'负二项 · 初版',poisson:'Poisson',nb:'负二项',logit:'Logistic',probit:'Probit',prior:'训练达线率',history:'近期达线率'};
function setLab(i){lab=i;draw()}
function changePeriod(i){period=i;draw()}
function laboratory(){
 const pre=period?'04-':'03-',scope=period?'main':'review',data=D[pre+(lab===1?(period?'classification':'metrics'):'regression')].filter(a=>(a.group||a.period)===scope&&(lab!==1||a.limit===500));
 const title=intro('五种模型的表现','每小时 500 单情景　·　'+(period?'2012 年 10–12 月　·　2,124 个历史完整小时':'2012 年 8–9 月　·　1,464 小时'),tabs(['开发复核','独立测试'],period,'changePeriod'))+
 `<div class="row pad">${tabs(['单量回归','高负荷分类','参数与诊断','预测区间'],lab,'setLab')}<small>模型与提醒线均在末季测试前冻结</small></div>`
 if(lab===0)return title+`<section><h2>单量预测误差</h2>${table(['方法','MAE ↓','RMSE ↓','平均偏差','R² ↑'],data.map(a=>[labels[a.model],num(a.MAE,2),num(a.RMSE,2),num(a.bias,2),num(a.R2,4)]),data.findIndex(a=>a.model==='nb'))}<p>${period?'负二项相对比例规则少错 0.95 单，改善区间为 −0.05 至 1.81 单，尚不能确认优势稳定。Poisson 的 RMSE 更低。':'Poisson 的 MAE 最低。负二项只高 0.82%，依据 1% 容差及更接近 1 的离散比选作主模型。初版计数模型用绝对偏差变换，优化版用相对变化。'}</p>${period?'':img('03-gain','相对比例延续的误差改善')}</section>`
 if(lab===1)return title+`<section><h2>概率预测与预警 · 统一 50% 提醒线</h2>${table(['模型','Brier ↓','AUC ↑','精确率','召回率','误报','漏报'],data.map(a=>[labels[a.model],num(a.Brier,5),num(a.AUC,5),pc(a.precision),pc(a.recall),a.fp,a.fn]),data.findIndex(a=>a.model==='logit'))}<p>${period?'Logistic 平均预测 11.73%，实际达线 10.97%。在 60%–70% 概率组中只有 8/19 小时达线。Probit 的 Brier 略低，保留冻结的 Logistic。':'Logistic 概率误差略低。Probit 的 5,720 个训练概率极接近 0 或 1，出现数值警告。'}</p>${period?'':img('03-calibration','开发期概率校准')}</section>`
 if(lab===2){
 const models=['linear','poisson','nb','logit','probit'],c=D['03-coefficients'].filter(x=>x.model===model+(['logit','probit'].includes(model)?'500':''));
 return title+`<div class="grid two"><section><div class="row"><h2>训练参数</h2>${select('选择模型',models,model,'model=this.value;draw()',x=>labels[x])}</div>${table(['变量','系数'],c.map(a=>[a.term,num(a.estimate,6)]))}<p>${({linear:'上小时额外多 100 单，其他条件相同，预测在休息日多约 85 单，工作日多约 77 单。',nb:'工作日上小时平滑比值增加 10%，其余条件不变，预测量约增加 8.7%。',poisson:'对数链接下，变化系数表示上小时平滑比值与预测均值的弹性。',logit:'休息日上小时偏差增加 10 单，其余变量固定，达线胜算约乘 1.31。',probit:'系数作用于标准正态分布的分位数，不能直接解释成概率增减。'})[model]}</p></section>
 <section><h2>训练残差诊断</h2>${table(['模型','离散比','1 小时相关','24 小时相关'],D['03-diagnostics'].filter(x=>models.includes(x.model)).map(x=>[labels[x.model],num(x.dispersion,2),num(x.lag1,3),num(x.lag24,3)]))}<p>Poisson 过度离散。负二项仍有日周期残差，采用七日块重抽样描述不确定性。</p><div class="note">工作日常态和上周同期均为 450 单、上小时常态为 400 单时，上小时实际由 400 增至 450 单，预计单量从 453.5 升至 501.6 单，达线概率从 18.3% 升至 45.4%。</div></section></div>`}
 return title+`<section><h2>90% 预测区间 · 负二项回归</h2>${period?img('04-coverage','末季覆盖率')+'<p>按预测量调整后，平均宽度从 135.84 单减至 107.44 单。通勤时段仍有 59 个小时落在区间外。</p>':'<p>用 7 月 744 小时的误差校准。固定半宽为 74.49 单，调整半宽为 4.00735 × √(预测量 + 1)。下限取非负整数，上限向上取整。切换独立测试查看覆盖率。</p>'}</section>`
}
let game=null,timer=null,start=dev.findIndex(a=>a.day==='2012-08-05'&&a.h===11);
function begin(auto){if(game&&!game.done)return;stop();game={auto,i:0,log:[],done:false};if(auto)run();draw()}
function stop(){clearInterval(timer);timer=null}
function run(){timer=setInterval(()=>{if(!game||game.done)return stop();if(game.i===game.log.length)decide(prob(dev[start+game.i])>=cut().logit);else advance()},2700)}
function pause(){if(timer)stop();else run();draw()}
function clearGame(){stop();game=null;draw()}
function cost(flag,a){return flag?(a.y>=k?0:1):a.y>=k?r:0}
function decide(flag){
 if(!game||game.done||game.log.length!==game.i)return
 let a=dev[start+game.i],loss=cost(flag,a)
 game.log.push({a,flag,loss,result:loss?(flag?'误报':'漏报'):(flag?'命中':'正确静默')})
 if(game.log.length===4){game.done=true;stop()}
 draw()
}
function advance(){if(game&&!game.done&&game.log.length>game.i){game.i++;draw()}}
function replay(){
 const fixed=game&&!game.done,g=game||{i:0,log:[]},a=dev[start+g.i],shown=g.log.length>g.i,p=prob(a);
 const controls=game?'':select('回放起点',dev.slice(0,-3).map((_,i)=>i),start,'start=+this.value;draw()',i=>stamp(dev[i]))+cfg();
 const score=g.log.reduce((s,x)=>s+x.loss,0);
 const action= !game?btn('开始人工值班','begin(false)','cta')+btn('自动演示','begin(true)'):
 g.done?btn('重新选择','clearGame()','cta'): (g.auto?btn(timer?'暂停':'继续播放','pause()','cta'):shown?btn('下一小时 →','advance()','cta'):btn('暂不提醒','decide(false)')+btn('发出提醒','decide(true)','cta'))+btn('结束本轮','clearGame()');
 const total=rule=>g.log.reduce((s,x)=>s+cost(rule(x.a),x.a),0)
 return intro('四小时模拟值班','开发期　·　每小时至少 '+k+' 单算高负荷　·　误报 1 分，漏报 '+r+' 分，损失越低越好',controls)+
 `<div class="grid two"><section class="feature"><div class="row"><h2>${stamp(a)} – ${pad((a.h+1)%24)}:00</h2><span class="badge">${!game?'待开始':g.auto?'自动演示':'人工值班'}　${g.i+1} / 4</span></div>
 <div class="bar"><i style="width:${g.log.length*25}%"></i></div>
 <div class="row pad"><div><small>本小时预计</small><div class="metric">${num(a.n)}<small>单</small></div></div><div><small>高负荷概率</small><div class="metric accent">${pc(p)}</div></div></div>
 ${row('上一小时实际',a.last+' 单')}${row('90% 预测区间',a.lo+' – '+a.hi+' 单')}${row('概率提醒线',pc(cut().logit,0))}
 <p aria-live="polite" class="${shown?'warn':''}">${shown?'实际 '+a.y+' 单　·　'+g.log[g.i].result+'　·　损失 '+g.log[g.i].loss+' 分':g.auto?'自动按概率提醒线判断。':'作出决定后揭晓实际单量。'}</p>
 <div class="buttons pad">${action}</div>${riskNote()}</section>
 <section><div class="row"><h2>本轮记录</h2><b class="big">${score} 分损失</b></div>
 ${g.log.length?table(['小时','决定','实际','结果','损失'],g.log.map(x=>[clock(x.a),x.flag?'提醒':'静默',x.a.y,x.result,x.loss])):'<div class="note">从 8–9 月任选连续四个小时。每次判断后记一笔，结束时与三种预设策略比较。</div>'}
 ${g.done?'<h3 class="pad">相同四小时的损失对比</h3>'+row('固定概率线 50%',total(x=>prob(x)>=.5)+' 分')+row('7 月选定概率线',total(x=>prob(x)>=cut().logit)+' 分')+row('7 月选定单量线',total(x=>x.n>=cut().reg)+' 分')+'<p>短片段仅用于解释策略。请到策略模拟查看完整时期。</p>':fixed?'<p>回放中已锁定场景与导航。结束本轮后可切换页面。</p>':'<p>默认片段展示 50% 和 28% 两种提醒线的分歧。切换模式会重新计分。</p>'}</section></div>`
}
function score(list,limit,ratio,threshold,byCount=false){
 let fp=0,fn=0,tp=0
 for(let a of list){
 const flag=(byCount?a.n:a.p[limits.indexOf(limit)])>=threshold,high=a.y>=limit;
 if(flag&&high)tp++;else if(flag)fp++;else if(high)fn++
 }
 return {fp,fn,tp,alerts:tp+fp,loss:fp+ratio*fn,recall:tp/(tp+fn)}
}
function policyRows(){
 let c=cut(),list=trial?test:dev;
 return [['固定概率',.5,false],['7 月概率线',c.logit,false],['直接划线',k,true],['7 月单量线',c.reg,true],...trial?[]:[['手动概率线',slider/100,false]]].map(([name,t,b])=>({name,line:b?num(t)+' 单':pc(t,0),...score(list,k,r,t,b)}))
}
function results(){
 const s=policyRows(),max=Math.max(...s.map(x=>x.loss)),v=s.at(-1),diff=s[0].loss-v.loss;
 return `<div class="grid wide"><section><div class="row"><h2>综合损失 · 越低越好</h2><div class="split">${legend('误报损失','a')}${legend('漏报损失','alt')}</div></div>
 ${s.map(x=>`<div class="compare"><span>${x.name}</span><div><i style="width:${pc(x.fp/max,5)}"></i><i style="width:${pc(x.fn*r/max,5)}"></i></div><b>${x.loss}</b></div>`).join('')}
 <p>每次误报计 1 分，每次漏报计 ${r} 分。损失只在同一门槛与代价下比较。</p></section>
 <section><h2>${v.name} · ${v.line}</h2><div class="metric">${v.loss}<small>分损失</small></div>${row('与固定 50% 相比',diff===0?'持平':(diff>0?'减少 ':'增加 ')+Math.abs(diff)+' 分')}${row('召回率',pc(v.recall))}${row('提醒小时数',v.alerts)}${riskNote()}</section></div>
 <section><h2>逐项核对</h2>${table(['策略','提醒线','提醒','命中','误报','漏报','召回率','损失'],s.map(x=>[x.name,x.line,x.alerts,x.tp,x.fp,x.fn,pc(x.recall),x.loss]),s.length-1)}
 ${trial?'<details><summary>如果每种方法的提醒次数相同</summary><p>按全季得分事后排序，同分取较早的小时。该排名需要未来信息，不能直接用于实时提醒。</p>'+table(['排序依据','提醒预算','命中','漏报','损失'],D['04-budget'].filter(x=>x.limit===k&&x.ratio===r).map(x=>[labels[x.ranker],x.budget,x.hits,x.miss,x.loss]))+'</details>':''}</section>`
}
function setTrial(i){trial=i;draw()}
function slide(x){slider=+x;$('pct').textContent=x+'%';$('results').innerHTML=results()}
function strategy(){
 return intro('多少风险值得提醒？',trial?'独立测试　·　10–12 月　·　2,124 个完整小时　·　仅比较冻结策略':'开发复核　·　8–9 月　·　1,464 小时　·　可探索概率线',tabs(['开发模拟','独立测试'],trial,'setTrial'))+
 `<section class="row"><div class="filters">${cfg()}</div>${trial?'<small>7 月选定　·　概率线 '+pc(cut().logit,0)+'　/　单量线 '+num(cut().reg)+' 单</small>':`<div style="flex:1;min-width:180px;max-width:450px"><div class="row"><label for="slide">手动概率提醒线</label><b id="pct">${slider}%</b></div><input id="slide" type="range" min="1" max="99" value="${slider}" oninput="slide(this.value)"></div>${btn('恢复 7 月值','setCfg(k,r)')}`}</section>
 <div id="results">${results()}</div>${trial&&k===500?'<details><summary>查看四种漏报代价下的损失曲线</summary>'+img('04-cost','末季各策略的成本曲线')+'</details>':''}`
}
function go(i){if(game&&!game.done)return;if(game&&game.done&&page!==i)game=null;page=i;draw();window.scrollTo(0,0)}
function draw(){
 document.body.className=[0,4,5].includes(page)?'dark':'';
 $('nav').innerHTML=names.map((n,i)=>`<button ${i===page?'class="active" aria-current="page"':''} ${game&&!game.done?'disabled':''} onclick="go(${i})">${n}</button>`).join('')
 $('app').innerHTML=[overview,explore,cleaning,laboratory,replay,strategy][page]()
}
draw()

window.matchMedia('(max-width: 599px)').addEventListener('change',()=>{if(page<2)draw()})
