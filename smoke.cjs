const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader']});
  try {
    const page = await browser.newPage({viewport:{width:405,height:720},hasTouch:true});
    const errors=[]; page.setDefaultTimeout(16000);
    page.on('pageerror', e=>{console.error(e); errors.push(String(e))});
    page.on('console', m=>{console.log(m.text().slice(0,250));if(m.text().includes('SCRIPT ERROR'))errors.push(m.text())});
    await page.goto('http://127.0.0.1:8127/');
    await page.waitForSelector('#load',{state:'hidden',timeout:45000});
    const {PNG}=require('pngjs');
    const frame=async name=>PNG.sync.read(await page.screenshot({path:name+'.png'}));
    const empty=await frame('playtest');
    const tap=label=>page.getByRole('button',{name:label,exact:true}).first().tap();
    await tap('Add soil');
    await tap('Daisy');
    console.log(await page.locator("nav").innerHTML());
    await page.waitForSelector('nav .active[aria-label="Daisy"]');
    await page.touchscreen.tap(203,450);
    await page.waitForSelector('#progress:visible');
    await tap('Sunbeam');
    await page.waitForFunction(()=>document.getElementById('progress').textContent.includes('Boost'));
    await tap('Collection');
    await tap('Homes');
    await page.waitForFunction(()=>document.querySelectorAll('#grid button').length===8);
    await tap('Cabin');
    await page.touchscreen.tap(253,427);
    await page.waitForTimeout(750);
    await tap('View');
    await page.waitForTimeout(800);
    const planted=await frame('garden');
    let changed=0;
    for(let y=360;y<530;y++)for(let x=75;x<330;x++){
      const i=4*(y*405+x);
      if(Math.abs(empty.data[i]-planted.data[i])>22)changed++;
    }
    console.log('Garden pixels changed',changed);
    if(changed<1500)throw Error('Garden did not render');
    await page.tap('#shelf');
    await page.getByText('Petal Spring').tap();
    await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
    await tap('Soil');
    await page.waitForSelector('nav .active[aria-label="Soil"]');
    await page.touchscreen.tap(204,450);
    await page.waitForTimeout(1200);
    await page.tap('#watch');
    await page.waitForSelector('#ui',{state:'hidden'});
    await page.touchscreen.tap(200,320);
    await page.waitForSelector('#ui',{state:'visible'});
    await page.reload();
    await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
    if(errors.length)throw Error(errors.join('\n'));
    console.log('PASS: empty jar, daisy, boost, catalogue, rendering, touch, persistence');
  } finally { await browser.close(); }
})().catch(e=>{console.error(e);process.exitCode=1});
