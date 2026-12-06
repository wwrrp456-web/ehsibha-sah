// يصوّر كل جوال في المعرض إلى design/screens/png/ واللوحة إلى design/screens/board.png
// التشغيل: node design/screens/src/shoot.js
const {chromium} = require('playwright');
const path = require('path'); const fs = require('fs');
const DIR = path.resolve(__dirname, '..');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({viewport:{width:1720, height:1200}, deviceScaleFactor:Number(process.env.DSF||3)});
  p.on('pageerror', e => console.error('PAGEERR', e.message));
  await p.goto('file://' + path.join(DIR, 'screens.html'));
  await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(800);
  await p.addStyleTag({content:'*{animation:none!important;transition:none!important}.confetti span{opacity:1}'});
  fs.mkdirSync(path.join(DIR, 'png'), {recursive:true});
  const only = process.env.ONLY;
  const keys = await p.$$eval('.sec .ph[data-key]', els => els.map(e => [e.dataset.key, e.dataset.long]));
  for (const [k, long] of keys){
    if (only && !k.includes(only)) continue;
    const el = await p.$(`.ph[data-key="${k}"]`);
    await el.screenshot({path: path.join(DIR, 'png', `${k}.png`)});
    if (long === '1'){
      await el.evaluate(e => { e.classList.add('full'); });
      await el.screenshot({path: path.join(DIR, 'png', `${k}-full.png`)});
      await el.evaluate(e => e.classList.remove('full'));
    }
  }
  if (!only){
    await p.setViewportSize({width:1720, height:1200});
    const ov = await p.$('#overview');
    const p2 = await b.newPage({viewport:{width:1720, height:1200}, deviceScaleFactor:2});
    await p2.goto('file://' + path.join(DIR, 'screens.html')); await p2.evaluate(() => document.fonts.ready); await p2.waitForTimeout(800);
    await p2.addStyleTag({content:'*{animation:none!important;transition:none!important}'});
    await (await p2.$('#overview')).screenshot({path: path.join(DIR, 'board.png')});
  }
  await b.close();
})();
