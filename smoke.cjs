const {chromium}=require('playwright-core');
const {PNG}=require('pngjs');
(async()=>{
 const browser=await chromium.launch({...(process.env.CHROMIUM?{executablePath:process.env.CHROMIUM}:{channel:'chrome'}),args:['--enable-unsafe-swiftshader']});
 try{
  const page=await browser.newPage({viewport:{width:405,height:720},hasTouch:true});
  page.setDefaultTimeout(45000);
  const errors=[];
  page.on('pageerror',e=>{console.error(e);errors.push(String(e))});
  page.on('console',m=>{console.log(m.text().slice(0,240));if(m.text().includes('SCRIPT ERROR'))errors.push(m.text())});
  await page.goto('http://127.0.0.1:8127/');
  await page.waitForSelector('#load',{state:'hidden',timeout:60000});
  await page.screenshot({path:'playtest.png'});
  const tap=label=>page.getByRole('button',{name:label,exact:true}).first().tap();
  const pour=async(name,at,n)=>{
   await tap(name);
   await page.waitForSelector('#package:visible');
   await tap(name==='Water'?'Uncork':'Tear open');
   await page.getByRole('button',{name:'Wide flow'}).tap();
   // Touch input on the actual canvas. Reserve a few seconds for the physics queue.
   for(let j=0;j<n;j++){await page.touchscreen.tap(at[0]+(j%3-1)*13,at[1]);await page.waitForTimeout(90)}
   await page.waitForTimeout(3400);
  }
  await pour('Gravel',[201,427],6);
  await pour('Soil',[201,427],8);
  await tap('Daisy');
  await tap('Open seeds');
  await page.touchscreen.tap(201,427);
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[0].items.some(a=>a[0]==='Daisy'));
  await page.screenshot({path:'garden.png'});
  await page.tap('#vitals');
  await page.waitForSelector('#healthPanel[open]');
  if(!await page.getByText('Water oxygen',{exact:true}).isVisible())throw Error('Habitat diagnostics missing');
  await tap('Close health');
  await tap('Care');
  await tap('Inspect');
  await page.touchscreen.tap(201,427);
  await page.waitForSelector('#diagnosis:visible');
  await page.screenshot({path:'inspection.png'});
  await tap('View');
  await tap('Terrain');
  await pour('Water',[267,449],6);
  await tap('View');
  await page.waitForTimeout(350);
  const snap=PNG.sync.read(await page.screenshot({path:'water.png'}));
  let earth=0,water=0;
  for(let y=380;y<545;y++)for(let x=55;x<350;x++){
   const i=(y*405+x)*4;
   const r=snap.data[i],g=snap.data[i+1],b=snap.data[i+2];
   if(r>65&&r>g*1.12&&g>b*1.03)earth++;
   if(r<g*.8&&g>80&&b>75&&g>b*.73)water++;
  }
  console.log('earth/water pixels',earth,water);
  if(earth<500||water<300)throw Error('Expected visible terrain and water');
  await tap('Tools');
  await tap('Undo');
  await tap('Redo');
  await page.tap('#watch');
  await page.waitForSelector('#ui',{state:'hidden'});
  await page.touchscreen.tap(200,320);
  await page.waitForSelector('#ui',{state:'visible'});
  await page.tap('#shelf');
  const dataBefore=await page.evaluate(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')));
  const countCells=j=>j.layers.join('').replace(/\./g,'').length;
  if(countCells(dataBefore.jars[0])<300)throw Error('No persisted terrain');
  await page.getByText('Petal Spring').tap();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
  await page.reload();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
  const dataAfter=await page.evaluate(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')));
  if(countCells(dataAfter.jars[0])!==countCells(dataBefore.jars[0]))throw Error('Persisted material quantity changed');
  await page.tap('#shelf');
  const downloadPromise=page.waitForEvent('download');
  await tap('Export backup');
  const download=await downloadPromise;
  const path=await download.path();
  const exported=JSON.parse(require('fs').readFileSync(path,'utf8'));
  if(exported.version!==3||exported.slot!==1)throw Error('Invalid exported backup');
  page.once('dialog',d=>d.accept());
  const reloaded=page.waitForEvent('load');
  await page.locator('#backupfile').setInputFiles(path);
  await reloaded;
  await page.waitForSelector('#load',{state:'hidden',timeout:60000});
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
  // Load a deterministic habitat fixture via the normal save path, not a gameplay cheat.
  await page.evaluate(()=>{
   const d=JSON.parse(localStorage.getItem('tiny-terrariums-v3')),j=d.jars[1];
   for(let z=12;z<=36;z++)for(let x=12;x<=36;x++){
    const p=z*49+x,rr=Math.hypot(x-24,z-24);if(rr>12)continue;
    j.layers[p]=rr<9?'ccwwwwww':'ccdddddd';
   }
   j.items=[['Koi',1200,1],['Koi',1204,1],['Lily',1205+49*4,1],['Fern',1210,1],['Daisy',1200-49*10,1]];
   j.wet=65;j.health=100;j.stamp=Date.now()/1000;
   localStorage.setItem('tiny-terrariums-v3',JSON.stringify(d));
  });
  await page.reload();
  await page.waitForSelector('#load',{state:'hidden',timeout:60000});
  await page.waitForTimeout(2300);
  await page.screenshot({path:'wildlife.png'});
  await page.tap('#shelf');await tap('Field journal ›');
  if(!await page.getByText('Koi',{exact:true}).isVisible())throw Error('Expected wildlife discovery');
  await tap('Close journal');
  if(errors.length)throw Error(errors.join('\n'));
  console.log('PASS: empty jar, packaging, mobile pouring, terrain, water, undo, redo, ambient, save');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
