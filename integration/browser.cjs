// Isolated laptop smoke test. Never submits to a real library.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROME_BIN});
  try {
    const context=await browser.newContext({viewport:{width:1366,height:768}});
    const reader=await context.newPage(), owner=await context.newPage();
    const errors=[];
    for(const page of [reader,owner]){
      page.setDefaultTimeout(9000);
      page.on('pageerror',e=>{errors.push(e.message);console.error(e.message);});
    }
    await reader.goto('http://127.0.0.1:8138/');
    await reader.locator('#dismiss').click();
    await reader.locator('#account').click();
    await reader.locator('#demoReader').click();
    await reader.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    await reader.locator('#modal').waitFor({state:'hidden'});
    await reader.locator('#search').fill('رِوايات');
    assert.equal(await reader.locator('#search').inputValue(),'رِوايات');
    await reader.locator('#summary').filter({hasText:'5 كتب'}).waitFor();
    assert.equal(await reader.locator('[data-book]').count(),5);
    const names=await reader.locator('[data-book]').evaluateAll(els=>els.map(e=>e.getAttribute('aria-label')));
    await reader.locator('#search').fill('Novels');
    assert.deepEqual(await reader.locator('[data-book]').evaluateAll(els=>els.map(e=>e.getAttribute('aria-label'))),names);
    await reader.locator('#add').click();
    await reader.locator('#count').filter({hasText:'1'}).waitFor();
    await reader.locator('#bag').click();
    await reader.locator('#review').click();
    await reader.locator('textarea').fill('Demo address');
    await reader.locator('#confirm').click();
    await reader.locator('#track').click();
    const row=reader.locator('#list summary').first();
    await row.waitFor();
    const number=(await row.innerText()).match(/#\d+/)[0];
    assert.match(await row.innerText(),/بانتظار التحضير/);
    await reader.locator('#close').click();
    await owner.goto('http://127.0.0.1:8138/dashboard');
    await owner.locator('#showcaseOwner').click();
    // The prior Flutter test writes its order ID in this job's private temp directory.
    if(process.env.RUNNER_TEMP){
      const path=require('node:path').join(process.env.RUNNER_TEMP,'waraq-loan-id');
      const id=require('node:fs').readFileSync(path,'utf8').trim();
      assert.match(id,/^\d+$/);
      const fromFlutter=owner.locator('tr').filter({has:owner.getByText('#'+id,{exact:true})});
      await fromFlutter.locator('.tag.received').waitFor();
      await fromFlutter.getByText('مدفوع',{exact:true}).waitFor();
      assert.notEqual('#'+id,number);
    }
    await owner.locator('tr').filter({hasText:number}).locator('button').click();
    await owner.locator('#advance').click();
    await owner.locator('#modal').waitFor({state:'hidden'});
    await reader.locator('#orders').click();
    await reader.locator('#list summary').filter({hasText:number}).filter({hasText:'قيد التحضير'}).waitFor();
    await reader.locator('#close').click();
    // Disconnect before refreshing. Recover without signing in again.
    await context.setOffline(true);
    try{
      await owner.locator('#refreshData').click();
      await owner.locator('#notice.error').waitFor();
    }finally{await context.setOffline(false);}
    await owner.locator('#refreshData').click();
    await owner.locator('#notice').waitFor({state:'hidden'});
    await owner.locator('tr').filter({hasText:number}).locator('.tag.preparing').waitFor();
    await owner.locator('#ownerAccount').click();
    await owner.locator('#modal select[name="tone"]').selectOption('night');
    await owner.locator('#modal form button').filter({hasText:'حفظ التغييرات'}).click();
    await owner.locator('html[data-desk-tone=night]').waitFor({state:'attached'});
    await owner.locator('#user').waitFor();
    await reader.locator('#locale').click();
    await reader.getByRole('button',{name:'My loans'}).waitFor();
    await reader.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    assert.equal(await reader.locator('html').getAttribute('dir'),'ltr');
    assert.deepEqual(errors,[]);
    console.log('Verified Flutter order in dashboard, cart, archive, reconnect, saved theme, session and LTR in Chrome.');
  }finally{await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
