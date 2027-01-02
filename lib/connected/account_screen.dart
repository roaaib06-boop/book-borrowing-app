part of '../connected_library.dart';

// [AUTH] Login, registration, and OTP form.
class _AccountScreen extends StatefulWidget {
  const _AccountScreen({required this.api, required this.signedIn});
  final LendingApi api;
  final VoidCallback signedIn;

  @override
  State<_AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<_AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _registering = false;
  bool _byPassword = true,
      _reset = false,
      _visible = false,
      _remember = false,
      _accepted = false;
  final _repeat = TextEditingController();
  Future<void> _enter() async {
    try {
      await widget.api.persist(_remember);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'الجلسة الحالية فقط. تعذّر حفظ الدخول.',
                'Session only. Could not remember this sign-in.',
              ),
            ),
          ),
        );
      }
    }
    if (mounted) widget.signedIn();
  }

  void _mode(String mode) {
    setState(() {
      _registering = mode == 'create';
      _byPassword = mode == 'password';
      _reset = mode == 'reset';
      _password.clear();
      _repeat.clear();
      _code.clear();
      _error = null;
      _visible = false;
    });
  }

  bool _awaitingCode = false;
  bool _busy = false;
  String? _error;
  Timer? _timer;
  int _remaining = 0;
  void _startTimer() {
    _timer?.cancel();
    _remaining = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _remaining <= 1) timer.cancel();
      if (mounted) setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in [_phone, _email, _name, _password, _code, _repeat]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit({bool resend = false}) async {
    if (widget.api.showcase) {
      if (_busy) return;
      setState(() => _busy = true);
      try {
        await widget.api.presentation();
        if (mounted) widget.signedIn();
      } catch (e) {
        if (mounted) setState(() => _error = _errorText(e));
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    if (_busy || (!resend && !_form.currentState!.validate())) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final phone = _phone.text.trim();
      widget.api.consent = _accepted;
      if (_awaitingCode && !resend) {
        final code = _code.text.trim().replaceAllMapped(
          RegExp('[٠-٩۰-۹]'),
          (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
        );
        if (!RegExp(r'^\d{5}$').hasMatch(code)) {
          setState(() => _error = t('أدخل خمسة أرقام.', 'Enter five digits.'));
          return;
        }
        if (_reset) {
          if (!await widget.api.completeReset(phone, code, _password.text)) {
            if (!mounted) return;
            _timer?.cancel();
            _awaitingCode = false;
            _mode('password');
            _error = t(
              'تم الحفظ. سجّل الدخول مجدداً.',
              'Saved. Sign in again.',
            );
            return;
          }
        } else {
          await widget.api.verifyCode(phone, code);
        }
        await _enter();
        return;
      }
      if (_reset) {
        await widget.api.startReset(phone);
      } else if (_byPassword) {
        if (await widget.api.passwordLogin(phone, _password.text)) {
          await _enter();
          return;
        }
      } else if (_registering) {
        await widget.api.register(_name.text.trim(), phone, _password.text, _email.text.trim(), _repeat.text);
      } else {
        await widget.api.requestCode(phone);
      }
      if (mounted) {
        _code.clear();
        _startTimer();
        setState(() => _awaitingCode = true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _errorText(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const Icon(Icons.auto_stories_outlined),
      titleSpacing: 0,
      actions: [const _LanguageSwitch()],
      title: Text(t('مكتبة الاستعارة', 'Lending library')),
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: widget.api.showcase
              ? [
                  const LibraryBanner('وَرَق', large: true),
                  const SizedBox(height: 24),
                  Text(
                    t(
                      'نسخة محلية ببيانات عرض منفصلة عن المكتبة الحقيقية.',
                      'Isolated local presentation with example data.',
                    ),
                  ),
                  if (_error != null) Text(_error!),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(t('دخول القارئ التجريبي', 'Open demo reader')),
                  ),
                ]
              : [
                  LibraryBanner(
                    _awaitingCode
                        ? t('التحقق من الرقم', 'Verify phone')
                        : _registering
                        ? t('حساب مستعير جديد', 'New reader account')
                        : t('أهلًا في مكتبتك', 'Welcome to your library'),
                    large: true,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _awaitingCode
                        ? t(
                            'أدخل الرمز المرتبط برقمك.',
                            'Enter your verification code.',
                          )
                        : t(
                            'استخدم رقم الموبايل للدخول ومتابعة استعاراتك.',
                            'Sign in with your phone to track your loans.',
                          ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 18),
                  if (_registering && !_awaitingCode) ...[
                    _field(_name, t('الاسم', 'Name')),
                    _field(_email,t('البريد الإلكتروني','Email'),keyboard:TextInputType.emailAddress),
                    Text(t('بعد التسجيل وثّق بريدك من مساحتي لتفعيل الاستعادة.','Verify your email in My space after signup for recovery.')),
                    CheckboxListTile(
                      value: _accepted,
                      onChanged: (v) => setState(() => _accepted = v ?? false),
                      title: Text(
                        t(
                          'أوافق على شروط الاستعارة والخصوصية',
                          'I agree to the loan and privacy terms',
                        ),
                      ),
                      subtitle: Text(
                        t(
                          'رقمك للتحقق وعنوانك للتسليم. ادفع عند الاستلام وأعد الكتب في الموعد.',
                          'Your number verifies your identity. Your address is used for delivery. Pay on receipt and return on time.',
                        ),
                      ),
                    ),
                  ],
                  _field(
                    _phone,
                    t('رقم الموبايل', 'Phone number'),
                    keyboard: TextInputType.phone,
                    enabled: !_awaitingCode && !_busy,
                    min: 8,
                  ),
                  if (((_byPassword || _registering) && !_awaitingCode) ||
                      (_reset && _awaitingCode)) ...[
                    _field(
                      _password,
                      t('كلمة المرور', 'Password'),
                      password: !_visible,
                      min: 8,
                    ),
                    if (!_byPassword) ...[
                      _field(
                        _repeat,
                        t('تأكيد كلمة المرور', 'Confirm password'),
                        password: !_visible,
                        validator: (v) => v == _password.text
                            ? null
                            : t(
                                'كلمتا المرور غير متطابقتين',
                                'Passwords do not match',
                              ),
                      ),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _password,
                        builder: (_, v, child) => LinearProgressIndicator(
                          value: ((v.text.length / 14).clamp(0, 1)).toDouble(),
                          semanticsLabel: t(
                            'طول كلمة المرور',
                            'Password length',
                          ),
                        ),
                      ),
                    ],
                    CheckboxListTile(
                      value: _visible,
                      onChanged: (v) => setState(() => _visible = v ?? false),
                      title: Text(t('إظهار كلمة المرور', 'Show password')),
                    ),
                  ],
                  if (_awaitingCode)
                    _field(
                      _code,
                      t('رمز التحقق', 'Verification code'),
                      keyboard: TextInputType.number,
                    ),
                  if (_awaitingCode)
                    TextButton(
                      onPressed: _busy || _remaining > 0
                          ? null
                          : () => _submit(resend: true),
                      child: Text(
                        _remaining > 0
                            ? t(
                                'إعادة الإرسال بعد $_remaining',
                                'Resend in $_remaining',
                              )
                            : t('إعادة الإرسال', 'Resend code'),
                      ),
                    ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy || (_registering && !_accepted)
                        ? null
                        : _submit,
                    child: Text(
                      _busy
                          ? t('جارٍ التنفيذ…', 'Working…')
                          : _awaitingCode
                          ? t('تحقّق وسجّل الدخول', 'Verify and sign in')
                          : _byPassword
                          ? t('تسجيل الدخول', 'Sign in')
                          : _registering
                          ? t('إنشاء حساب', 'Create account')
                          : t('أرسل رمز الدخول', 'Send login code'),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            if (_awaitingCode) {
                              _timer?.cancel();
                              _awaitingCode = false;
                              _registering = false;
                              _code.clear();
                            } else {
                              _mode(_registering ? 'password' : 'create');
                            }
                            _error = null;
                          }),
                    child: Text(
                      _awaitingCode
                          ? t('الرجوع إلى طلب رمز الدخول', 'Back to sign in')
                          : _registering
                          ? t('عندي حساب', 'I have an account')
                          : t('سجّل حسابًا جديدًا', 'Create a new account'),
                    ),
                  ),
                  if (!_awaitingCode) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _mode(_byPassword ? 'otp' : 'password'),
                          child: Text(
                            _byPassword
                                ? t('الدخول برمز', 'Use a code')
                                : t('الدخول بكلمة المرور', 'Use password'),
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _mode(_reset ? 'otp' : 'reset'),
                          child: Text(
                            _reset
                                ? t('رجوع', 'Back')
                                : t('استعادة عبر SMS', 'Reset by SMS'),
                          ),
                        ),
                        TextButton(
                          onPressed:_busy?null:()async{
                            final done=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>_MailFlow(widget.api)));
                            if(done==true&&mounted){
                              _mode('password');
                              setState(()=>_error=t('تم الحفظ. سجّل الدخول مجدداً.','Saved. Sign in again.'));
                            }
                          },
                          child:Text(t('نسيت كلمة المرور؟','Forgot password?'),
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                      title: Text(
                        t('تذكرني لمدة 14 يوماً', 'Remember me for 14 days'),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => _GuestShelf(widget.api),
                              ),
                            ),
                      child: Text(t('التصفح كزائر', 'Browse as guest')),
                    ),
                  ],
                ],
        ),
      ),
    ),
  );
}

Widget _field(
  TextEditingController controller,
  String label, {
  TextInputType? keyboard,
  bool enabled = true,
  bool password = false,
  int min = 1,
  String? Function(String?)? validator,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: keyboard,
    obscureText: password,
    textDirection:
        keyboard == TextInputType.phone || keyboard == TextInputType.number
        ? TextDirection.ltr
        : null,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (value) => (value?.trim().length ?? 0) < min
            ? t('تحقّق من $label.', 'Check $label.')
            : null,
  ),
);
