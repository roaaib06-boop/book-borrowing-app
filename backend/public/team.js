'use strict';
const word=(ar,en)=>lang()==='en'?en:ar;
const teamRights=()=>({
  stock:word('عرض المخزون','View inventory'),
  orders:word('عرض طلبات المكتبة','View library orders'),
  dispatch:word('تجهيز وإرسال الطلبات','Prepare and dispatch'),
  returns:word('تسجيل إرجاع الكتب','Record returns'),
  insights:word('تحليل الكتب الأكثر استعارة','View popular titles')
});
function categoryDescriptions(c){
  return ['ar','en'].map(k=>'<label>'+word('وصف التصنيف','Category description')+' · '+k.toUpperCase()+
    '<textarea name="description_'+k+'" dir="'+(k==='ar'?'rtl':'ltr')+'" maxlength="600">'+E(c['description_'+k])+'</textarea></label>').join('');
}
async function manageTeam(){
  const {members}=await api('team'),rights=teamRights();
  modal(word('صلاحيات الموظفين','Staff access'),'<div class="stack"><p>'+
    word('رقم الحساب موجود في الملف الشخصي ضمن مساحة الموظف. يظل لكل موظف حسابه الخاص.','Find the account ID under Profile → Staff workspace. Staff sign in separately.')+
    '</p>'+action('newMember',word('إضافة موظف','Add staff'),'')+
    (members.map(m=>'<div class="teamCard"><strong>'+E(m.name)+' · #'+m.account+'</strong><p>'+m.permissions.map(k=>rights[k]).join(' · ')+'</p>'+
      '<div class="row">'+action('member'+m.id,word('تعديل الصلاحيات','Edit permissions'))+action('remove'+m.id,word('سحب الصلاحيات','Revoke access'),'danger')+'</div></div>').join('')||
      '<small>'+word('لم تمنح صلاحيات بعد.','No grants yet.')+'</small>')+'</div>',true);
  function editMember(m){
    modal(m?m.name:word('إضافة موظف','Add staff'),'<form class="stack"><label>'+word('رقم حساب الموظف','Staff account ID')+
      '<input required type="number" min="1" name="account" value="'+(m?.account||'')+'" '+(m?'readonly':'')+'></label><div class="teamCard stack">'+
      Object.entries(rights).map(([k,v])=>'<label class="tick"><input type="checkbox" name="'+k+'"'+checked(m?.permissions.includes(k))+'>'+v+'</label>').join('')+
      '</div><small>'+word('التجهيز والإرجاع يتطلبان عرض الطلبات. لا تشمل الصلاحيات الدفع أو إدارة الفريق.','Dispatch and returns require order access. Payments and team administration stay with the owner.')+'</small>'+
      '<button>'+word('حفظ الصلاحيات','Save permissions')+'</button>'+action('goTeam',word('عودة','Back'))+'</form>');
    const sync=()=>{const f=$('#body form').elements;
      f.orders.disabled=f.dispatch.checked||f.returns.checked;
      if(f.orders.disabled)f.orders.checked=true;};
    $('#body form').onchange=sync;sync();
    click('goTeam',manageTeam);
    formHandler(async v=>{
      const permissions=Object.keys(rights).filter(k=>v[k]);
      if(!permissions.length)throw Error(word('اختر صلاحية واحدة على الأقل.','Select at least one permission.'));
      if(!confirm(word('حفظ الصلاحيات للحساب رقم ','Save permissions for account #')+Number(v.account)+'؟'))return;
      await api('team','PUT',{account:Number(v.account),permissions});await manageTeam();
    });
  }
  click('newMember',()=>editMember());
  members.forEach(m=>{
    click('member'+m.id,()=>editMember(m));
    click('remove'+m.id,async()=>{
      if(!confirm(word('سحب جميع الصلاحيات من ','Revoke all access for ')+m.name+'؟'))return;
      await api('team/'+m.id,'DELETE');await manageTeam();
    });
  });
}
async function staffSpace(){
  const {members}=await api('team');
  modal(word('مساحة الموظف','Staff workspace'),'<div class="stack"><strong id="staffID">'+word('رقم حسابك','Your account ID')+' #'+user.id+'</strong>'+
    (members.map(m=>'<div class="teamCard stack"><h3>'+E(m.name)+'</h3><div class="row">'+['stock','orders'].filter(k=>m.permissions.includes(k))
      .map(k=>action(k+m.id,teamRights()[k])).join('')+action('ask'+m.id,word('مساعد وَرَق','Waraq assistant'),'')+'</div></div>').join('')||
      '<p>'+word('ما عندك صلاحيات حالياً. أعطِ رقم حسابك لمالك المكتبة ثم افتح المساحة مجدداً.','No grants yet. Give this ID to the library owner and reopen this workspace.')+'</p>')+'</div>');
  members.forEach(m=>{
    for(const k of ['stock','orders'])click(k+m.id,()=>staffWork(m,k));
    click('ask'+m.id,()=>assistantPanel(m.account,m.permissions));
  });
}
async function staffWork(m,k){
  const path='work/'+m.account+'/',data=await api(path+k);
  const task=(o,key,label,item)=>'<button data-task="'+key+'" data-id="'+o.id+'" data-item="'+(item||'')+'">'+label+'</button>';
  const rows=data.books?data.books.map(b=>'<p>'+E(b.title)+' · '+b.quantity+'</p>'):data.orders.map(o=>{
    const next=({pending:'preparing',preparing:'sent'})[o.status];
    return '<div class="teamCard stack"><strong>#'+o.id+' · '+E(statusNames[o.status])+'</strong>'+o.items.filter(i=>!i.returned_at)
      .map(i=>'<div class="row"><span>'+E(i.book_title||i.book?.title||'#'+i.id)+' × '+i.quantity+' · '+E(lineDate(i))+'</span>'+
        (m.permissions.includes('returns')&&o.status==='received'?task(o,'return',word('تسجيل الإرجاع','Return'),i.id):'')+'</div>').join('')+
      (next&&m.permissions.includes('dispatch')?task(o,next,next==='sent'?word('إرسال الطلب','Dispatch'):word('بدء التحضير','Prepare')):'')+'</div>';
  });
  modal(teamRights()[k],'<div class="stack">'+action('goWork',word('عودة','Back'))+(rows.join('')||empty)+'</div>',true);
  click('goWork',staffSpace);
  $('#body').querySelectorAll('[data-task]').forEach(b=>b.onclick=guarded(async()=>{
    if(!confirm(b.textContent+' #'+b.dataset.id+'؟'))return;
    const payload={action:b.dataset.task};if(b.dataset.item)payload.item=Number(b.dataset.item);
    await api(path+'orders/'+b.dataset.id,'POST',payload);await staffWork(m,k);
  }));
}
function assistantPanel(owner,rights){
  const prompts=[['','ملخص اليوم','Daily summary'],['orders','الكتب المتأخرة','Overdue'],['orders','موعد الإرجاع','Due soon'],
    ['orders','الطلبات الجديدة','New orders'],['stock','مخزون منخفض','Low stock'],['insights','الأكثر استعارة','Most borrowed']]
    .filter(([k])=>!k||rights.includes(k)).map(([,ar,en])=>word(ar,en));
  modal(word('مساعد وَرَق','Waraq assistant'),'<div class="stack"><p>'+word('اسأل عن سجلات المكتبة. أبحث محلياً ضمن صلاحياتك وأعرض حتى ست نتائج لكل قسم، من دون تعديل البيانات.',
    'Ask about library records. Local, read-only search shows up to six results per section within your access.')+'</p><div class="row">'+
    prompts.map((p,i)=>action('prompt'+i,p)).join('')+'</div><form class="stack"><label>'+word('سؤالك','Question')+
    '<input name="question" required maxlength="240" placeholder="'+word('شو الكتب المتأخرة؟','Which books are overdue?')+'"></label><button>'+word('اسأل','Ask')+'</button></form>'+
    '<div id="answers" aria-live="polite" class="grid2"></div>'+(!onDesk?action('goWork',word('عودة','Back')):'')+'</div>',true);
  const form=$('#body form'),box=$('#answers');
  prompts.forEach((p,i)=>click('prompt'+i,()=>{form.elements.question.value=p;form.requestSubmit();}));
  click('goWork',staffSpace);
  formHandler(async v=>{
    box.replaceChildren();
    const data=await api('assistant','POST',{owner,question:v.question,lang:lang()});
    box.innerHTML=data.results.map(r=>'<div class="teamCard"><strong>'+E(r.title)+' · '+r.total+'</strong>'+
      r.lines.map(l=>'<p>'+E(l)+'</p>').join('')+'</div>').join('')||E(data.hint);
  });
}
if(onDesk){
  click('manageTeam',manageTeam);
  click('assistant',()=>assistantPanel(user.id,Object.keys(teamRights())));
}
