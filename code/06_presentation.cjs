const {chromium}=require('playwright'),assert=require('node:assert/strict'),{pathToFileURL}=require('url'),path=require('path'),fs=require('fs');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true});
 try{
 const p=await browser.newPage({offline:true,viewport:{width:1366,height:768}});
 p.setDefaultTimeout(4000);
 const errors=[];p.on('pageerror',e=>errors.push(String(e)));p.on('request',q=>{if(/^http/.test(q.url()))errors.push(q.url())});
 await p.goto(pathToFileURL(path.resolve('index.html')).href);
 const b=s=>p.getByRole('button',{name:s,exact:true});
 const read=()=>p.locator('main').innerText();
 const checks=[];
 for(const [width,height] of [[1366,768],[1024,768],[1280,720],[1920,1080]]){
  await p.setViewportSize({width,height});
  for(let i=0;i<6;i++){
   await p.locator('nav button').nth(i).click();
   const dim=await p.evaluate(()=>({wide:document.documentElement.scrollWidth-innerWidth,height:document.documentElement.scrollHeight,controlsBelow:[...document.querySelectorAll('main button,main select')].filter(x=>x.getBoundingClientRect().bottom>innerHeight).map(x=>x.ariaLabel||x.innerText)}));
   assert.ok(dim.wide<=1);
   checks.push({width,height,page:i+1,...dim});
  }
 }
 await b('运营总览').click();
 await p.getByLabel('历史日期').selectOption('2012-10-19');await p.getByLabel('整点').selectOption('17');
 assert.match(await read(),/1037/);assert.match(await read(),/907 – 1166/);
 await b('比较策略 →').click();assert.equal(await p.locator('#slide').count(),0);
 for(const k of [300,400,500,600]){
  await p.getByLabel('高负荷门槛').selectOption(String(k));
  for(const r of [1,2,5,10]){
   await p.getByLabel('漏报代价').selectOption(String(r))
   assert.doesNotMatch(await read(),/undefined|NaN|Infinity/);
   assert.equal(await p.locator('#slide').count(),0)
  }
 }
 await b('历史回放').click();
 await p.getByLabel('回放起点').selectOption('1460');
 await b('开始人工值班').click();
 for(let j=1;j<=4;j++){
   await b('暂不提醒').click();
   assert.equal(await p.locator('tbody tr').count(),j);
   if(j!==4)await b('下一小时 →').click()
 }
 await p.reload();assert.match(await read(),/484/);assert.deepEqual(errors,[]);
 const result={browser:browser.version(),errors,offline:true,scenarios:16,last_replay:true,layouts:checks};
 fs.writeFileSync('results/06-presentation.json',JSON.stringify(result,null,2));
 console.log('24 layouts, 16 scenarios, final replay slot and reload OK');
 console.log(checks.filter(x=>x.controlsBelow.length))
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
