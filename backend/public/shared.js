'use strict';
const $ = selector => document.querySelector(selector);
const dialog = $('#modal');
const E = value => String(value ?? '').replace(/[&<>"']/g, c =>
  ({'&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;'})[c]);
const categoriesAR = {Novels:'روايات', History:'تاريخ', Science:'علوم', Technology:'تقنية', Philosophy:'فلسفة', Poetry:'شعر', Biography:'سير ذاتية', Children:'أطفال', Arts:'فنون', Business:'أعمال'};
const category = name => Object.hasOwn(categoriesAR,name) ? categoriesAR[name] : name;
const statusNames = {pending:'بانتظار التحضير', preparing:'قيد التحضير', sent:'تم الإرسال', received:'مستلم'};
const money = value => new Intl.NumberFormat('en-US',{maximumFractionDigits:2}).format(value)+' ل.س';
const calendar = date => [date.getFullYear(),date.getMonth()+1,date.getDate()].map(n=>String(n).padStart(2,'0')).join('-');
const latin = value => value.replace(/[٠-٩۰-۹]/g,c=>String(c.charCodeAt(0)%16));
const shortDate = value => value ? new Date(value).toLocaleDateString(document.documentElement.lang==='en'?'en-GB':'ar-SY-u-nu-latn',{day:'numeric', month:'short',year:'numeric'}) : '—';
const icon = name => '<svg aria-hidden="true"><use href="#'+name+'"/></svg>';
const sessionKey = location.pathname.startsWith('/dashboard') ? 'waraq-owner' : 'waraq-reader';
let token = sessionStorage.getItem(sessionKey) || '', user = null;
let pending = false;
function clearSession(){
  sessionStorage.removeItem(sessionKey); token = ''; user = null;
}
async function api(path, method='GET', payload) {
  const headers = {'X-Waraq':sessionKey==='waraq-owner'?'owner':'borrower',Accept:'application/json','Content-Type':'application/json'};
  if(token) headers.Authorization = 'Bearer '+token;
  const response = await fetch('/api/'+path,{method,headers,body:JSON.stringify(payload),cache:'no-store',signal:AbortSignal.timeout(18000)})
    .catch(()=>{throw Error('تعذّر الاتصال بالخادم. تحقق من الشبكة وحاول مجدداً.');});
  const result = await response.json().catch(()=>null);
  if(response.status===401){
    clearSession(); location.reload(); throw Error('انتهت الجلسة. سجّل الدخول مجدداً.');
  }
  if(response.status===429) throw Error('محاولات متقاربة. انتظر قليلاً ثم أعد المحاولة.');
  if(!response.ok || !result){
    const error = Error(result?.message && /[ء-ي]/.test(result.message) ? result.message : 'تعذّر إتمام الطلب. تحقق من البيانات وأعد المحاولة.');
    error.status = response.status;
    throw error;
  }
  return result;
}
function modal(title,html,wide=false){
  $('#modalHeading').textContent=title;
  $('#modalError').textContent='';
  $('#body').innerHTML=html;
  dialog.classList.toggle('wide',wide);
  if(!dialog.open) dialog.showModal();
  dialog.scrollTop=0;
}
$('#close').onclick=()=>dialog.close();
dialog.addEventListener('cancel',e=>{if(pending)e.preventDefault();});
dialog.addEventListener('close',()=>{ $('#body').replaceChildren(); });
function formHandler(handler){
  $('#body form').onsubmit=async e=>{
    e.preventDefault();
    if(pending)return;
    const values=Object.fromEntries(new FormData(e.target));
    pending=true; $('#modalError').textContent='';
    const controls=[...dialog.querySelectorAll('button:not(:disabled)')];
    controls.forEach(b=>b.disabled=true);
    try { await handler(values); } catch(error){$('#modalError').textContent=error.message;}
    finally{pending=false;controls.forEach(b=>b.disabled=false);}
  };
}
async function logout(){
  await api('auth/logout','POST');
  clearSession(); location.reload();
}
function password(){
  const initial=user.needs_password;
  modal(initial?'تعيين كلمة المرور':'تغيير كلمة المرور','<form class="stack">'+
    (initial?'':'<label>كلمة المرور الحالية<input type="password" name="current_password" required autocomplete="current-password"></label>')+
    '<label>كلمة المرور الجديدة<input type="password" name="password" required minlength="8" maxlength="72" autocomplete="new-password"></label>'+
    '<label>تأكيد كلمة المرور<input name="password_confirmation" type="password" required minlength="8" maxlength="72" autocomplete="new-password"></label>'+
    '<small>استخدم ثمانية محارف على الأقل. سيتم تسجيل الخروج من الجلسات الأخرى.</small><button>حفظ كلمة المرور</button></form>');
  strength($('#body'));
  formHandler(async values=>{
    if(values.password!==values.password_confirmation)throw Error('كلمتا المرور غير متطابقتين.');
    if(values.password===values.current_password)throw Error('اختر كلمة مختلفة عن الحالية.');
    await api('auth/password','PATCH',values); user.needs_password=false;
    modal('تم الحفظ','<p>تم حفظ كلمة المرور بنجاح.</p>');
  });
}
function orderItems(order){
  const total=order.items.reduce((sum,i)=>sum+i.quantity*Number(i.unit_price??i.book?.price??0),0);
  return '<div class="stack">'+returnControls(order)+'<div class="line">الإجمالي · '+money(total)+'</div><p>'+E(order.delivery_address)+' · '+
    (order.payment_info==='cash'?'الدفع عند الاستلام':E(order.payment_info))+'</p></div>';
}

async function showcase(role){
  const result=await api('showcase/'+role,'POST');
  token=result.token;user=result.user;
  await storeBrowser(false);
}
