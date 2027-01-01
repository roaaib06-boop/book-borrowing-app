'use strict';
const events={...statusNames,paid:'مدفوع',unpaid:'غير مدفوع',order:'طلب جديد',cancelled:'ألغي الطلب',low:'مخزون منخفض',address:'تغيير العنوان',
  waiting:'قائمة الانتظار',watch:'تنبيه التوفر',reserved:'حجز لمدة 24 ساعة',released:'إلغاء الحجز',available:'متاح الآن',
  returned:'تم الإرجاع',extension:'طلب تمديد',extended:'تم التمديد',declined:'رُفض التمديد',late:'متأخر',due:'موعد الإرجاع قريب',
  message:'رسالة جديدة',reply:'رد المكتبة'};
const kinds={add:'طلب إضافة كتاب',report:'بلاغ عن كتاب',help:'دعم فني',suggestion:'اقتراح',rating:'تقييم التطبيق'};
const empty='<p class="empty">لا توجد بيانات بعد.</p>';
const lineDate=i=>String(i.return_date).slice(0,10);
const daysLeft=i=>Math.round((Date.parse(lineDate(i))-Date.parse(calendar(new Date())))/86400000);
function downloadCsv(name,rows){
  const cell=v=>'"'+String(v??'').replace(/^[\s]*[=+\-@]/,v=>"'"+v).replaceAll('"','""')+'"';
  const csv='\uFEFF'+rows.map(row=>row.map(cell).join(',')).join('\r\n');
  const a=document.createElement('a');
  a.href=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));a.download=name+'.csv';a.click();
  setTimeout(()=>URL.revokeObjectURL(a.href),2500);
}
function displayBadge(n){
  const b=$('#alerts');if(!b)return;
  b.dataset.unread=n?String(n):'';
  b.title=tr('التنبيهات')+' · '+n;
}
async function refreshBadge(){
  if(!user||document.hidden)return;
  try{displayBadge((await api('notices')).unread);}catch{/* Manual refresh remains available. */}
}
setInterval(refreshBadge,60000);
async function inbox(page=1){
  if(!user)return signIn(()=>inbox());
  const data=await api('notices?page='+page);displayBadge(data.unread);
  modal('التنبيهات','<div class="stack">'+(data.unread?action('markAll','قراءة الكل'):'')+
    (data.notices.map(n=>'<div class="line '+(!n.read_at?'fresh':'')+'"><div class="between"><b>'+E(events[n.event]||n.event)+'</b><small>'+shortDate(n.created_at)+'</small></div><p>'+E(n.detail)+'</p>'+
      (n.read_at?'':action('read'+n.id,'تحديد كمقروء','link'))+'</div>').join('')||empty)+
    '<div class="row">'+(page>1?action('pBack','السابق'):'')+(page*40<data.total?action('pNext','التالي'):'')+'</div></div>');
  const mark=async d=>{await api('notices','PATCH',d);await inbox(page);};
  click('markAll',()=>mark({}));data.notices.forEach(n=>click('read'+n.id,()=>mark({id:n.id})));
  click('pNext',()=>inbox(page+1));click('pBack',()=>inbox(page-1));
}
async function reservations(){
  const rows=(await api('holds')).holds;
  modal('الحجوزات والانتظار','<div class="stack">'+(rows.map(r=>'<div class="line"><strong>'+E(r.title)+'</strong><p>'+E(events[r.kind])+' · '+E(r.name)+'</p>'+
    (r.expires_at?'<small>'+E(r.expires_at)+' UTC</small>':'')+'<div class="row">'+(!onDesk?action('open'+r.id,'عرض الكتاب'):'')+action('cancel'+r.id,'إلغاء الحجز','danger')+'</div></div>').join('')||empty)+'</div>');
  rows.forEach(r=>{
    click('open'+r.id,()=>openBook(r.book_id));
    click('cancel'+r.id,async()=>{
      if(!confirm(tr('إلغاء الحجز؟')))return;
      await api('holds/'+r.id,'DELETE');await reservations();if(!onDesk)await catalogUpdate();
    });
  });
}
async function support(book=null){
  if(!user)return signIn(()=>support(book));
  const {messages,libraries}=await api('messages');
  modal('رسائل المكتبة','<div class="stack">'+(!onDesk&&libraries.length?'<form class="stack"><label>المكتبة<select name="owner_id" '+(book?'disabled':'')+'>'+opt(libraries.map(l=>[l.id,l.name]),book?.owner_id)+'</select></label>'+
    '<label>نوع الرسالة<select name="type">'+opt(Object.entries(kinds),book?'report':'help')+'</select></label>'+
    (book?'<b>'+E(book.title)+'</b>':'')+'<label id="score" hidden>تقييم التطبيق<select name="rating">'+opt([5,4,3,2,1].map(n=>[n,'★'.repeat(n)]),5)+'</select></label><textarea aria-label="الرسالة" name="body" required maxlength="1500" rows="3"></textarea><button>إرسال للمكتبة</button></form>':'')+
    (messages.map(m=>'<div class="line"><b>#'+m.id+' · '+E(kinds[m.type])+(m.book_id?' · '+tr('كتاب')+' #'+m.book_id:'')+(m.rating?' ★ '+m.rating:'')+'</b><p>'+E(m.body)+'</p>'+
      (m.reply?'<blockquote>'+E(m.reply)+'</blockquote>':'')+(onDesk?action('reply'+m.id,'رد المكتبة'):'')+'</div>').join('')||empty)+'</div>');
  if(onDesk){
    messages.forEach(m=>click('reply'+m.id,()=>{
      modal('رد المكتبة','<form class="stack"><p>'+E(m.body)+'</p><textarea name="reply" maxlength="1500" required>'+E(m.reply)+'</textarea><button>إرسال</button></form>');
      formHandler(async v=>{await api('messages/'+m.id,'PATCH',v);await support();});
    }));
  }else if(libraries.length){
    $('#body select[name=type]').onchange=e=>$('#score').hidden=e.target.value!=='rating';
    formHandler(async v=>{
      if(v.type!=='rating')delete v.rating;
      if(book){v.book_id=book.id;v.owner_id=book.owner_id;}
      await api('messages','POST',v);await support();
    });
  }
}
function returnControls(o){
  return o.items.map(i=>{
    const d=daysLeft(i),date=lineDate(i);
    return '<div class="line"><strong>'+E(i.book_title||i.book?.title)+' × '+Number(i.quantity)+'</strong>'+
      '<p>'+money(i.quantity*Number(i.unit_price??i.book?.price))+' · '+E(date)+'</p>'+
      (i.returned_at?'<b>تم الإرجاع</b> · '+shortDate(i.returned_at):
        '<small>'+(d<0?'أيام التأخير ':'الأيام المتبقية ')+Math.abs(d)+'</small>'+
        (o.status==='received'?'<div class="row">'+(i.extension_requested?'<span>طلب تمديد</span> '+E(i.extension_requested)+(onDesk?action('yes'+i.id,'قبول')+action('no'+i.id,'رفض'):''):
          !onDesk?action('extend'+i.id,'طلب تمديد'):'')+(onDesk?action('return'+i.id,'تسجيل الإرجاع',''):'')+'</div>':''))+'</div>';
  }).join('');
}
function bindReturns(o){
  for(const i of o.items){
    const path='orders/'+o.id+'/items/'+i.id+'/';
    if(onDesk){
      const update=async (op,v)=>{
        if(!confirm(tr('تأكيد العملية؟')))return;
        await save(path+op,'POST',v,'تم تحديث الطلب #'+o.id);
      };
      click('yes'+i.id,()=>update('extension',{approve:true}));
      click('no'+i.id,()=>update('extension',{approve:false}));
      click('return'+i.id,()=>update('return',{}));
    }else click('extend'+i.id,()=>{
      const min=new Date(Math.max(Date.parse(lineDate(i)),Date.parse(day(0)))+86400000).toISOString().slice(0,10);
      modal('طلب تمديد','<form class="stack"><p>يبقى الموعد الحالي حتى موافقة المكتبة.</p><label>الموعد المقترح<input type="date" name="requested_date" min="'+min+'" value="'+min+'" required></label><button>إرسال للمكتبة</button></form>');
      formHandler(async v=>{await api(path+'extension','POST',v);await orders();});
    });
  }
}
