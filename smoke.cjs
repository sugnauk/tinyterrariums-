const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader']});
  try {
    const page = await browser.newPage({viewport:{width:405,height:720},hasTouch:true});
    page.on('pageerror', e=>console.error(e));
    page.on('console', m=>console.log(m.text().slice(0,250)));
    await page.goto('http://127.0.0.1:8127/');
    await page.waitForSelector('#load',{state:'hidden',timeout:45000});
    await page.waitForTimeout(1600);
    const {PNG}=require('pngjs');
    const shot=await page.locator('canvas').screenshot({path:'playtest.png'});
    const {data,width,height}=PNG.sync.read(shot);
    let orange=0,pond=0;
    for(let y=Math.floor(height*.32);y<height*.76;y++){
      for(let x=Math.floor(width*.15);x<width*.85;x++){
        const k=(y*width+x)*4;
        if(data[k]>170 && data[k+1]<165 && data[k+2]<100)orange++;
        if(y>height*.62 && data[k+1]>110 && data[k]<110 && data[k+2]>120)pond++;
      }
    }
    console.log('Maple and pond pixel counts',orange,pond);
    if(orange<100 || pond<100)throw Error('Missing maple or pond in game frame');
    await page.tap('#shelf');
    await page.getByText('Petal Spring').tap();
    await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
    await page.getByText('Soil',{exact:true}).tap();
    await page.waitForSelector('nav .active:text("Soil")');
    await page.touchscreen.tap(204,498);
    await page.waitForTimeout(1200);
    await page.tap('#watch');
    await page.waitForSelector('#ui',{state:'hidden'});
    await page.touchscreen.tap(200,320);
    await page.waitForSelector('#ui',{state:'visible'});
    await page.reload();
    await page.waitForFunction(()=>document.querySelector('h1').textContent==='Petal Spring');
    console.log('PASS: startup, jar selection, tool, ambient mode, touch, persistence');
  } finally { await browser.close(); }
})().catch(e=>{console.error(e);process.exitCode=1});
