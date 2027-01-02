'use strict';
const dates=$('#dates');
const pages={overview:'نظرة عامة',orders:'طلبات الاستعارة',books:'كتب المكتبة',reports:'تقارير الاستعارة'};
const state={tab:'overview', orders:[], books:[], categories:[], page:0, report:null};
let revision=0;
function note(message='',error=false){
  $('#notice').textContent=message;
  $('#notice').className=error?'error':'';
}
const options=(entries,selected)=>entries.map(([value,name])=>'<option value="'+E(value)+'"'+
  (String(selected)===String(value)?' selected':'')+'>'+E(name)+'</option>').join('');
const tag=(text,kind='')=>'<span class="tag '+E(kind)+'">'+E(text)+'</span>';
function configure(){
  const books=state.tab==='books';
  $('#filter').innerHTML=options(books?[['','كل التصنيفات'],['out','نفدت الكمية'], ...state.categories.map(c=>[c.id,genreName(c)])]:
      [['','كل الحالات'],['unpaid','غير مدفوع'],...Object.entries(statusNames)]);
  $('#sort').innerHTML=options(books?[['new','الأحدث'],['title','حسب العنوان'],['quantity','الأقل توفراً']]:
      [['new','الأحدث'],['old','الأقدم']]);
  $('#search').placeholder=books?'عنوان، مؤلف، تصنيف…':'رقم الطلب أو اسم المستعير…';
  $('#search').setAttribute('aria-label',$('#search').placeholder);
}
function selectTab(tab){
  state.tab=tab;state.page=0;
  document.querySelectorAll('[data-tab]').forEach(button=>button.setAttribute('aria-current',button.dataset.tab===tab?'page':'false'));
  $('#page').textContent=pages[tab];$('#search').value='';
  $('.filters').hidden=!['orders','books'].includes(tab);
  dates.hidden=tab!=='reports';$('#metrics').hidden=tab!=='overview';
  note();configure();render();
  if(tab==='reports')report();
}
async function reloadData(message=''){
  const ref=++revision;
  note('جارٍ تحديث المكتبة…');$('#refreshData').disabled=true;
  try{
    const [orders,inventory,groups]=await Promise.all([api('orders'),api('inventory'),api('categories')]);
    if(ref!==revision)return;
    Object.assign(state,{orders:orders.orders,books:inventory.books,categories:groups.categories,report:null});
    const oldFilter=$('#filter').value,oldSort=$('#sort').value;
    configure();$('#filter').value=oldFilter;$('#sort').value=oldSort;
    render();note(message);
    if(state.tab==='reports')await report();
  }catch(e){if(ref===revision)note(e.message,true);}
  finally{$('#refreshData').disabled=false;}
}
let reportNumber=0;
async function report(){
  if(dates.elements.from.value>dates.elements.to.value){note('تاريخ البداية بعد تاريخ النهاية.',true);return;}
  const id=++reportNumber,ref=revision;
  state.report=null;render();note('جارٍ إعداد التقرير…');
  try{
    const result=await api('report?'+new URLSearchParams(new FormData(dates)));
    if(id!==reportNumber||state.tab!=='reports'||ref!==revision)return;
    state.report=result;render();note();
  }catch(e){if(id===reportNumber&&state.tab==='reports')note(e.message,true);}
}
function graph(title,rows){
  const max=Math.max(1,...rows.map(row=>Number(row[1])));
  return '<section><header><h2>'+title+'</h2></header><div class="bars">'+
    (rows.map(([name,count])=>'<div class="bar"><span>'+E(name)+'</span><div class="track"><i style="width:'+
      (100*Number(count)/max)+'%"></i></div><b>'+Number(count)+'</b></div>').join('')||'<p class="empty">لا توجد بيانات في هذه الفترة.</p>')+
    '</div></section>';
}
function table(title,cols,rows,preview=false){
  const last=Math.max(0,Math.ceil(rows.length/10)-1);
  state.page=Math.min(state.page,last);
  const items=preview?rows.slice(0,5):rows.slice(state.page*10,state.page*10+10);
  return '<section><header><h2>'+title+'</h2>'+(preview?'<button class="link" data-do="all">عرض الكل</button>':'<small>'+rows.length+' نتيجة</small>')+
    '</header>'+(items.length?'<div class="scroll"><table><thead><tr>'+cols.map(c=>'<th scope="col">'+c+'</th>').join('')+
    '</tr></thead><tbody>'+items.map(cells=>'<tr>'+cells.map((v,i)=>'<td data-label="'+cols[i]+'">'+v+'</td>').join('')+'</tr>').join('')+
    '</tbody></table></div>':'<p class="empty">لا توجد نتائج لعرضها حالياً.</p>')+
    (last&&!preview?'<div class="row pager"><button class="light" data-do="prev" '+(!state.page?'disabled':'')+'>السابق</button><span>'+
      (state.page+1)+' من '+(last+1)+'</span><button class="light" data-do="next" '+(state.page===last?'disabled':'')+'>التالي</button></div>':'')+'</section>';
}
function orderRow(o){
  return ['<b>#'+Number(o.id)+'</b>',E(o.borrower?.name),shortDate(o.created_at),tag(statusNames[o.status],o.status),
    o.payment_status==='paid'?tag('مدفوع'):tag('غير مدفوع','low'),
    '<button class="light" data-do="order" data-id="'+Number(o.id)+'">التفاصيل</button>'];
}
function bookRow(b){
  const qty=Number(b.quantity);
  return ['<div><b>'+E(b.title)+'</b><small>'+E(b.author)+'</small></div>',E(genreName(b.category)),
    tag(qty,qty===0?'zero':qty<3?'low':''),money(b.price),
    '<button class="light" data-do="edit" data-id="'+Number(b.id)+'">تعديل</button>'];
}
function render(){
  const {tab, orders, books, report}=state;
  const query=searchText($('#search').value),filter=$('#filter').value,sort=$('#sort').value;
  const open=orders.filter(o=>o.status==='pending').length;
  $('#badge').hidden=!open;$('#badge').textContent=open;
  const labels=['الطلب','المستعير','التاريخ','الحالة','الدفع','الإجراء'];
  let html='';
  if(tab==='overview'){
    $('#metrics').innerHTML=[
      ['طلبات جديدة',open,'orders'],['عناوين المكتبة',books.length,'books'],
      ['نسخ في المخزون',books.reduce((n,b)=>n+Number(b.quantity),0),'home'],
      ['طلبات غير مدفوعة',orders.filter(o=>o.payment_status==='unpaid').length,'chart']
    ].map(([label,n,symbol])=>'<div class="metric"><div class="row">'+icon(symbol)+'<small>'+label+'</small></div><strong>'+n+'</strong></div>').join('');
    html=table('أحدث الطلبات',labels,orders.map(orderRow),true)+
      graph('حركة الطلبات',Object.entries(statusNames).map(([key,title])=>[title,orders.filter(o=>o.status===key).length]));
  }else if(tab==='orders'){
    const rows=orders.filter(o=>('#'+o.id+' '+o.borrower?.name).toLowerCase().includes(query)&&
      (!filter||filter===o.status||filter===o.payment_status));
    rows.sort((a,b)=>sort==='old'?a.id-b.id:b.id-a.id);
    html=table('طلبات المكتبة',labels,rows.map(orderRow));
  }else if(tab==='books'){
    const rows=books.filter(b=>searchText([b.title,b.author,b.category?.name,b.category?.name_ar,b.category?.name_en,b.isbn].join(' ')).includes(query)&&
      (!filter||(filter==='out'?Number(b.quantity)===0:String(b.category_id)===filter)));
    rows.sort((a,b)=>sort==='title'?a.title.localeCompare(b.title,'ar'):sort==='quantity'?a.quantity-b.quantity:b.id-a.id);
    html=table('الفهرس والمخزون',['الكتاب','التصنيف','الكمية','السعر','الإجراء'],rows.map(bookRow));
  }else if(report){
    html=graph('عدد الطلبات حسب الحالة',report.orders.map(x=>[statusNames[x.status],x.total]))+
      graph('النسخ المرسلة والمستلمة',report.books.map(x=>[x.title,x.copies]))+
      table('كتب متأخرة ضمن طلبات الفترة',['الطلب','الكتاب','موعد الإرجاع','أيام التأخير'],report.overdue.map(x=>['#'+x.id,E(x.title),E(x.return_date),x.days]));
  }
  $('#data').innerHTML=html;$('#export').disabled=!report;
}
async function save(path,method,payload,message){
  await api(path,method,payload);
  dialog.close();await reloadData(message);
}
function editBook(book={}){
  const id=book.id;
  modal(id?'تعديل الكتاب':'إضافة كتاب','<form class="stack">'+
    '<label>عنوان الكتاب<input name="title" maxlength="255" value="'+E(book.title)+'" required></label>'+
    '<label>المؤلف<input name="author" maxlength="255" value="'+E(book.author)+'" required></label>'+
    '<label>التصنيف<select name="category_id" required>'+options([['','اختر التصنيف'],...state.categories.map(c=>[c.id,genreName(c)])],book.category_id)+'</select></label>'+
    '<div class="row"><label>السعر بالليرة<input type="number" step=".01" name="price" min="0" max="99999999.99" value="'+E(book.price)+'" required></label>'+
    '<label>عدد النسخ<input type="number" name="quantity" min="0" value="'+E(book.quantity)+'" required></label></div>'+
    '<label>ISBN<input name="isbn" pattern="[0-9]{9}[0-9X]|[0-9]{13}" maxlength="13" value="'+E(book.isbn)+'"></label>'+
    '<label>الوصف<textarea rows="3" name="description" required>'+E(book.description)+'</textarea></label>'+
    '<div class="row"><button>حفظ الكتاب</button>'+(id?'<button type="button" class="danger" id="remove">حذف الكتاب</button>':'')+'</div></form>');
  formHandler(values=>save(id?'books/'+id:'books',id?'PUT':'POST',values,'تمّ حفظ الكتاب.'));
  if(id)$('#remove').onclick=()=>{
    modal('تأكيد الحذف','<form class="stack"><p>هل تريد حذف «'+E(book.title)+'»؟ لن يُحذف كتاب مرتبط بطلبات.</p><button class="danger">حذف نهائي</button></form>');
    formHandler(()=>save('books/'+id,'DELETE',undefined,'تم حذف الكتاب.'));
  };
}
function editOrder(o){
  const next={pending:'preparing',preparing:'sent',sent:'received'}[o.status];
  const paid=o.payment_status==='paid';
  modal('الطلب #'+o.id,'<form class="stack"><div class="row">'+tag(statusNames[o.status],o.status)+tag(paid?'مدفوع':'غير مدفوع',paid?'':'low')+'</div>'+
    '<h3>'+E(o.borrower?.name)+' · <bdi>'+E(o.borrower?.phone)+'</bdi></h3>'+orderItems(o)+
    (next==='sent'?'<small>عند الإرسال تُخصم النسخ المطلوبة من المخزون مرة واحدة.</small>':'')+
    '<div class="row">'+(next?'<button type="button" id="advance">تغيير الحالة إلى '+statusNames[next]+'</button>':'')+
    '<button class="light" type="button" id="payment">'+(paid?'إلغاء تأكيد الدفع':'تأكيد الدفع')+'</button></div></form>');
  const update=async(path,data)=>{
    if(pending)return;
    pending=true;
    try{await save('orders/'+o.id+'/'+path,'PATCH',data,'تم تحديث الطلب #'+o.id);}
    catch(e){$('#modalError').textContent=e.message;}finally{pending=false;}
  };
  bindReturns(o);
  if(next)$('#advance').onclick=()=>{
    if(next==='preparing'||confirm(tr('تأكيد العملية؟')))update('status',{status:next});
  };
  $('#payment').onclick=()=>{if(confirm(tr('تأكيد العملية؟')))update('payment-status',{payment_status:paid?'unpaid':'paid'});};
}
$('#newCategory').onclick=()=>{
  modal('تصنيف جديد','<form class="stack"><label>اسم التصنيف<input name="name" required maxlength="100"></label><label>العربية<input required name="name_ar" maxlength="100"></label><label>English<input required name="name_en" maxlength="100"></label>'+categoryDescriptions({})+'<button>إضافة التصنيف</button></form>');
  formHandler(values=>{
    if(state.categories.some(c=>genreName(c)===values.name.trim()||c.name.toLowerCase()===values.name.trim().toLowerCase()))throw Error('هذا التصنيف موجود.');
    return save('categories','POST',values,'تمت إضافة التصنيف.');
  });
};
$('#newBook').onclick=()=>editBook();
$('#change').onclick=password;
$('#refreshData').onclick=()=>reloadData();
$('#logout').onclick=()=>logout().catch(e=>note(e.message,true));
$('#data').onclick=e=>{
  const btn=e.target.closest('[data-do]');
  if(!btn)return;
  const action=btn.dataset.do,id=Number(btn.dataset.id);
  if(action==='all')selectTab('orders');
  if(action==='edit')editBook(state.books.find(b=>b.id===id));
  if(action==='order')editOrder(state.orders.find(o=>o.id===id));
  if(action==='next'||action==='prev'){state.page+=action==='next'?1:-1;render();}
};
document.querySelectorAll('[data-tab]').forEach(b=>b.onclick=()=>selectTab(b.dataset.tab));
$('.filters').oninput=()=>{state.page=0;render();};
dates.onsubmit=e=>{e.preventDefault();report();};
const today=new Date(),start=new Date();
start.setDate(start.getDate()-29);
dates.elements.to.value=calendar(today);dates.elements.from.value=calendar(start);
$('#today').textContent=shortDate(today);
async function showWorkspace(){
  if(!user||user.role!=='owner')return;
  $('#login').hidden=true;$('#workspace').hidden=false;$('#user').textContent=user.name;
  selectTab('overview');await reloadData();
}
if(!$('#showcaseOwner'))loginForm($('#signin'),true,showWorkspace);
document.addEventListener('visibilitychange',()=>{
  if(!document.hidden && user?.role==='owner' && !dialog.open && !$('#refreshData').disabled)reloadData();
});
session().then(showWorkspace).catch(e=>$('#loginError').textContent=e.message);

if($('#showcaseOwner')){
  $('#showcaseOwner').onclick=async()=>{
    $('#showcaseOwner').disabled=true;
    try{await showcase('owner');refreshBadge();await showWorkspace();}
    catch(e){$('#loginError').textContent=e.message;}
    finally{$('#showcaseOwner').disabled=false;}
  };
}

// Mount the normal reader application, never the owner's identity or a borrower selected by ID.
// The two clients keep their own role-bound cookies and API checks.
const readerSpace = $('#readerSpace');
function openReaderSpace(){
  if(readerSpace.open || pending) return;
  const frame=document.createElement('iframe');
  frame.title=tr('واجهة المستعير');
  frame.src='/';
  frame.addEventListener('load',()=>{
    // A newly verified owner can land on /dashboard after signing up from the reader form.
    if(frame.contentWindow.location.pathname==='/dashboard')location.reload();
  });
  $('#readerMount').replaceChildren(frame);
  readerSpace.showModal();
}
document.querySelectorAll('[data-open-reader]').forEach(el=>el.addEventListener('click',openReaderSpace));
$('#backToDesk').onclick=()=>readerSpace.close();
readerSpace.addEventListener('close',()=>{
  $('#readerMount').replaceChildren();
  if(document.documentElement.lang!==lang()){location.reload();return;}
  if(user?.role==='owner')reloadData();
});
