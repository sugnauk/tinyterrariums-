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
   if(await page.locator('#opener').isVisible())await page.locator('#opener').tap();
   await page.getByRole('button',{name:'Wide flow'}).tap();
   // Touch input on the actual canvas. Reserve a few seconds for the physics queue.
   for(let j=0;j<n;j++){await page.touchscreen.tap(at[0]+(j%3-1)*13,at[1]);await page.waitForTimeout(90)}
   await page.waitForTimeout(3400);
  }
  const read=()=>page.evaluate(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')));
  // Select an actual valid column from the game's saved terrain, then touch its projected position.
  const groundPoint=async(plant=true)=>{
   const d=await read(),j=d.jars[d.slot],candidates=[]
   for(let p=0;p<2401;p++){
    const s=j.layers[p],x=(p%49-24)*.12,z=(Math.floor(p/49)-24)*.12
    if(plant && !(s.length>1&&/[dmor][dmo]$/.test(s)))continue
    if(plant&&j.items.some(a=>a[1]===p))continue
    if(Math.hypot(x,z)>1.8)continue
    candidates.push([p,x,z,s.length])
   }
   candidates.sort((a,b)=>Math.hypot(a[1],a[2])-Math.hypot(b[1],b[2]))
   if(!candidates.length)throw Error('No suitable substrate for seed')
   const [p,x,z,h]=candidates[0],angle=.28,pitch=.66,scale=720/12.8,y=.18+h*.082
   return [202.5+(Math.cos(angle)*x-Math.sin(angle)*z)*scale,360-(-Math.sin(pitch)*Math.sin(angle)*x+Math.cos(pitch)*(y-2.1)-Math.sin(pitch)*Math.cos(angle)*z)*scale]
  }
  await pour('Gravel',[201,427],8);
  await pour('Soil',[201,427],12);
  await tap('Pebbles');
  for(const xy of [[250,448],[246,470],[225,455],[189,470],[168,451]]){
   if((await read()).jars[0].layers.some(s=>/[1-8]/.test(s)))break;
   await page.touchscreen.tap(...xy);await page.waitForTimeout(700)
  }
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[0].layers.some(s=>/[1-8]/.test(s)),{},{timeout:12000});
  await tap('Daisy');
  await tap('Open seeds');
  for(let k=0;k<5;k++){
   if((await read()).jars[0].items.some(a=>a[0]==='Daisy'))break
   const p=await groundPoint();
   await page.touchscreen.tap(p[0]+(k%3-1)*5,p[1]+Math.floor(k/3)*5);
   await page.waitForTimeout(400);
  }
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
  await tap('Start');
  await tap('Mist');
  await tap('Nature');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).completed,{},{timeout:150000});
  await page.tap('#shelf');
  await tap('Exhibit ›');
  await page.locator('#jarName').fill('Little Meadow');
  await page.screenshot({path:'goals.png'});
  await tap('Place on windowsill');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[0].exhibited);
  await page.tap('#shelf');
  await page.screenshot({path:'shelf.png'});
  await page.getByText('Still Water',{exact:true}).tap();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Still Water');
  const stockBefore=(await read()).stock.Moss;
  await page.tap('#shelf');await tap('Shop');
  await tap('Buy Moss');
  await page.waitForFunction(v=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).stock.Moss===v+1,stockBefore);
  await page.screenshot({path:'shop.png'});await tap('Close shop');
  await tap('Terrain');
  await pour('Gravel',[201,427],5);
  await pour('Soil',[201,427],6);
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
  if(earth<300||water<200)throw Error('Expected visible terrain and water');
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
  await page.getByText('Little Meadow',{exact:true}).tap();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Little Meadow');
  await page.tap('#shelf');await page.getByText('Still Water',{exact:true}).tap();
  await page.reload();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Still Water');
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
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Still Water');
  // Install fixtures at document initialization. Writing storage before navigation races the outgoing game's autosave.
  await page.addInitScript(()=>{const f=sessionStorage.getItem('terrarium-test-fixture');if(f){localStorage.setItem('tiny-terrariums-v3',f);sessionStorage.removeItem('terrarium-test-fixture')}});
  // Load a deterministic habitat fixture via the normal save path, not a gameplay cheat.
  await page.evaluate(()=>{
   const d=JSON.parse(localStorage.getItem('tiny-terrariums-v3')),j=d.jars[1];
   for(let z=12;z<=36;z++)for(let x=12;x<=36;x++){
    const p=z*49+x,rr=Math.hypot(x-24,z-24);if(rr>12)continue;
    j.layers[p]=rr<9?'ccwwwwww':'ccdddddd';
   }
   j.items=[['Koi',1200,1],['Koi',1204,1],['Lily',1205+49*4,1],['Fern',1210,1],['Daisy',1200-49*10,1]];
   j.wet=65;j.health=100;j.stamp=Date.now()/1000;
   sessionStorage.setItem('terrarium-test-fixture',JSON.stringify(d));
  });
  await page.reload();
  await page.waitForSelector('#load',{state:'hidden',timeout:60000});
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[1].items.some(a=>a[0]==='Koi'));
  await page.waitForTimeout(2300);
  await page.screenshot({path:'wildlife.png'});
  await page.tap('#shelf');await tap('Field journal ›');
  if(!await page.getByText('Koi',{exact:true}).isVisible())throw Error('Expected wildlife discovery');
  await tap('Close journal');
  // Architecture fixture: build on an actual dry plateau, with other mature plants at its perimeter.
  await page.evaluate(()=>{
   const d=JSON.parse(localStorage.getItem('tiny-terrariums-v3')),j=d.jars[1];
   d.tier=4;d.stock.Cabin=2;d.stock.Daisy=(d.stock.Daisy||0)+1;d.seed_lots={Daisy:[{variant:4,size:1.1,pace:1.05,moisture:3,temperature:-1,generation:2}]};
   j.layers=Array.from({length:2401},(_,p)=>Math.hypot(p%49-24,Math.floor(p/49)-24)<19?'ccdddd':'');
   j.items=[['Willow',1200-49*12-8,1,{health:100,gene:{variant:3,size:1,pace:1,moisture:0,temperature:0,generation:1}}],['Bracken',1200+49*10-8,1],['Clover',1200-49*10+9,1],['Poppy',1200+49*10+8,1]];
   j.exhibited=true;j.health=100;j.wet=60;j.visitors={progress:{Ladybird:899},eligible:{},history:{},active:{}};
   j.stamp=Date.now()/1000;
   sessionStorage.setItem('terrarium-test-fixture',JSON.stringify(d));
  });
  await page.reload();await page.waitForSelector('#load',{state:'hidden',timeout:60000});
  await tap('Collection');
  await tap('Trees');
  if(!await page.getByRole('button',{name:'Bonsai',exact:true}).isVisible())throw Error('Expanded tree catalogue unavailable');
  await page.locator('#collectionSearch').fill('quartz');
  if(!await page.getByRole('button',{name:'Rose quartz',exact:true}).isVisible())throw Error('Cross-category search unavailable');
  await page.locator('#collectionSearch').fill('');
  await page.screenshot({path:'collection.png'});
  await tap('Plants');await tap('Daisy');
  await page.waitForSelector('#seedSource:visible');
  await tap('Choose seed source');
  await page.waitForFunction(()=>document.querySelector('#seedSource').textContent.includes('Amethyst Daisy'));
  await tap('Collection');await tap('Homes');await tap('Cabin');
  await page.touchscreen.tap(202,432);
  await page.waitForSelector('#buildPanel:visible');
  await tap('Rotate');
  await page.screenshot({path:'crane.png'});
  await tap('Lower');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[1].items.some(a=>a[0]==='Cabin'));
  await page.waitForTimeout(2200);await tap('View');
  await page.screenshot({path:'architecture.png'});
  await page.tap('#shelf');await tap('Field journal ›');
  if(!await page.getByText('Silver Willow',{exact:true}).isVisible())throw Error('Rare plant discovery absent');
  await page.waitForFunction(()=>document.querySelector('#visitorActive').textContent.includes('Currently visiting: Ladybird')&&!document.querySelector('#visitorActive').hidden);
  if(!await page.getByText('Ladybird visitor',{exact:true}).isVisible())throw Error('Habitat visitor journal absent');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[1].visitors?.active?.item?.[0]==='Ladybird');
  const visitSave=await read();
  if(visitSave.jars[1].items.some(a=>a[0]==='Ladybird'))throw Error('Visitor entered permanent inventory');
  await page.screenshot({path:'visitors.png'});
  await tap('Close journal');
  await page.tap('#sky');
  await page.waitForSelector('#climatePanel[open]');
  await tap('Winter');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[1].climate.profile===3);
  await tap('Warmer');
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).jars[1].climate.target===-1);
  await page.screenshot({path:'incubator.png'});
  await tap('Close incubator');
  await page.tap('#shelf');await page.getByText('Little Meadow',{exact:true}).tap();
  await page.waitForFunction(()=>document.querySelector('h1').textContent==='Little Meadow');
  await page.tap('#shelf');page.once('dialog',d=>d.accept());
  await page.locator('#sellJar').tap();
  await page.waitForFunction(()=>JSON.parse(localStorage.getItem('tiny-terrariums-v3')).archive.length===1);
  await page.tap('#shelf');await tap('Archive');
  await page.waitForSelector('#archivePanel[open]');
  if(!await page.locator('#archiveList').getByText('Little Meadow',{exact:true}).isVisible())throw Error('Sold jar archive missing');
  const ad=await read();if(!ad.archive[0].photo||!ad.jars[0].vacant)throw Error('Missing archive photograph or sale did not clear');
  await page.screenshot({path:'archive.png'});await tap('Close archive');
  if(errors.length)throw Error(errors.join('\n'));
  console.log('PASS: gated starter, actual seed placement, diagnostics, tutorial, exhibition, next jar, water, undo/redo, ambient, save, wildlife journal, expanded catalogue, architecture, climate, habitat visitors, sale archive');
 }catch(e){try{const pages=browser.contexts()[0].pages();await pages[0].screenshot({path:'failure.png'});console.error('last HUD',await pages[0].locator('#hint').textContent(),await pages[0].locator('#progress').textContent());}catch{}throw e}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
