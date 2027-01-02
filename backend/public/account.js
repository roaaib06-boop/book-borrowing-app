'use strict';
const onDesk=location.pathname.startsWith('/dashboard');
let client={},restored;
const lang=()=>localStorage.getItem('waraq-language')||'ar';
const checked=yes=>yes?' checked':'';
const opt=(pairs,v)=>pairs.map(([k,t])=>'<option value="'+E(k)+'"'+(String(k)===String(v)?' selected':'')+'>'+E(t)+'</option>').join('');
const action=(id,label,style='light')=>'<button type="button" class="'+style+'" id="'+id+'">'+label+'</button>';
const issue=e=>{if(dialog.open)$('#modalError').textContent=e.message;else if(onDesk)note(e.message,true);else toast(e.message);};
const guarded=fn=>async e=>{
  const b=e?.currentTarget;
  if(b?.disabled||pending)return;
  if(b)b.disabled=true;
  try{await fn(e);}catch(e){issue(e);}finally{if(b)b.disabled=false;}
};
function click(id,fn){const b=$('#'+id);if(b)b.onclick=guarded(fn);}
const current='<label>كلمة المرور الحالية<input required type="password" maxlength="72" name="current_password" autocomplete="current-password"></label>';
const createPassword='<label>كلمة المرور الجديدة<input name="password" type="password" minlength="8" maxlength="72" required autocomplete="new-password"></label><label>تأكيد كلمة المرور<input name="password_confirmation" type="password" minlength="8" maxlength="72" required autocomplete="new-password"></label>';
function strength(root){
  const fields=[...root.querySelectorAll('input[type=password]')];
  if(!fields.length)return;
  const last=fields.at(-1);
  last.parentElement.insertAdjacentHTML('afterend','<label class="tick"><input type="checkbox" class="reveal">إظهار كلمة المرور</label>');
  root.querySelector('.reveal').onchange=e=>fields.forEach(f=>f.type=e.target.checked?'text':'password');
  const p=root.querySelector('[autocomplete=new-password]');
  if(!p)return;
  p.insertAdjacentHTML('afterend','<meter aria-label="قوة كلمة المرور" min="0" max="4"></meter>');
  const check=()=>{
    const s=p.value;
    p.nextElementSibling.value=s.length<8?0:1+Number(s.length>=12)+Number(/\d/.test(s))+Number(/[^\p{L}\d]/u.test(s));
    last.setCustomValidity(last.value&&last.value!==s?(lang()==='en'?'Passwords do not match':'كلمتا المرور غير متطابقتين.'):'');
  };
  p.oninput=last.oninput=check;
}
async function storeBrowser(remember){
  await api('auth/browser','POST',{remember});sessionStorage.removeItem(sessionKey);token='';
}
async function session(){
  if(!restored)restored=api('client').catch(e=>{restored=null;throw e;});
  client=await restored;
  user=client.user;
  if(user && token)await storeBrowser(false);
  if(!user)clearSession();
  applyPreferences();
}
function applyPreferences(){
  if(!user)return;
  const p=user.preferences||{};
  if(p.size)document.documentElement.style.setProperty('--reading-size',p.size+'%');
  if(onDesk)document.documentElement.dataset.deskTone=p.tone||'sage';
  else if(p.tone)tone(p.tone);
  if(!localStorage.getItem('waraq-language')&&p.lang&&p.lang!==lang()){localStorage.setItem('waraq-language',p.lang);location.reload();}
  refreshBadge();
}
function countdown(b,sec=60){
  clearInterval(b.countdownId);
  b.disabled=true;
  const tick=()=>{b.textContent=(lang()==='en'?'Resend':'إعادة الإرسال')+(sec?' ('+sec+')':'');};
  tick();
  const t=b.countdownId=setInterval(()=>{sec--;tick();if(!b.isConnected||!sec){clearInterval(t);b.disabled=false;}},1000);
}
function loginForm(form,owner,onSuccess){
  const phone=form.elements.phone,err=form.querySelector('#loginError'),submit=form.querySelector('#submitLogin');
  let busy=false,mode='password',waiting=false,ticket='',clock;
  const modes=[['otp','رمز لمرة واحدة'],['password','كلمة المرور'],...(!owner?[['create','إنشاء حساب'],['reactivate','إعادة التفعيل']]:[]),['mail','استعادة بالبريد'],['reset','استعادة عبر SMS']];
  phone.parentElement.insertAdjacentHTML('beforebegin','<label>طريقة الدخول<select name="mode">'+opt(modes,mode)+'</select></label>');
  const box=form.querySelector('#codeBox'), retries=form.querySelector('#retries'),code=form.elements.code;
  box.insertAdjacentHTML('beforebegin','<div class="stack" id="creds"></div>');
  box.insertAdjacentHTML('afterend','<div class="stack" id="resetArea"></div><label class="tick"><input type="checkbox" name="remember">تذكرني على هذا الجهاز لمدة 14 يوماً</label>'+
    (owner?'':'<details><summary>الشروط وسياسة الخصوصية</summary><p>'+policyText+'</p></details><label class="tick"><input type="checkbox" name="consent" required>أوافق على الشروط وسياسة الخصوصية</label>'));
  const google=()=>{if(client.google&&!form.querySelector('.google'))submit.insertAdjacentHTML('afterend','<a class="google" href="/api/google/start?owner='+(owner?1:0)+'">Google · دخول ببريد موثّق مسبقاً</a>');};
  if(restored)restored.then(google).catch(()=>{});else queueMicrotask(()=>restored?.then(google).catch(()=>{}));
  const select=form.elements.mode,creds=form.querySelector('#creds'),extra=form.querySelector('#resetArea');
  submit.insertAdjacentHTML('afterend',action('forgot','نسيت كلمة المرور؟','link'));
  const forgot=form.querySelector('#forgot');
  forgot.onclick=()=>{if(!busy){select.value='mail';reset();creds.querySelector('input').focus();}};
  function reset(){
    clearInterval(clock);ticket='';
    const resend=form.querySelector('#resend');
    clearInterval(resend.countdownId);resend.disabled=resend.hidden=false;resend.textContent='إعادة الإرسال';
    form.querySelector('#editPhone').textContent=select.value==='mail'?'تغيير البريد':'تغيير الرقم';
    mode=select.value;waiting=false;err.textContent=code.value=extra.innerHTML='';
    phone.readOnly=select.disabled=code.required=false;box.hidden=retries.hidden=true;
    const mail=mode==='mail';
    phone.parentElement.hidden=mail;phone.required=!mail;
    code.maxLength=mail?6:5;code.disabled=false;
    forgot.hidden=mode!=='password';
    for(const key of ['consent','remember']){
      const el=form.elements[key];if(el){el.disabled=mail;el.parentElement.hidden=mail;}
    }
    creds.hidden=false;
    const emailField='<label>البريد الإلكتروني<input type="email" dir="ltr" name="email" required autocomplete="email" maxlength="254"></label>';
    creds.innerHTML=mail?emailField+'<small>'+(client.email?'أدخل البريد الموثّق لحسابك.':'خدمة البريد غير مفعّلة على الخادم.')+'</small>'+action('viaPhone','استعادة عبر SMS','link'):mode==='create'?emailField+'<label>الاسم<input name="name" maxlength="100" required autocomplete="name"></label>'+createPassword:
      mode==='password'||mode==='reactivate'?'<label>كلمة المرور<input name="password" type="password" maxlength="72" autocomplete="current-password" '+(mode==='password'?'required':'')+'></label>':'';
    if(mail)creds.querySelector('#viaPhone').onclick=()=>{if(!busy){select.value='reset';reset();}};
    strength(creds);
    submit.textContent=mail?'إرسال رمز الاستعادة':mode==='password'?'تسجيل الدخول':'إرسال رمز الدخول';
  }
  async function finish(data){
    if(data.reset){select.value='password';reset();err.textContent='تم الحفظ. سجّل الدخول بكلمة المرور الجديدة.';return;}
    token=data.token;user=data.user;await storeBrowser(form.elements.remember.checked);client.user=user;
    if((user.role==='owner')!==owner){location.assign(owner?'/':'/dashboard');return;}
    applyPreferences();form.reset();await onSuccess();
    if(user?.pending_email && client.email && !user.needs_password && !dialog.open){
      if(owner)identity('email');
      else dialog.addEventListener('close',()=>identity('email'),{once:true});
    }
  }
  async function send(again=false){
    if(busy)return;
    busy=submit.disabled=select.disabled=true;err.textContent='';
    const number=latin(phone.value).replace(/[\s().-]/g,'');
    const data={phone:number,existing_only:true,purpose:['reset','reactivate'].includes(mode)?mode:'login'};
    try{
      if(mode==='mail'){
        const input=creds.querySelector('input'),email=input.value.trim();
        if(ticket){
          const payload={email,ticket,password:extra.querySelector('[name=password]').value,password_confirmation:extra.querySelector('[name=password_confirmation]').value};
          await finish(await api('auth/recovery/complete','POST',payload));return;
        }
        if(waiting&&!again){
          const result=await api('auth/recovery/verify','POST',{email,code:latin(code.value.trim())});
          ticket=result.ticket;clearInterval(clock);box.hidden=code.disabled=creds.hidden=true;
          form.querySelector('#resend').hidden=true;
          extra.innerHTML='<small>اختر كلمة مرور خلال خمس دقائق.</small>'+createPassword;strength(extra);
          submit.textContent='حفظ كلمة المرور';extra.querySelector('input').focus();return;
        }
        const result=await api('auth/recovery/request','POST',{email});
        waiting=select.disabled=input.readOnly=code.required=true;
        box.hidden=retries.hidden=false;code.value='';code.focus();
        const resend=form.querySelector('#resend');resend.hidden=false;countdown(resend,result.retry_after);
        submit.textContent='تأكيد الرمز';
        extra.innerHTML='<small>إذا كان البريد موثّقاً، سيصلك رمز من ستة أرقام.</small><bdi dir="ltr"></bdi>';
        const end=Date.now()+result.expires_in*1000;
        const tick=()=>{const n=Math.max(0,Math.ceil((end-Date.now())/1000));
          extra.querySelector('bdi').textContent=Math.floor(n/60)+':'+String(n%60).padStart(2,'0');
          if(!n||!extra.isConnected)clearInterval(clock);};
        clearInterval(clock);clock=setInterval(tick,1000);tick();return;
      }
      if(!/^(?:\+|00)?[0-9]{8,15}$/.test(number))throw Error('تحقق من الرقم ومفتاح البلد.');
      if(waiting&&!again){
        data.code=latin(code.value.trim());data.consent=!!form.elements.consent?.checked;
        if(!/^[0-9]{5}$/.test(data.code))throw Error('أدخل الرمز المكوّن من خمسة أرقام.');
        if(mode==='reset')Object.assign(data,{password:extra.querySelector('[name=password]').value,password_confirmation:extra.querySelector('[name=password_confirmation]').value});
        await finish(await api('auth/verify-otp','POST',data));return;
      }
      if(mode==='create')Object.assign(data,{name:form.elements.namedItem('name').value,email:form.elements.email.value,password:form.elements.password.value,password_confirmation:form.elements.password_confirmation.value});
      if(mode==='password'||mode==='reactivate')data.password=form.elements.password.value;
      const result=await api(mode==='create'?'auth/register':mode==='password'?'auth/sign-in':'auth/request-otp','POST',data);
      if(result.token){await finish(result);return;}
      if(!waiting&&mode==='reset'){extra.innerHTML=createPassword;strength(extra);}
      waiting=phone.readOnly=select.disabled=code.required=creds.hidden=true;
      box.hidden=retries.hidden=false;code.value='';code.focus();
      submit.textContent='تأكيد الرمز والدخول';
      countdown(form.querySelector('#resend'));
    }catch(e){err.textContent=e.message;}
    finally{busy=submit.disabled=false;select.disabled=waiting;}
  }
  select.onchange=reset;form.onsubmit=e=>{e.preventDefault();send();};
  form.querySelector('#resend').onclick=()=>send(true);form.querySelector('#editPhone').onclick=()=>{if(busy)return;reset();(mode==='mail'?creds.querySelector('input'):phone).focus();};reset();
}
const policyText='نستخدم رقمك للتحقق وعنوانك لتوصيل الكتب. ترى المكتبة بيانات الطلب والتواصل، وتبقى ملاحظاتك خاصة. لا تُنشر مراجعتك إلا باختيارك. تلتزم بالإرجاع في الموعد والدفع عند الاستلام. يحتفظ السجل المالي بعد الحذف ببيانات غير معرّفة.';
function profile(){
  if(!user)return signIn();
  const p=user.preferences||{};
  const ready=!client.showcase&&!user.needs_password;
  modal('الملف الشخصي','<form class="stack"><div class="profile-head">'+
    '<img class="portrait" alt="" '+(user.avatar?'src="'+E(user.avatar)+'"':'hidden')+'><div><h3>'+E(user.name)+'</h3><bdi>'+E(user.phone)+'</bdi><p>'+E(user.email||user.pending_email||'')+'</p></div></div>'+
    (user.pending_email?'<small>وثّق بريدك لتفعيل استعادة كلمة المرور بالبريد.</small>':'')+
    '<label>صورة الحساب<input id="portrait" type="file" accept="image/png,image/jpeg,image/webp"></label>'+action('noPhoto','إزالة الصورة','link')+
    '<label>الاسم<input name="name" required maxlength="100" value="'+E(user.name)+'"></label>'+
    (onDesk?'':'<label>عنوان التسليم<input name="address" maxlength="500" value="'+E(user.address)+'"></label>')+
    '<div class="grid2"><label>اللغة<select name="language">'+opt([['ar','العربية'],['en','English']],lang())+'</select></label>'+
    '<label>حجم الخط<select name="size">'+opt([100,110,120].map(v=>[v,v+'%']),p.size||100)+'</select></label>'+
    (onDesk?'<label>مظهر اللوحة<select name="tone">'+opt([['sage','نهاري'],['night','ليلي'],['rose','وردي']],p.tone||'sage')+'</select></label>':'<label>إضاءة المكتبة<select name="tone">'+opt([['night','ليل دافئ'],['sage','أخضر هادئ'],['rose','وردي']],document.documentElement.dataset.tone)+'</select></label><label>هدف القراءة السنوي<input type="number" name="goal" value="'+Number(p.goal||12)+'" min="1" max="999" required></label>')+'</div>'+
    '<label class="tick"><input type="checkbox" name="notifications"'+checked(p.notifications!==false)+'>تفعيل الإشعارات</label>'+
    '<label class="tick"><input type="checkbox" name="history"'+checked(p.history!==false)+'>حفظ سجل البحث والمشاهدة</label><button>حفظ التغييرات</button></form>'+
    '<hr><div class="grid2">'+action('password',user.needs_password?'تعيين كلمة المرور':'تغيير كلمة المرور')+action('sessions','الأجهزة والجلسات')+
    (ready?action('phoneEdit','تغيير الهاتف')+action('emailEdit','توثيق البريد')+action('double',user.two_factor?'إيقاف التحقق بخطوتين':'تفعيل التحقق بخطوتين'):'')+
    (!onDesk?action('myWork','مساحة الموظف'):'')+
    action('clearData','مسح البيانات المحلية')+action('logOut','تسجيل الخروج')+
    (!onDesk&&ready?action('closeMe','تعطيل أو حذف الحساب','danger'):'')+'</div>'+
    (!client.showcase&&user.needs_password?'<small>عيّن كلمة مرور لإدارة حماية حسابك.</small>':'')+'<details><summary>الشروط وسياسة الخصوصية</summary>'+policyText+'</details>');
  if(!onDesk)click('myWork',staffSpace);
  let avatar=user.avatar||null;
  $('#portrait').onchange=async e=>{
    const f=e.target.files[0];if(!f)return;
    try{
      if(f.size>8000000||!/^image\/(png|jpeg|webp)$/.test(f.type))throw Error();
      const img=await createImageBitmap(f),c=document.createElement('canvas'),s=Math.min(img.width,img.height);
      c.width=c.height=160;c.getContext('2d').drawImage(img,(img.width-s)/2,(img.height-s)/2,s,s,0,0,160,160);
      img.close();avatar=c.toDataURL('image/jpeg',.78);$('.portrait').src=avatar;$('.portrait').hidden=false;
    }catch{issue(Error('اختر صورة صالحة أصغر من 8 ميغابايت.'));}
  };
  click('noPhoto',()=>{avatar=null;$('.portrait').hidden=true;$('#portrait').value='';});
  formHandler(async v=>{
    const preferences={lang:v.language,size:v.size,notifications:!!v.notifications,history:!!v.history};
    preferences.tone=v.tone;
    if(!onDesk)preferences.goal=Number(v.goal);
    user=(await api('profile','PATCH',{name:v.name,address:v.address,avatar,preferences})).user;
    if(!v.history)localStorage.removeItem('history-'+user.id);
    localStorage.setItem('waraq-language',v.language);location.reload();
  });
  click('logOut',logout);click('password',password);click('sessions',sessions);
  click('emailEdit',()=>identity('email'));click('phoneEdit',()=>identity('phone'));
  click('closeMe',()=>sensitive(false));click('double',()=>sensitive(true));
  click('clearData',()=>{
    if(!confirm(tr('مسح البيانات المحلية؟')))return;
    for(const k of ['history-'+user.id,'history-guest','guest-cart','guest-favorites','view','tone','intro'])localStorage.removeItem(k);
    location.reload();
  });
}
async function sessions(){
  const data=await api('sessions');
  modal('الأجهزة والجلسات','<div class="stack">'+data.sessions.map(s=>'<div class="line"><small dir="ltr">'+E(s.name)+'</small><p>'+shortDate(s.last_used_at||s.created_at)+'</p>'+
    (s.id===data.current?'هذا الجهاز':action('end'+s.id,'إنهاء الجلسة'))+'</div>').join('')+action('endAll','تسجيل الخروج من كل الأجهزة','danger')+'</div>');
  data.sessions.forEach(s=>click('end'+s.id,async()=>{await api('sessions','DELETE',{id:s.id});await sessions();}));
  click('endAll',async()=>{if(confirm(tr('تسجيل الخروج من كل الأجهزة؟'))){await api('sessions','DELETE',{all:true});clearSession();location.reload();}});
}
function identity(kind){
  const email=kind==='email';
  if(email&&!client.email)return modal('توثيق البريد','<p>خدمة البريد غير مفعّلة على الخادم.</p>');
  modal(email?'توثيق البريد':'تغيير الهاتف','<form class="stack">'+current+'<label>'+(email?'البريد الإلكتروني':'رقم الموبايل')+'<input required type="'+(email?'email':'tel')+'" name="'+kind+'"></label><label hidden id="pin">رمز التحقّق<input name="code" inputmode="numeric" maxlength="'+(email?6:5)+'"></label><button id="submitCode">إرسال الرمز</button></form>');
  if(email)$('#body [name=email]').value=user.pending_email||user.email||'';
  strength($('#body'));
  formHandler(async v=>{
    const data=await api('profile/'+kind,'POST',v);
    if(data.user){user=data.user;profile();return;}
    $('#pin').hidden=false;$('#pin input').required=true;$('#submitCode').textContent='تأكيد الرمز';
  });
}
function sensitive(two){
  modal(two?'التحقق بخطوتين':'تعطيل أو حذف الحساب','<form class="stack">'+current+(two?'<p>يتطلب الدخول كلمة المرور ورمز الهاتف. استخدم طريقة كلمة المرور.</p>':'<label>الإجراء<select name="action"><option value="disable">تعطيل مؤقت</option><option value="delete">حذف نهائي</option></select></label><p>'+policyText+'</p>')+'<button class="danger">تأكيد</button></form>');
  formHandler(async v=>{
    if(!confirm(tr('تأكيد العملية؟')))return;
    await api('profile',two?'PATCH':'DELETE',two?{...v,two_factor:!user.two_factor}:v);
    if(!two){localStorage.removeItem('history-'+user.id);clearSession();}
    location.reload();
  });
}
