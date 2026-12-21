const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader']});
  try {
    const page = await browser.newPage({viewport:{width:405,height:720},hasTouch:true});
    page.on('pageerror', e=>console.error(e));
    page.on('console', m=>console.log(m.text().slice(0,250)));
    await page.goto('http://127.0.0.1:8127/');
    await page.waitForSelector('#load',{state:'hidden',timeout:45000});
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
