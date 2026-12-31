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
const shortDate = value => value ? new Date(value).toLocaleDateString('ar-SY-u-nu-latn',{day:'numeric', month:'short',year:'numeric'}) : '—';
const icon = name => '<svg aria-hidden="true"><use href="#'+name+'"/></svg>';
const sessionKey = location.pathname.startsWith('/dashboard') ? 'waraq-owner' : 'waraq-reader';
let token = sessionStorage.getItem(sessionKey) || '', user = null;
let pending = false;
function clearSession(){
  sessionStorage.removeItem(sessionKey); token = ''; user = null;
}
async function api(path, method='GET', payload) {
  const headers = {Accept:'application/json','Content-Type':'application/json'};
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
  formHandler(async values=>{
    if(values.password!==values.password_confirmation)throw Error('كلمتا المرور غير متطابقتين.');
    if(values.password===values.current_password)throw Error('اختر كلمة مختلفة عن الحالية.');
    await api('auth/password','PATCH',values); user.needs_password=false;
    modal('تم الحفظ','<p>تم حفظ كلمة المرور بنجاح.</p>');
  });
}
function loginForm(form,owner,onSuccess){
  let timer,loading=false;
  const phone=form.elements.phone, code=form.elements.code;
  const error=form.querySelector('#loginError'), actions=form.querySelector('#retries'), submit=form.querySelector('#submitLogin');
  const resend=form.querySelector('#resend'), edit=form.querySelector('#editPhone'), box=form.querySelector('#codeBox');
  function reset(){
    clearInterval(timer);phone.readOnly=false;code.required=false;code.value='';
    box.hidden=actions.hidden=true;submit.textContent='إرسال رمز الدخول';error.textContent='';phone.focus();
  }
  async function send(again=false){
    if(loading)return;
    error.textContent='';
    const number=latin(phone.value).replace(/[\s().-]/g,'');
    const verifying=!box.hidden&&!again;
    loading=true;submit.disabled=edit.disabled=true;
    const prior=submit.textContent;
    submit.textContent='لحظة من فضلك…';
    try{
      if(!/^\+?\d{8,15}$/.test(number))throw Error('تحقق من الرقم ومفتاح البلد.');
      if(!verifying){
        await api('auth/request-otp','POST',{phone:number});
        phone.readOnly=true;box.hidden=actions.hidden=false;code.required=true;code.value='';code.focus();
        clearInterval(timer);let remaining=60;
        resend.disabled=true;resend.textContent='إعادة الإرسال (60)';
        timer=setInterval(()=>{
          remaining--;resend.textContent=remaining?'إعادة الإرسال ('+remaining+')':'إعادة الإرسال';
          if(!remaining||!form.isConnected){clearInterval(timer);resend.disabled=false;}
        },1000);
        return;
      }
      const pin=latin(code.value.trim());
      if(!/^[0-9]{5}$/.test(pin))throw Error('أدخل الرمز المكوّن من خمسة أرقام.');
      const data=await api('auth/verify-otp','POST',{phone:number,code:pin});
      clearInterval(timer);
      token=data.token;user=data.user;
      if((user.role==='owner')!==owner){
        const destination=owner?'/':'/dashboard';
        sessionStorage.setItem(owner?'waraq-reader':'waraq-owner',token);location.assign(destination);return;
      }
      sessionStorage.setItem(sessionKey,token);form.reset();await onSuccess();
    }catch(err){error.textContent=err.message;}
    finally{
      loading=false;submit.disabled=edit.disabled=false;submit.textContent=box.hidden?prior:'تأكيد الرمز والدخول';
    }
  }
  form.onsubmit=e=>{e.preventDefault();send();};
  resend.onclick=()=>send(true);edit.onclick=reset;
  if(!owner)dialog.addEventListener('close',()=>clearInterval(timer),{once:true});
}
async function session(){
  if(token) user=(await api('auth/me')).user;
}
function orderItems(order){
  const total=order.items.reduce((sum,i)=>sum+i.quantity*Number(i.unit_price??i.book?.price??0),0);
  return '<div class="stack">'+order.items.map(i=>'<div class="line"><strong>'+E(i.book?.title)+' × '+Number(i.quantity)+
    '</strong><p>الإرجاع في '+E(String(i.return_date).split('T')[0])+'</p></div>').join('')+
    '<div class="line">الإجمالي · '+money(total)+'</div><p>'+E(order.delivery_address)+' · '+
    (order.payment_info==='cash'?'الدفع عند الاستلام':E(order.payment_info))+'</p></div>';
}

async function showcase(role){
  const result=await api('showcase/'+role,'POST');
  token=result.token;user=result.user;
  sessionStorage.setItem(sessionKey,token);
}
