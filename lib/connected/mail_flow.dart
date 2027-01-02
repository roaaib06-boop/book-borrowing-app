part of '../connected_library.dart';

class _MailFlow extends StatefulWidget {
  const _MailFlow(this.api,{this.verify=false});
  final LendingApi api;
  final bool verify;
  @override
  State<_MailFlow> createState()=>_MailFlowState();
}

class _MailFlowState extends State<_MailFlow> {
  final form=GlobalKey<FormState>();
  late final email=TextEditingController(text:widget.verify?
    (widget.api.profile['pending_email']??widget.api.profile['email']):null);
  final pin=TextEditingController(),pass=TextEditingController(),repeat=TextEditingController();
  String? ticket,error;
  bool busy=false,sent=false;
  int remaining=0,resendIn=0;
  Timer? timer;

  @override
  void dispose(){
    timer?.cancel();
    for(final c in [email,pin,pass,repeat]){c.dispose();}
    super.dispose();
  }

  void startTimer(int seconds){
    timer?.cancel();
    remaining=seconds;
    final start=DateTime.now();
    resendIn=60;
    timer=Timer.periodic(const Duration(seconds:1),(timer){
      final elapsed=DateTime.now().difference(start).inSeconds;
      if(!mounted||elapsed>=seconds)timer.cancel();
      if(mounted){setState((){
        remaining=(seconds-elapsed).clamp(0,seconds).toInt();
        resendIn=60-elapsed;
      });}
    });
  }

  Future<void> submit({bool resend=false})async{
    if(busy||(!resend&&!form.currentState!.validate()))return;
    setState((){busy=true;error=null;});
    final body=<String,dynamic>{'email':email.text.trim()};
    if(sent&&!resend&&ticket==null)body['code']=pin.text.trim();
    try{
      if(widget.verify){
        body['current_password']=pass.text;
        if(await widget.api.verifyEmail(body)){
          if(mounted)Navigator.pop(context,true);
          return;
        }
      }else if(ticket!=null){
        await widget.api.recovery('complete',{...body,'ticket':ticket,'password':pass.text,'password_confirmation':repeat.text});
        if(mounted)Navigator.pop(context,true);
        return;
      }else if(sent&&!resend){
        final data=await widget.api.recovery('verify',body);
        if(!mounted)return;
        ticket=data['ticket'] as String;
        pin.clear();
        startTimer(300);
        return;
      }else{
        await widget.api.recovery('request',body);
      }
      if(!mounted)return;
      sent=true;
      pin.clear();
      startTimer(600);
    }catch(e){
      if(mounted){error=e is ApiFailure && e.status==503?t('خدمة البريد غير متاحة حالياً.','Email is unavailable.'):_errorText(e);}
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }

  @override
  Widget build(BuildContext context)=>Directionality(
    textDirection:readingDirection,
    child:Scaffold(
      appBar:AppBar(title:Text(widget.verify?t('توثيق البريد','Verify email'):t('استعادة كلمة المرور','Reset password'))),
      body:Form(key:form,child:ListView(padding:const EdgeInsets.all(20),children:[
        if(!widget.verify&&!sent)Text(t('استخدم البريد الموثّق المرتبط بحسابك.','Use your verified account email.')),
        _field(email,t('البريد الإلكتروني','Email'),keyboard:TextInputType.emailAddress,enabled:!sent&&!busy),
        if(widget.verify)_field(pass,t('كلمة المرور الحالية','Current password'),password:true,enabled:!busy),
        if(sent)...[
          Text("${t('الوقت المتبقي بالثواني','Seconds remaining')}  $remaining"),
          if(ticket==null)...[
            Text(t('أدخل رمز البريد المكوّن من ستة أرقام.','Enter the six-digit email code.')),
            _field(pin,t('رمز التحقق','Verification code'),keyboard:TextInputType.number,min:6,enabled:!busy),
            TextButton(onPressed:busy||resendIn>0?null:()=>submit(resend:true),
              child:Text(t('إعادة الإرسال','Resend')+(resendIn>0?' ($resendIn)':''))),
          ]else...[
            _field(pass,t('كلمة المرور الجديدة','New password'),password:true,min:8,enabled:!busy),
            _field(repeat,t('تأكيد كلمة المرور','Repeat password'),password:true,enabled:!busy,
              validator:(v)=>v==pass.text?null:t('كلمتا المرور غير متطابقتين','Passwords do not match')),
          ],
          TextButton(onPressed:busy?null:()=>setState((){
            timer?.cancel();sent=false;ticket=null;error=null;pin.clear();pass.clear();repeat.clear();
          }),child:Text(t('البدء مجدداً','Start over'))),
        ],
        if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        FilledButton(onPressed:busy||(sent&&remaining==0)?null:submit,
          child:Text(ticket!=null?t('حفظ','Save'):sent?t('تأكيد الرمز','Verify code'):t('إرسال الرمز','Send code'))),
      ])),
    ),
  );
}
