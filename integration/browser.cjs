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
    // Present both independent sessions inside /dashboard and verify their shared order.
    const desk='http://127.0.0.1:8138/dashboard';
    await owner.goto(desk);
    await owner.locator('#login [data-open-reader]').click();
    const embedded=owner.frameLocator('#readerMount iframe');
    await embedded.locator('#account').waitFor();
    await owner.locator('#backToDesk').click();
    await owner.locator('#showcaseOwner').click();
    await owner.locator('#openReader').click();
    const borrower=embedded;
    await borrower.locator('#dismiss').click();
    await borrower.locator('#account').click();
    await borrower.locator('#demoReader').click();
    await borrower.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    await borrower.locator('#modal').waitFor({state:'hidden'});
    await borrower.locator('#search').fill('رِوايات');
    assert.equal(await borrower.locator('#search').inputValue(),'رِوايات');
    await borrower.locator('#summary').filter({hasText:'5 كتب'}).waitFor();
    assert.equal(await borrower.locator('[data-book]').count(),5);
    const names=await borrower.locator('[data-book]').evaluateAll(els=>els.map(e=>e.getAttribute('aria-label')));
    await borrower.locator('#search').fill('Novels');
    assert.deepEqual(await borrower.locator('[data-book]').evaluateAll(els=>els.map(e=>e.getAttribute('aria-label'))),names);
    await borrower.locator('#add').click();
    await borrower.locator('#count').filter({hasText:'1'}).waitFor();
    await borrower.locator('#bag').click();
    await borrower.locator('#review').click();
    await borrower.locator('textarea').fill('Demo address');
    await borrower.locator('#confirm').click();
    await borrower.locator('#track').click();
    const row=borrower.locator('#list summary').first();
    await row.waitFor();
    const number=(await row.innerText()).match(/#\d+/)[0];
    assert.match(await row.innerText(),/بانتظار التحضير/);
    await borrower.locator('#close').click();
    await owner.locator('#backToDesk').click();
    assert.equal(owner.url(),desk);
    await owner.locator('tr').filter({hasText:number}).waitFor();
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
    await owner.locator('#openReader').click();
    await borrower.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    await borrower.locator('#orders').click();
    await borrower.locator('#list summary').filter({hasText:number}).filter({hasText:'قيد التحضير'}).waitFor();
    assert.equal(await borrower.locator('#advance').count(),0);
    await borrower.locator('#close').click();
    await owner.locator('#backToDesk').click();
    await owner.locator('#readerMount iframe').waitFor({state:'detached'});
    await owner.locator('#refreshData:enabled').waitFor();
    // Disconnect before refreshing. Recover without signing in again.
    await context.setOffline(true);
    try{
      await owner.locator('#refreshData').click();
      await owner.locator('#notice.error').waitFor();
    }finally{await context.setOffline(false);}
    await owner.locator('#refreshData').click();
    await owner.locator('#notice').waitFor({state:'hidden'});
    await owner.locator('tr').filter({hasText:number}).locator('.tag.preparing').waitFor();
    // Only the borrower can confirm their sent order on the dedicated endpoint.
    await owner.locator('tr').filter({hasText:number}).locator('button').click();
    await owner.locator('#advance').click();
    await owner.locator('#modal').waitFor({state:'hidden'});
    await owner.locator('#openReader').click();
    await borrower.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    await borrower.locator('#orders').click();
    await borrower.locator('#list summary').filter({hasText:number}).click();
    owner.once('dialog',d=>d.accept());
    await borrower.locator('#receipt'+number.slice(1)).click();
    await borrower.locator('#list summary').filter({hasText:number}).filter({hasText:'مستلم'}).waitFor();
    await borrower.locator('#close').click();
    await borrower.locator('#account').click();
    await borrower.locator('#myWork').click();
    const account=(await borrower.locator('#staffID').innerText()).match(/#(\d+)/)[1];
    await owner.locator('#backToDesk').click();
    await owner.locator('#assistant').click();
    await owner.locator('#prompt0').click();
    await owner.locator('#answers .teamCard').first().waitFor();
    assert.equal(await owner.locator('#answers .teamCard').count(),5);
    await owner.locator('#close').click();
    await owner.locator('#manageTeam').click();
    await owner.locator('#newMember').click();
    await owner.locator('#body [name=account]').fill(account);
    await owner.locator('#body [name=stock]').check();
    owner.once('dialog',d=>d.accept());
    await owner.locator('#body form button').filter({hasText:'حفظ الصلاحيات'}).click();
    await owner.locator('#body .teamCard strong').filter({hasText:'#'+account}).waitFor();
    await owner.locator('#close').click();
    await owner.locator('#openReader').click();
    await borrower.locator('#account').filter({hasText:'Smoke reader'}).click();
    await borrower.locator('#myWork').click();
    await borrower.locator('#body button[id^=stock]').waitFor();
    assert.equal(await borrower.locator('#body button[id^=orders]').count(),0);
    await borrower.locator('#body button[id^=ask]').click();
    await borrower.locator('#prompt0').click();
    await borrower.locator('#answers .teamCard').first().waitFor();
    assert.equal(await borrower.locator('#answers .teamCard').count(),1);
    await owner.locator('#backToDesk').click();
    await owner.locator('#manageTeam').click();
    owner.once('dialog',d=>d.accept());
    await owner.locator('#body button[id^=remove]').click();
    await owner.locator('#body .teamCard').waitFor({state:'detached'});
    await owner.locator('#close').click();
    console.log('Verified receipt, staff access, assistant scope and revocation.');
    await owner.locator('#ownerAccount').click();
    await owner.locator('#modal select[name="tone"]').selectOption('night');
    await owner.locator('#modal form button').filter({hasText:'حفظ التغييرات'}).click();
    await owner.locator('html[data-desk-tone=night]').waitFor({state:'attached'});
    await owner.locator('#user').waitFor();
    await reader.goto('http://127.0.0.1:8138/');
    await reader.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    await reader.locator('#locale').click();
    await reader.getByRole('button',{name:'My loans'}).waitFor();
    await reader.locator('#account').filter({hasText:'Smoke reader'}).waitFor();
    assert.equal(await reader.locator('html').getAttribute('dir'),'ltr');
    await owner.reload();
    await owner.getByRole('button',{name:'Open borrower view'}).waitFor();
    await owner.locator('#openReader').click();
    await owner.getByRole('button',{name:'Back to dashboard'}).waitFor();
    await borrower.getByRole('button',{name:'My loans'}).waitFor();
    await owner.locator('#backToDesk').click();
    assert.equal(owner.url(),desk);
    assert.deepEqual(errors,[]);
    console.log('Verified single-tab dashboard in Arabic and English, Flutter order, cart, archive, reconnect, saved theme, session and LTR in Chrome.');
  }finally{await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
