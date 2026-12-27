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
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _registering = false;
  bool _awaitingCode = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_phone, _name, _password, _code]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final phone = _phone.text.trim();
      if (_awaitingCode) {
        await widget.api.verifyCode(phone, _code.text.trim());
        if (mounted) widget.signedIn();
        return;
      }
      if (_registering) {
        await widget.api.register(_name.text.trim(), phone, _password.text);
      } else {
        await widget.api.requestCode(phone);
      }
      if (mounted) setState(() => _awaitingCode = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _errorText(error);
          if (_registering && error is ApiFailure && error.status == 502) {
            _registering = false;
          }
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
          children: [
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
              _field(
                _password,
                t('كلمة المرور', 'Password'),
                password: true,
                min: 6,
              ),
            ],
            _field(
              _phone,
              t('رقم الموبايل', 'Phone number'),
              keyboard: TextInputType.phone,
              enabled: !_awaitingCode && !_busy,
              min: 8,
            ),
            if (_awaitingCode)
              _field(
                _code,
                t('رمز التحقق', 'Verification code'),
                keyboard: TextInputType.number,
              ),
            if (_error != null) Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? t('جارٍ التنفيذ…', 'Working…')
                    : _awaitingCode
                    ? t('تحقّق وسجّل الدخول', 'Verify and sign in')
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
                        _awaitingCode = false;
                        _registering = false;
                        _code.clear();
                      } else {
                        _registering = !_registering;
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
