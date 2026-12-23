let plusMode=0,plusModel='cycle'
function plusLab(){
 const v=plusMode?2208:4337,all=plusData.summary.filter(x=>x.n===v),m=all.find(x=>x.model===plusModel),b=all.find(x=>x.model==='ratio'),nb=all.find(x=>x.model==='nb')
 const keys=['ratio','nb','blend','trend','cycle','weather'],L=['比例延续','负二项','线性组合','加入近期趋势','加入周期偏差','再加历史天气']
 const title=intro('逐月回测：增加哪些信息有用？','2012 年历史开发数据 · 每月初重训 · 不改变末季独立测试',tabs(['1–6 月筛选','7–9 月复核'],plusMode,'switchPlus'),'模型实验室　/　追加实验')
 const sub=plusData.monthly.filter(x=>plusMode?x.month>='2012-07':x.month<'2012-07')
 return title+'<div class="row">'+select('对照方案',keys,plusModel,'plusModel=this.value;draw()',x=>L[keys.indexOf(x)])+btn('返回五模型比较','setLab(0)')+'</div><div class="grid">'+card('平均绝对误差',num(m.mae,2),'单',v+' 个完整小时')+card('均方根误差',num(m.rmse,2),'单','较重地惩罚大误差')+card('相对比例规则的误差降幅',pc(1-m.mae/b.mae,2),'','相对负二项少错 '+num(nb.mae-m.mae,3)+' 单 / 小时')+'</div><div class="grid two"><section><h2>逐步加变量 · 误差越低越好</h2>'+table(['方案','MAE','RMSE'],keys.map((x,i)=>{let t=all.find(a=>a.model===x);return [L[i],num(t.mae,3),num(t.rmse,2)]}),keys.indexOf(plusModel))+'</section><section><h2>分月 MAE · 单 / 小时</h2>'+table(['月份','比例延续','负二项','所选方案'],sub.map(a=>[a.month,num(a.ratio,2),num(a.nb,2),num(a[plusModel],2)]))+'<p>正值表示平均少错，负值表示所选方案误差更大。各月仅使用此前记录拟合。</p></section></div><section><h2>为什么保留周期修正作为候选？</h2><p>上半年筛选时周期版 MAE 最低。7–9 月比比例延续少错 1.83 单，但比负二项只少错 0.07 单，七天块区间为 −0.54 至 0.70 单。9 月负二项反而更准。</p><p>天气版只使用已结束小时的天气，第三季度表现最好。该期已用于复核，不能据此重新选型再宣称独立验证成功。正式值班与预警仍用冻结模型。</p></section>'
}
function switchPlus(i){plusMode=i;draw()}
