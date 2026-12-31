'use strict';
const shelves=$('#shelves'), detail=$('#detail');
const state={books:[], categories:[], saved:[], cart:[], skipped:new Set(), mode:localStorage.getItem('view')||'front',
  favorite:false, active:0, genre:0, page:0, turn:0, address:'', loaded:false, syncing:false};
const byId=id=>state.books.find(b=>b.id===id)||state.saved.find(b=>b.id===id);
const inCart=id=>state.cart.find(i=>i.book_id===id);
const selected=()=>state.cart.filter(i=>!state.skipped.has(i.book_id));
const total=items=>money(items.reduce((sum,i)=>sum+Math.round(Number(i.book.price)*100)*i.quantity,0)/100);
const day=plus=>{const d=new Date();d.setDate(d.getDate()+plus);return calendar(d);};
const normalize=s=>String(s||'').toLowerCase().replace(/[\u064b-\u065fـ]/g,'').replace(/[أإآ]/g,'ا').replace(/ى/g,'ي');
const matches=()=>{
  const text=normalize($('#search').value.trim());
  return (state.favorite?state.saved:state.books).filter(b=>(!state.genre||b.category_id===state.genre)&&
    normalize([b.title,b.author,b.category?.name,category(b.category?.name)].join(' ')).includes(text));
};
const prefs=key=>{try {const items=JSON.parse(localStorage.getItem(key));return Array.isArray(items)?items:[];}catch{return [];}};
let noticeTimer;
function toast(message,action,callback){
  const box=$('#toast');
  clearTimeout(noticeTimer);
  box.hidden=false;box.textContent=message;
  if(action){
    const button=document.createElement('button');
    button.textContent=action;button.onclick=()=>{box.hidden=true;callback();};box.append(button);
  }
  noticeTimer=setTimeout(()=>box.hidden=true,4700);
}
function warn(e){
  if(dialog.open)$('#modalError').textContent=e.message;else toast(e.message);
}
function tone(value){
  document.documentElement.dataset.tone=value;
  document.querySelectorAll('.tone button').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.tone===value)));
  localStorage.setItem('tone',value);
}
function count(){
  $('#count').textContent=state.cart.reduce((n,i)=>n+i.quantity,0);
}
function persistGuest(){
  if(user)return;
  localStorage.setItem('guest-cart',JSON.stringify(state.cart.map(({book_id,quantity,return_date})=>({book_id,quantity,return_date}))));
  localStorage.setItem('guest-favorites',JSON.stringify(state.saved.map(b=>b.id)));
}
async function syncAccount(){
  const [cart, favorites]=await Promise.all([api('cart'),api('favorites')]);
  state.cart=cart.items;state.saved=favorites.books;
  // Import guest changes only after the account has been verified.
  const guest=prefs('guest-cart');
  for(const item of guest){
    const book=byId(item.book_id);
    if(!book||book.quantity<=0)continue;
    const existing=inCart(book.id);
    const line={book_id:book.id,quantity:Math.min(book.quantity,Math.max(existing?.quantity||0,item.quantity)),
      return_date:existing?.return_date||(item.return_date>=day(0)?item.return_date:day(14))};
    await api('cart/'+book.id,'PUT',line);
    state.cart=[{...line,book},...state.cart.filter(i=>i.book_id!==book.id)];
  }
  localStorage.removeItem('guest-cart');
  for(const id of prefs('guest-favorites')){
    if(!byId(id)||state.saved.some(b=>b.id===id))continue;
    await api('favorites/'+id,'PUT');state.saved.push(byId(id));
  }
  localStorage.removeItem('guest-favorites');
  $('#account span').textContent=user.name;
  count();
}
async function load(){
  shelves.setAttribute('aria-busy','true');
  try {
    await session();
    const [catalog,groups]=await Promise.all([api('books'),api('categories')]);
    state.books=catalog.books.sort((a,b)=>b.id-a.id);state.categories=groups.categories;
    if(user)await syncAccount();
    else{
      state.cart=prefs('guest-cart').map(i=>({...i,book:byId(i.book_id)})).filter(i=>i.book);
      state.saved=prefs('guest-favorites').map(byId).filter(Boolean);
    }
    state.loaded=true; count(); render();
  } catch(e) {
    shelves.innerHTML='<div class="empty">'+E(e.message)+' <button id="retry">إعادة المحاولة</button></div>';
    $('#retry').onclick=load;
  } finally{shelves.setAttribute('aria-busy','false');}
}
function pageSize(){
  const compact=innerWidth<=720, middle=innerWidth<=1180&&innerWidth>945;
  return {front:compact?6:middle?10:12,edges:compact?16:24,tree:12,turn:6}[state.mode];
}
function volume(book,spine=false){
  return '<button class="volume'+(book.id===state.active?' picked':'')+'" data-book="'+book.id+'" aria-label="'+
    E(book.title)+'" title="'+E(book.title+' · '+book.author)+'" aria-pressed="'+(book.id===state.active)+'">'+jacket(book,spine)+'</button>';
}
function render(){
  const list=matches(), size=pageSize(), pages=Math.max(1,Math.ceil(list.length/size));
  state.page=Math.min(state.page,pages-1);
  const items=list.slice(state.page*size,(state.page+1)*size);
  if(!items.some(b=>b.id===state.active))state.active=items[0]?.id||0;
  $('#summary').textContent=list.length+((list.length%100>=3&&list.length%100<=10)?' كتب':(list.length%100>=11?' كتاباً':' كتاب'));
  $('#heading').textContent=state.favorite?'رفّي المفضّل':'رفوف المكتبة';
  $('#browse').setAttribute('aria-pressed',String(!state.favorite));$('#favorites').setAttribute('aria-pressed',String(state.favorite));
  $('#genres').innerHTML=[{id:0,name:'الكل'},...state.categories].map(g=>'<button data-genre="'+g.id+'" aria-pressed="'+
    (g.id===state.genre)+'">'+E(category(g.name))+'</button>').join('');
  document.querySelectorAll('.views button').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.mode===state.mode)));
  $('#page').textContent=(state.page+1)+' من '+pages;
  $('#next').disabled=$('#prev').disabled=pages<=1;
  shelves.className='case '+state.mode;
  if(!items.length){
    if(!state.books.length&&!state.favorite&&!state.genre&&!$('#search').value){
      shelves.innerHTML='<div class="ledge">'+lamp()+'<div class="empty"><h2>أهلاً بك في وَرَق</h2><p>ستظهر هنا الكتب المتاحة للاستعارة.</p></div>'+sprig()+'</div>';
      detail.innerHTML='<h2>مكتبة جديدة</h2><p>أضف أول كتاب من لوحة صاحب المكتبة، ثم حدّث الرفوف.</p><button id="refreshBooks">تحديث الرفوف</button>';
      $('#refreshBooks').onclick=load;
      return;
    }
    shelves.innerHTML='<div class="empty">'+(state.favorite&&!state.saved.length?'اضغط على القلب لحفظ كتاب في رفّك.':'لا توجد كتب مطابقة حالياً.')+
      '<br><button data-reset>كلّ الكتب</button></div>';
    detail.innerHTML='<h2>وَرَق</h2><p>جرّب تصنيفاً آخر أو امسح البحث.</p>';return;
  }
  if(state.mode==='turn'){
    const group=Math.floor(state.page/4)*24;
    let rack=$('.rack');
    if(!rack){shelves.innerHTML='<div class="rack"></div>';rack=$('.rack');}
    rack.innerHTML=repeat(4,n=>'<div class="rack-face" style="--side-index:'+n+'" '+(n!==state.page%4?'inert':'')+'>'+
      list.slice(group+6*n,group+6*n+6).map(b=>volume(b)).join('')+'</div>');
    rack.style.setProperty('--angle',(-90*(state.page%4+state.turn*4))+'deg');
  }else if(state.mode==='tree'){
    shelves.innerHTML='<div class="trunk"></div>'+repeat(6,n=>'<div class="branch '+(n%2?'left':'')+'" style="--level:'+n+'">'+
      items.slice(n*2,n*2+2).map(b=>volume(b,true)).join('')+'</div>')+sprig()+lamp();
  }else{
    shelves.innerHTML=repeat(2,n=>{
      const row=items.slice(n*size/2,(n+1)*size/2).map(b=>volume(b,state.mode==='edges'));
      row.splice(n===0?Math.min(row.length,2):Math.max(0,row.length-2),0,n===0?lamp():sprig());
      return '<div class="ledge">'+row.join('')+'</div>';
    });
  }
  showDetails();
}
function showDetails(){
  const book=byId(state.active);
  if(!book)return;
  const liked=state.saved.some(b=>b.id===book.id);
  const qty=inCart(book.id)?.quantity||0;
  detail.innerHTML='<div class="between"><span class="genre-label">'+E(category(book.category?.name))+'</span>'+
    '<button class="save" aria-pressed="'+liked+'" aria-label="حفظ في رفّي" title="حفظ في رفّي">'+icon('heart')+'</button></div>'+
    '<button id="flip" title="اقلب الغلاف" aria-label="اقلب الغلاف">'+jacket(book)+'<span class="back">'+E(book.owner?.name||'مكتبة وَرَق')+
    '<br>'+E(category(book.category?.name))+'<br>رقم الكتاب '+book.id+'</span></button>'+
    '<div><h2>'+E(book.title)+'</h2><small>'+E(book.author)+'</small></div><p>'+E(book.description||'')+'</p>'+
    '<div class="foot"><div class="between"><b>'+money(book.price)+'</b><small>'+Number(book.quantity)+' نسخ متاحة</small></div>'+
    '<button id="add" '+(book.quantity<=0?'disabled':'')+'>'+icon('cart')+(book.quantity<=0?'نفدت النسخ':qty?'عرض السلة · '+qty:'أضف إلى السلة')+'</button></div>';
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches)$('#flip').animate([{transform:'translateY(6px) rotateY(-36deg)',opacity:.55},{transform:'none',opacity:1}],{duration:320,easing:'ease-out'});
  $('#flip').onclick=e=>e.currentTarget.classList.toggle('flipped');
  $('.save').onclick=async e=>{
    e.currentTarget.disabled=true;
    try{
      if(user)await api('favorites/'+book.id,liked?'DELETE':'PUT');
      state.saved=liked?state.saved.filter(b=>b.id!==book.id):[book,...state.saved];persistGuest();
      if(state.favorite)render();else showDetails();
      toast(liked?'أزيل الكتاب من رفّك':'أُضيف الكتاب إلى رفّك');
    }catch(err){showDetails();warn(err);}
  };
  $('#add').onclick=async e=>{
    if(qty)return cart();
    e.currentTarget.disabled=true;
    try{
      await updateLine(book,1,day(14));
      toast('أُضيف «'+book.title+'» إلى السلة','عرض السلة',cart);
    }catch(err){warn(err);}finally{showDetails();}
  };
}
function resetFilter(favorite=false){
  state.favorite=favorite;state.genre=state.page=state.turn=state.active=0;$('#search').value='';render();
}
function stepShelf(delta){
  const pages=Math.ceil(matches().length/pageSize());
  if(pages<2)return;
  const old=state.page%4;
  state.page=(state.page+delta+pages)%pages;
  if(delta===1&&old>state.page%4)state.turn++;
  if(delta===-1&&old<state.page%4)state.turn--;
  render();
  if(state.mode!=='turn'&&!matchMedia('(prefers-reduced-motion: reduce)').matches)
    shelves.animate([{opacity:.7,transform:'translateX('+delta*9+'px)'},{opacity:1,transform:'none'}],{duration:230});
}
async function updateLine(book,quantity,date){
  if(state.syncing)throw Error('انتظر حتى يكتمل تحديث السلة.');
  state.syncing=true;
  try{
    if((quantity&&quantity>book.quantity)||quantity<0)throw Error('الكمية المطلوبة غير متاحة.');
    const line={book_id:book.id,quantity,return_date:date};
    if(user)await api('cart/'+book.id,quantity?'PUT':'DELETE',quantity?line:undefined);
    const prior=inCart(book.id);
    if(!quantity){state.cart=state.cart.filter(i=>i!==prior);state.skipped.delete(book.id);}
    else if(prior)Object.assign(prior,line);else state.cart.unshift({...line,book});
    persistGuest();count();showDetails();
  }finally{state.syncing=false;}
}
function signIn(after){
  const enter=async()=>{
    await syncAccount();render();
    if(after)await after();else dialog.close();
  };
  if(document.body.dataset.showcase==='1'){
    modal('دخول العرض المحلي','<div class="stack"><p>جرّب الاستعارة ببيانات العرض على هذا الجهاز. للدخول برقمك افتح نسخة المكتبة المتصلة.</p><button id="demoReader">عرض محلي بحساب القارئ التجريبي</button></div>');
    const demo=$('#demoReader');
    demo.onclick=async()=>{
      demo.disabled=true;
      try{await showcase('borrower');await enter();}
      catch(e){warn(e);demo.disabled=false;}
    };
    demo.focus();
    return;
  }
  modal('تسجيل الدخول','<form class="stack"><p>نرسل رمز تحقق إلى موبايلك. إذا كان الرقم جديداً ننشئ حساب قارئ بعد التحقّق.</p>'+
    '<label>رقم الموبايل<input name="phone" type="tel" dir="ltr" required maxlength="32" autocomplete="tel" placeholder="+963 9•• ••• •••"></label>'+
    '<label id="codeBox" hidden>رمز التحقّق<input name="code" inputmode="numeric" dir="ltr" autocomplete="one-time-code" maxlength="5"></label>'+
    '<span id="loginError" class="error" role="alert"></span><button id="submitLogin">إرسال رمز الدخول</button>'+
    '<div class="row" id="retries" hidden><button type="button" class="light" id="resend">إعادة الإرسال</button><button type="button" class="link" id="editPhone">تغيير الرقم</button></div></form>');
  loginForm($('#body form'),false,enter);
  $('#body input').focus();
}
function cart(){
  $('#toast').hidden=true;
  if(!state.cart.length){
    modal('سلّة الاستعارة','<div class="stack"><p>سلّتك فارغة. اختر كتاباً من الرفوف لإضافته.</p><button id="keep">تصفّح المكتبة</button></div>');
    $('#keep').onclick=()=>dialog.close();return;
  }
  const lines=selected(),all=lines.length===state.cart.length;
  const valid=lines.length>0&&lines.every(i=>i.quantity<=i.book.quantity&&i.return_date>=day(0));
  modal('سلّة الاستعارة','<div class="stack"><div class="between"><label class="check"><input id="all" type="checkbox" '+(all?'checked':'')+'>تحديد الكل</label>'+
    '<button class="link" id="keep">متابعة التصفّح</button></div>'+
    state.cart.map(i=>'<div class="item" data-id="'+i.book_id+'"><input aria-label="تحديد '+E(i.book.title)+'" type="checkbox" '+(!state.skipped.has(i.book_id)?'checked':'')+'>'+
      jacket(i.book)+'<div><strong>'+E(i.book.title)+'</strong><p>'+money(i.quantity*i.book.price)+'</p><div class="row step">'+
      '<button class="light" data-step="-1" aria-label="إنقاص الكمية" '+(i.quantity<=1||!i.book.quantity?'disabled':'')+'>−</button><b>'+i.quantity+'</b>'+
      '<button class="light" data-step="1" aria-label="زيادة الكمية" '+(i.quantity>=i.book.quantity?'disabled':'')+'>+</button></div>'+
      (i.quantity>i.book.quantity?'<span class="error">المتاح '+Number(i.book.quantity)+'</span>':'')+'</div><div><label>موعد الإرجاع<input type="date" min="'+day(0)+'" value="'+E(i.return_date)+'"></label>'+
      '<button class="danger" data-remove>إزالة</button></div></div>').join('')+
    '<div class="between checkout"><b>الإجمالي · '+total(lines)+'</b><button id="review" '+(valid?'':'disabled')+'>متابعة الطلب ('+lines.length+')</button></div></div>',true);
  $('#keep').onclick=()=>dialog.close();
  $('#all').onchange=e=>{state.skipped=new Set(e.target.checked?[]:state.cart.map(i=>i.book_id));cart();};
  $('#review').onclick=review;
  document.querySelectorAll('.item').forEach(row=>{
    const i=inCart(Number(row.dataset.id));
    const change=async(q,d)=>{
      try{await updateLine(i.book,q,d);if(dialog.open)cart();}
      catch(e){if(dialog.open)cart();warn(e);}
    };
    row.querySelector('[type=checkbox]').onchange=e=>{if(e.target.checked)state.skipped.delete(i.book_id);else state.skipped.add(i.book_id);cart();};
    row.querySelector('[type=date]').onchange=e=>{
      if(!e.target.value||e.target.value<day(0)){e.target.value=i.return_date;warn(Error('اختر تاريخ اليوم أو تاريخاً لاحقاً.'));return;}
      change(i.quantity,e.target.value);
    };
    row.querySelectorAll('[data-step]').forEach(b=>b.onclick=()=>change(Math.max(1,Math.min(i.book.quantity,i.quantity+Number(b.dataset.step))),i.return_date));
    row.querySelector('[data-remove]').onclick=()=>change(0,i.return_date);
  });
}
function review(){
  const lines=selected();
  if(!lines.length||state.syncing)return;
  const groups=new Set(lines.map(i=>i.book.owner_id));
  modal('مراجعة الطلب','<form class="stack">'+lines.map(i=>'<div class="between"><b>'+E(i.book.title)+' × '+i.quantity+'</b><small>إرجاع '+E(i.return_date)+'</small><b>'+money(i.book.price*i.quantity)+'</b></div>').join('')+
    (groups.size>1?'<p>ستُقسّم الكتب إلى '+groups.size+' طلبات، طلب لكل مكتبة.</p>':'')+
    '<label>عنوان التسليم<textarea name="address" required rows="2" maxlength="500" placeholder="المدينة، الحي، الشارع ورقم البناء">'+E(state.address)+'</textarea></label>'+
    '<div class="between line"><span>الدفع نقداً عند الاستلام</span><strong>'+total(lines)+'</strong></div>'+
    '<div class="row"><button id="back" class="light" type="button">تعديل السلة</button><button id="confirm">'+(user?'تأكيد الطلب':'تسجيل الدخول للمتابعة')+'</button></div></form>',true);
  $('#back').onclick=cart;
  formHandler(async values=>{
    state.address=values.address.trim();
    if(!state.address)throw Error('أدخل عنوان التسليم.');
    if(!user){signIn(cart);return;}
    const items=lines.map(i=>({book_id:i.book_id,quantity:i.quantity,return_date:i.return_date,unit_price:i.book.price}));
    let result;
    try{
      result=await api('orders','POST',{items,from_cart:true,delivery_address:state.address,payment_info:'cash'});
    }catch(e){
      if([409,422].includes(e.status)){
        await syncAccount();cart();showDetails();
      }
      throw e;
    }
    const ordered=new Set(items.map(i=>i.book_id));
    state.cart=state.cart.filter(i=>!ordered.has(i.book_id));count();showDetails();state.address='';
    modal('وصل طلبك للمكتبة','<div class="stack"><h3>'+result.order_ids.map(id=>'#'+Number(id)).join(' · ')+'</h3><p>يمكنك متابعة الحالة ومواعيد الإرجاع من طلباتي.</p><button id="track">متابعة الطلب</button></div>');
    $('#track').onclick=orders;
  });
}
async function orders(){
  if(!user)return signIn(orders);
  try{
    const rows=(await api('orders')).orders;
    modal('طلباتي','<div class="stack">'+(rows.map(o=>'<details><summary>طلب #'+Number(o.id)+' · '+E(statusNames[o.status])+
      ' · '+(o.payment_status==='paid'?'مدفوع':'غير مدفوع')+'</summary>'+orderItems(o)+'</details>').join('')||'<p>لا توجد طلبات بعد.</p>')+'</div>',true);
  }catch(e){warn(e);}
}
async function alerts(){
  if(!user)return signIn(alerts);
  try{
    const rows=(await api('alerts')).alerts;
    modal('التنبيهات','<div class="stack">'+(rows.map(i=>'<div><b>'+E(i.title)+'</b><p>'+E(i.return_date)+' · '+
      (i.days===0?'الإرجاع اليوم':(i.days<0?'أيام التأخير ':'الأيام المتبقية ')+Math.abs(i.days))+'</p></div>').join('')||'<p>لا توجد تنبيهات حالياً.</p>')+'</div>');
  }catch(e){warn(e);}
}
function account(){
  if(!user)return signIn();
  modal('حسابي','<div class="stack"><h3>'+E(user.name)+'</h3><b dir="ltr">'+E(user.phone)+'</b>'+
    '<button id="password">'+(user.needs_password?'تعيين كلمة المرور':'تغيير كلمة المرور')+'</button><button class="light" id="logout">تسجيل الخروج</button></div>');
  $('#password').onclick=password;$('#logout').onclick=()=>logout().catch(warn);
}
$('#account').onclick=account;$('#orders').onclick=orders;$('#alerts').onclick=alerts;$('#bag').onclick=cart;
$('#browse').onclick=()=>resetFilter();$('#favorites').onclick=()=>resetFilter(true);
$('#search').oninput=()=>{state.page=state.turn=0;render();};
$('#genres').onclick=e=>{if(e.target.dataset.genre!==undefined){state.genre=Number(e.target.dataset.genre);state.page=state.turn=0;render();}};
$('.views').onclick=e=>{
  const btn=e.target.closest('button');
  if(!btn)return;
  state.mode=btn.dataset.mode;state.turn=0;
  state.page=Math.max(0,Math.floor(matches().findIndex(b=>b.id===state.active)/pageSize()));
  localStorage.setItem('view',state.mode);render();
};
$('.tone').onclick=e=>{if(e.target.dataset.tone)tone(e.target.dataset.tone);};
shelves.onclick=e=>{
  if(e.target.closest('[data-reset]'))return resetFilter();
  const b=e.target.closest('[data-book]');if(!b)return;
  state.active=Number(b.dataset.book);
  document.querySelectorAll('.volume').forEach(v=>{v.classList.toggle('picked',v===b);v.setAttribute('aria-pressed',String(v===b));});
  showDetails();
  if(innerWidth<=945)detail.scrollIntoView({block:'nearest'});
};
$('#next').onclick=()=>stepShelf(1);$('#prev').onclick=()=>stepShelf(-1);
let drag;
shelves.addEventListener('pointerdown',e=>{drag=e.clientX;});
shelves.addEventListener('pointerup',e=>{if(drag!==undefined&&Math.abs(e.clientX-drag)>70)stepShelf(e.clientX>drag?1:-1);drag=undefined;});
document.addEventListener('keydown',e=>{
  if(dialog.open||e.target.matches('input,textarea,select'))return;
  if(e.key==='ArrowLeft')stepShelf(1);if(e.key==='ArrowRight')stepShelf(-1);
});
let resizeTimer;
window.onresize=()=>{clearTimeout(resizeTimer);resizeTimer=setTimeout(()=>{if(state.loaded)render();},140);};
tone(localStorage.getItem('tone')||'night');load();
