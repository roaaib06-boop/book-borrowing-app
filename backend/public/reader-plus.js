'use strict';
const historyKey=()=>'history-'+(user?.id||'guest');
const historyAllowed=()=>user?.preferences?.history!==false;
const booksOn=(ids)=>[...new Set(ids)].map(byId).filter(Boolean);
const strip=books=>'<div class="strip">'+(books.map(b=>'<button class="light" data-open="'+b.id+'"><b>'+E(b.title)+'</b><small>'+E(b.author)+'</small></button>').join('')||empty)+'</div>';
function links(){
  for(const b of document.querySelectorAll('[data-open]'))b.onclick=()=>openBook(Number(b.dataset.open));
}
function recordView(id){
  if(user&&historyAllowed())api('reading/'+id,'PUT',{viewed:true}).catch(()=>{});
}
function openBook(id){
  const b=byId(id);
  if(!b)return issue(Error('هذا الكتاب غير متاح.'));
  dialog.close();Object.assign(filters,{availability:'all',min:'',max:''});
  $('#search').value='';state.favorite=false;state.genre=state.turn=0;
  state.page=Math.max(0,Math.floor(matches().findIndex(x=>x.id===id)/pageSize()));
  state.active=id;render();recordView(id);$('#flip')?.focus({preventScroll:true});
  if(innerWidth<=945)detail.scrollIntoView({block:'nearest'});
}
function suggestions(){
  const terms=new Set([...(historyAllowed()?prefs(historyKey()):[]),...state.categories.flatMap(c=>[c.name_en,c.name_ar,c.name]),...state.books.flatMap(b=>[b.title,b.author,b.isbn])]);
  $('#suggest').innerHTML=[...terms].filter(Boolean).map(s=>'<option value="'+E(s)+'"></option>').join('');
}
async function catalogUpdate(){
  const data=await api('books?availability=all');
  state.books=data.books;
  for(const line of state.cart)if(byId(line.book_id))line.book=byId(line.book_id);
  suggestions();render();
}
function startup(){
  suggestions();
  const url=new URL(location.href);
  if(url.searchParams.has('book'))openBook(Number(url.searchParams.get('book')));
  else if(url.searchParams.has('signin'))toast('استخدم رقم الهاتف ووثّق بريدك أولاً.');
  else if(!localStorage.getItem('intro')){
    const panel=document.createElement('div');panel.className='intro';
    panel.innerHTML='<span>اختاري كتاباً من الرف، واقلبي غلافه لمعرفة المزيد.</span>'+action('tour','جولة قصيرة')+action('dismiss','تخطّي','link');
    $('.room').prepend(panel);
    const close=()=>{localStorage.setItem('intro','1');panel.remove();};
    click('dismiss',close);click('tour',()=>{close();tour();});
  }
}
function tour(i=0){
  const steps=[['رفوف المكتبة','بدّل بين الأغلفة والكعوب والشجرة والرف الدوّار، وجرّب الإضاءة المفضلة.'],
    ['مساحة القراءة','اختر تفاصيل الكتاب لتسجيل تقدمك أو إضافة ملاحظة خاصة أو حجز نسخة.'],
    ['سلّة الاستعارة','حدّد الكمية والموعد لكل كتاب. بعد التأكيد تستطيع متابعة الطلب وطلب تمديد، والمكتبة تقرّر.']];
  modal(steps[i][0],'<div class="stack"><progress value="'+(i+1)+'" max="3"></progress><p>'+steps[i][1]+'</p>'+action('again',i<2?'التالي':'تصفّح المكتبة','')+'</div>');
  click('again',()=>i<2?tour(i+1):dialog.close());
}
function help(){
  modal('عن وَرَق','<div class="stack"><h3>وَرَق · 1.1.0</h3><details open><summary>كيف أستعير؟</summary><p>حدّد الكمية والموعد لكل كتاب. بعد التأكيد تستطيع متابعة الطلب وطلب تمديد، والمكتبة تقرّر.</p></details>'+
    '<details><summary>كيف أحجز؟</summary><p>الحجز لنسخة واحدة لمدة 24 ساعة. عند نفاد النسخ اختر الانتظار أو التنبيه.</p></details>'+
    '<details><summary>الشروط وسياسة الخصوصية</summary><p>'+policyText+'</p></details>'+
    action('walk','جولة قصيرة')+action('contact','دعم واقتراحات وطلب كتاب','')+
    (/^https:\/\//.test(client.releases||'')?'<a target="_blank" rel="noopener" href="'+E(client.releases)+'">التحقق من التحديثات</a>':'')+'</div>');
  click('walk',()=>tour());click('contact',()=>support());
}
function refine(){
  modal('تصفية و ISBN','<form class="stack"><label>التوفر<select name="availability">'+opt([['available','متاح الآن'],['out','نفدت النسخ'],['all','الكل']],filters.availability)+'</select></label>'+
    '<div class="grid2"><label>السعر من<input type="number" step=".01" min="0" name="min" value="'+E(filters.min)+'"></label><label>إلى<input type="number" step=".01" min="0" name="max" value="'+E(filters.max)+'"></label></div>'+
    '<label>البحث في المكتبة<input name="term" list="suggest" maxlength="150" value="'+E($('#search').value)+'"></label>'+
    ('BarcodeDetector' in window?'<label>مسح الباركود من صورة<input id="barcode" type="file" accept="image/*" capture="environment"></label>':'')+
    '<div class="row"><button>تطبيق</button>'+action('reset','إعادة ضبط')+action('forget','مسح سجل البحث')+'</div></form>');
  if($('#barcode'))$('#barcode').onchange=async e=>{
    try{
      const file=e.target.files[0];if(!file)return;
      const codes=await new BarcodeDetector({formats:['ean_13','code_128']}).detect(await createImageBitmap(file));
      $('#body [name=term]').value=codes[0].rawValue;
    }catch{issue(Error('أدخل رقم ISBN يدوياً.'));}
  };
  click('reset',()=>{dialog.close();resetFilter();});
  click('forget',()=>{localStorage.removeItem(historyKey());suggestions();$('#forget').textContent='تم المسح';});
  formHandler(v=>{
    if(v.min&&v.max&&Number(v.min)>Number(v.max))throw Error('تحقق من مجال السعر.');
    $('#search').value=v.term;delete v.term;Object.assign(filters,v);state.page=0;dialog.close();rememberSearch();render();
  });
}
function rememberSearch(){
  const value=$('#search').value.trim();
  if(!value||!historyAllowed())return;
  localStorage.setItem(historyKey(),JSON.stringify([...new Set([value,...prefs(historyKey())])].slice(0,8)));suggestions();
}
async function bookTools(b){
  recordView(b.id);
  const rows=user?(await api('holds')).holds:[];
  const hold=rows.find(x=>x.book_id===b.id);
  const buttons=hold?action('reservations',events[hold.kind]):b.quantity?action('reserve','حجز لمدة 24 ساعة'):action('wait','قائمة الانتظار')+action('watch','أعلمني عند التوفر');
  const url=location.origin+'/?book='+b.id;
  modal(b.title,'<div class="stack"><p>'+E(b.author)+' · '+E(genreName(b.category))+' · '+E(b.owner?.name)+' · '+money(b.price)+'</p><p>'+E(b.description)+'</p><small>'+E(b.category?.['description_'+lang()]||'')+'</small>'+
    '<b>'+b.quantity+' نسخ متاحة</b>'+(b.isbn?'<small>ISBN '+E(b.isbn)+'</small>':'')+
    '<div class="grid2">'+action('journal','تقدّم القراءة ومراجعة','')+buttons+action('share','نسخ رابط الكتاب')+action('report','بلاغ عن كتاب')+'</div><h3>كتب مشابهة</h3>'+
    strip(state.books.filter(x=>x.id!==b.id&&(x.category_id===b.category_id||x.author===b.author)))+'</div>',true);
  click('share',async()=>{try{await navigator.clipboard.writeText(url);$('#share').textContent='تم النسخ';}catch{prompt(tr('رابط الكتاب'),url);}});
  click('report',()=>support(b));click('journal',()=>journal(b));click('reservations',reservations);
  for(const [id,kind] of [['reserve','reserved'],['wait','waiting'],['watch','watch']])click(id,async()=>{
    if(!user)return signIn(()=>bookTools(b));
    await api('holds/'+b.id,'PUT',{kind});await reservations();await catalogUpdate();
  });links();
}
const shelfNames={wish:'أريد قراءته',reading:'أقرأ حالياً',read:'تمت قراءته'};
async function journal(b){
  if(!user)return signIn(()=>journal(b));
  const {entries,reviews}=await api('reading');
  const e=entries.find(x=>x.book_id===b.id)||{};
  const custom=[...new Set(entries.map(x=>x.shelf).filter(s=>s&&!Object.hasOwn(shelfNames,s)))];
  modal(b.title,'<form class="stack"><label>رف القراءة<select name="shelf">'+opt([...Object.entries(shelfNames),...custom.map(s=>[s,s])],e.shelf)+'</select></label>'+
    '<label>أو رف جديد<input name="custom" maxlength="60"></label><label>تقدّم القراءة %<input type="number" required name="progress" min="0" max="100" value="'+(e.progress||0)+'"></label>'+
    '<label>ملاحظة خاصة<textarea name="note" maxlength="2000">'+E(e.note)+'</textarea></label><label>التقييم<select name="rating">'+opt([['','—'],...[1,2,3,4,5].map(n=>[n,'★'.repeat(n)])],e.rating)+'</select></label>'+
    '<label>مراجعتي<textarea name="review" maxlength="800">'+E(e.review)+'</textarea></label><label class="tick"><input type="checkbox" name="shared"'+checked(e.shared)+'>مشاركة المراجعة والتقييم دون اسمي</label>'+
    '<div class="row"><button>حفظ</button>'+(e.id?action('erase','حذف من سجل القراءة','danger'):'')+'</div></form>'+
    reviews.filter(r=>r.book_id===b.id).map(r=>'<blockquote>'+E(r.review)+'</blockquote>').join(''));
  const shelf=$('#body [name=shelf]'),progress=$('#body [name=progress]');
  shelf.onchange=()=>{if(shelf.value==='read')progress.value=100;else if(shelf.value==='wish')progress.value=0;};
  progress.oninput=()=>{if(Number(progress.value)===100)shelf.value='read';else if(['wish','read'].includes(shelf.value))shelf.value='reading';};
  formHandler(async v=>{
    v.shelf=v.custom.trim()||v.shelf;delete v.custom;v.shared=!!v.shared;
    if(v.shelf==='read')v.progress=100;
    await api('reading/'+b.id,'PUT',v);await reading();
  });
  click('erase',async()=>{if(confirm(tr('حذف الملاحظات والمراجعة؟'))){await api('reading/'+b.id,'DELETE');await reading();}});
}
async function reading(){
  if(!user)return signIn(reading);
  const {entries,popular,suggestions,reviews}=await api('reading');
  const goal=user.preferences?.goal||12,year=new Date().getFullYear();
  const done=entries.filter(e=>e.finished_at?.startsWith(String(year))).length;
  const shelves=[...new Set([...Object.keys(shelfNames),...entries.map(e=>e.shelf).filter(Boolean)])];
  modal('مساحة القراءة','<div class="stack"><div class="between"><b>'+tr('هدف القراءة السنوي')+' · '+done+' / '+goal+'</b>'+action('myHolds','الحجوزات والانتظار')+'</div>'+
    '<progress value="'+done+'" max="'+goal+'"></progress>'+(done>=goal?'<b>★ أنجزت هدفك السنوي</b>':done?'<b>★ أنهيت أول كتاب</b>':'')+
    shelves.map(s=>'<details '+(s==='reading'?'open':'')+'><summary>'+E(Object.hasOwn(shelfNames,s)?shelfNames[s]:s)+'</summary>'+(
      entries.filter(e=>e.shelf===s&&byId(e.book_id)).map(e=>'<button class="light" data-log="'+e.book_id+'">'+E(byId(e.book_id).title)+' · '+e.progress+'%</button>').join('')||empty)+'</details>').join('')+
    [['توصيات لك',booksOn(suggestions)],['شوهد مؤخراً',booksOn(entries.filter(e=>e.viewed_at).map(e=>e.book_id))],['الأكثر استعارة',booksOn(popular.map(e=>e.id))],['وصل حديثاً',state.books.slice(0,8)]].map(([label,books])=>'<h3>'+label+'</h3>'+strip(books)).join('')+
    '<details><summary>توصيات القراء</summary>'+(reviews.map(r=>'<blockquote><button class="link" data-open="'+r.book_id+'">'+E(byId(r.book_id)?.title)+'</button>'+E(r.review)+' '+(r.rating?'★ '+r.rating:'')+'</blockquote>').join('')||empty)+'</details></div>',true);
  click('myHolds',reservations);links();
  document.querySelectorAll('[data-log]').forEach(b=>b.onclick=guarded(()=>journal(byId(Number(b.dataset.log)))));
}
async function orders(){
  if(!user)return signIn(orders);
  try{
    const rows=(await api('orders')).orders;
    modal('أرشيف الاستعارات','<div class="stack"><div class="row"><input id="findOrder" type="search" placeholder="العنوان أو رقم الطلب"><select id="type">'+opt([['all','الكل'],['current','استعارات حالية'],['received','مستلم'],['returned','تم الإرجاع'],['late','متأخر'],['paid','مدفوع'],['unpaid','غير مدفوع']],'all')+'</select>'+action('csv','تصدير CSV')+'</div><div class="stack" id="list"></div></div>',true);
    function show(){
      const q=normalize($('#findOrder').value),t=$('#type').value;
      const items=rows.filter(o=>normalize('#'+o.id+' '+o.items.map(i=>i.book_title||i.book?.title).join(' ')).includes(q)&&
        (t==='all'||o.status===t||o.payment_status===t||o.items.some(i=>t==='returned'?i.returned_at:t==='current'?!i.returned_at:t==='late'&&!i.returned_at&&['sent','received'].includes(o.status)&&daysLeft(i)<0)));
      $('#list').innerHTML=items.map(o=>'<details><summary>#'+o.id+' · '+shortDate(o.created_at)+' · '+E(statusNames[o.status])+' · '+events[o.payment_status]+'</summary>'+
        (o.status==='sent'?action('receipt'+o.id,'تأكيد الاستلام',''):'')+
        (o.received_at?'<small>'+tr('تاريخ الاستلام')+' · '+shortDate(o.received_at)+'</small>':'')+orderItems(o)+'</details>').join('')||empty;
      items.forEach(bindReturns);
      items.filter(o=>o.status==='sent').forEach(o=>click('receipt'+o.id,async()=>{
        if(!confirm(tr('هل استلمت كل كتب هذا الطلب؟')))return;
        await api('orders/'+o.id+'/confirm-receipt','POST');
        await orders();toast(tr('تم تأكيد الاستلام.'));
      }));
      click('csv',()=>downloadCsv('Waraq-loans',[['Order','Created','Received','Status','Payment','Title','Copies','Unit fee','Due','Returned'],
        ...items.flatMap(o=>o.items.map(i=>[o.id,o.created_at,o.received_at,o.status,o.payment_status,i.book_title||i.book?.title,i.quantity,i.unit_price,lineDate(i),i.returned_at]))]));
    }
    $('#type').onchange=$('#findOrder').oninput=show;show();
  }catch(e){issue(e);}
}
click('reading',reading);click('refine',refine);click('help',help);
$('#search').onchange=rememberSearch;
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&state.loaded&&!dialog.open)catalogUpdate().catch(issue);});
window.addEventListener('online',()=>load());
window.addEventListener('offline',()=>toast('انقطع الاتصال. سنعيد المحاولة عند عودته.'));
load();
