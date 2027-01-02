'use strict';
click('ownerAccount',profile);click('alerts',()=>inbox());
function period(month){
  const d=new Date();dates.elements.to.value=calendar(d);
  if(month)d.setDate(1);
  dates.elements.from.value=calendar(d);return report();
}
click('daily',()=>period(false));click('monthly',()=>period(true));
$('#export').onclick=()=>{
  if(!state.report)return;
  downloadCsv('Waraq-'+dates.elements.from.value+'-'+dates.elements.to.value,[['Report','Name','Count'],
    ...state.report.orders.map(o=>['Orders',o.status,o.total]),...state.report.overdue.map(x=>['Days late','#'+x.id+' '+x.title,x.days]),...state.report.books.map(b=>['Copies',b.title,b.copies])]);
};
dates.addEventListener('input',()=>{$('#export').disabled=true;reportNumber++;});
click('operations',async()=>{
  await reloadData();
  const low=state.books.filter(b=>b.quantity<3);
  const items=state.orders.filter(o=>['received','sent'].includes(o.status)).flatMap(o=>o.items.filter(i=>!i.returned_at).map(i=>({i,o})));
  const popular=(await api('reading')).popular;
  const section=(title,rows)=>'<details><summary>'+title+' · '+rows.length+'</summary><div class="stack">'+(rows.join('')||empty)+'</div></details>';
  const list=a=>a.map(({i,o})=>'<button class="light" data-order="'+o.id+'">#'+o.id+' · '+E(i.book_title||i.book?.title)+' · '+E(i.extension_requested||lineDate(i))+'</button>');
  modal('متابعة المكتبة','<div class="stack"><div class="grid2">'+action('holds','الحجوزات والانتظار')+action('mail','رسائل المكتبة')+action('cats','إدارة التصنيفات')+action('notify','التنبيهات')+'</div>'+
    section('طلبات التمديد',list(items.filter(({i})=>i.extension_requested)))+
    section('استعارات متأخرة',list(items.filter(({i})=>daysLeft(i)<0)))+
    section('تسجيل الإرجاع',list(items.filter(({o})=>o.status==='received'))) +
    section('مخزون منخفض',low.map(b=>'<button class="light" data-edit="'+b.id+'">'+E(b.title)+' · '+b.quantity+'</button>'))+
    section('الأكثر استعارة',popular.map(x=>'<p>'+E(state.books.find(b=>b.id===x.id)?.title)+' · '+x.copies+'</p>'))+'</div>');
  click('holds',reservations);click('mail',()=>support());click('cats',categoriesPanel);click('notify',()=>inbox());
  document.querySelectorAll('[data-order]').forEach(b=>b.onclick=()=>editOrder(state.orders.find(o=>o.id===Number(b.dataset.order))));
  document.querySelectorAll('[data-edit]').forEach(b=>b.onclick=()=>editBook(state.books.find(o=>o.id===Number(b.dataset.edit))));
});
function categoriesPanel(){
  const mine=state.categories.filter(c=>c.owner_id===user.id);
  modal('إدارة التصنيفات','<div class="stack">'+action('createCat','تصنيف جديد','')+'<small>التصنيفات العامة مشتركة. يمكنك تعديل تصنيفات مكتبتك فقط.</small>'+
    (mine.map(c=>action('cat'+c.id,E(genreName(c)))).join('')||empty)+'</div>');
  click('createCat',()=>$('#newCategory').click());
  mine.forEach(c=>click('cat'+c.id,()=>{
    modal('تعديل التصنيف','<form class="stack"><label>العربية<input required maxlength="100" name="name_ar" value="'+E(c.name_ar||c.name)+'"></label><label>English<input required maxlength="100" name="name_en" value="'+E(c.name_en||c.name)+'"></label>'+categoryDescriptions(c)+'<button>حفظ</button>'+action('drop','حذف التصنيف','danger')+'</form>');
    formHandler(v=>save('categories/'+c.id,'PATCH',v,'تم الحفظ'));
    click('drop',async()=>{if(confirm(tr('حذف التصنيف؟')))await save('categories/'+c.id,'DELETE',{},'تم الحفظ');});
  }));
}
