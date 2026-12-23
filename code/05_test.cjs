const {chromium}=require('playwright'),assert=require('node:assert/strict'),fs=require('fs'),{pathToFileURL}=require('url'),path=require('path');
(async()=>{
const browser=await chromium.launch({channel:'chrome',headless:true});
try{
const p=await browser.newPage({viewport:{width:1366,height:830},offline:true});
p.setDefaultTimeout(4000);
let errors=[];p.on('pageerror',e=>errors.push(String(e)));p.on('request',req=>{if(req.url().startsWith('http'))errors.push(req.url())})
await p.goto(pathToFileURL(path.resolve('index.html')).href);
const click=async s=>p.getByRole('button',{name:s,exact:true}).click(),txt=()=>p.locator('main').innerText();
const snap=async name=>{if(process.env.SHOTS)await p.screenshot({path:path.join(process.env.SHOTS,name+'.png'),fullPage:true})}
const nav=async i=>p.locator('nav button').nth(i).click();
await snap('home');
assert.match(await txt(),/484/);
await click('查看回退案例');assert.match(await txt(),/未提供/);await click('返回示例');
await nav(1);await p.getByLabel('日期类型').selectOption('0');await p.getByLabel('小时',{exact:true}).selectOption('13');assert.match(await txt(),/344/);await snap('explore');
for(const b of ['日历热图','偏差延续'])await click(b);
await nav(2);for(const b of ['时间缺口','异常记录','特征追溯','审计台账'])await click(b);
await nav(3);await snap('lab');
for(const phase of ['开发复核','独立测试']){
 await click(phase)
 for(const b of ['单量回归','高负荷分类','参数与诊断','预测区间']){
 await click(b);if(b==='参数与诊断')for(let key of ['linear','poisson','nb','logit','probit'])await p.getByLabel('选择模型').selectOption(key)
 }
}
await nav(4);await click('开始人工值班');assert.equal(await p.locator('nav button:disabled').count(),6)
assert.doesNotMatch(await txt(),/437/);
for(const [i,s] of ['暂不提醒','暂不提醒','发出提醒','发出提醒'].entries()){
 await click(s);if(i<3)await click('下一小时 →')
}
assert.match(await txt(),/0 分损失/);await snap('replay');await click('重新选择');await click('自动演示');await click('暂停');await click('继续播放')
await p.getByText('相同四小时的损失对比').waitFor({timeout:24000})
assert.match(await txt(),/1 分损失/);await click('重新选择');await click('开始人工值班');await click('结束本轮')
await nav(5);await p.locator('#slide').fill('50');assert.match(await txt(),/持平/);
await click('独立测试');assert.equal(await p.locator('#slide').count(),0);assert.match(await txt(),/107/);await snap('strategy')
const csv=f=>{const [h,...lines]=fs.readFileSync('results/'+f+'.csv','utf8').replaceAll('"','').trim().split(/\r?\n/);return lines.map(l=>Object.fromEntries(l.split(',').map((v,i)=>[h.split(',')[i],isNaN(+v)?v:+v])))};
const count=await p.evaluate(({ref,pol})=>{
 let n=0;
 for(const row of ref)for(const ratio of ratios){
  let a=score(dev,row.k,ratio,row.g/100)
  if(a.fp!==row.fp||a.fn!==row.fn||a.loss!==row.fp+ratio*row.fn)throw Error(JSON.stringify(row));n++
 }
 for(const b of pol){
  k=b.limit;r=b.ratio;
  let x=policyRows()[['fixed_prob','tuned_prob','direct','tuned_count'].indexOf(b.method)]
  for(const m of ['fp','fn','loss','alerts'])if(x[m]!==b[m])throw Error(JSON.stringify(b))
  n++
 }
 k=500;r=5;return n
},{ref:csv('05-reference'),pol:csv('04-policy').filter(x=>x.group==='main')})
console.log('verified',count)
for(const width of [1280,820,390]){
 await p.setViewportSize({width,height:850})
 for(let i=0;i<6;i++){
  await nav(i)
  const diff=await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth)
  assert.ok(diff<=1,'Overflow '+width+' '+i+' '+diff)
  if(width===390&&i===0){await snap('mobile');assert.ok(await p.evaluate(()=>document.querySelector('.chart').getBoundingClientRect().right<innerWidth))}
  if(width===1280&&i===2)await snap('audit')
 }
}
assert.deepEqual(errors,[]);console.log('Browser checks passed')
}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
