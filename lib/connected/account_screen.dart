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
    appBar: AppBar(title: const Text('مكتبة الاستعارة')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              margin: const EdgeInsets.only(bottom: 24),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(Icons.menu_book_rounded, size: 32),
                title: Text(
                  _awaitingCode
                      ? 'التحقق من الرقم'
                      : _registering
                      ? 'حساب مستعير جديد'
                      : 'أهلًا في مكتبتك',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  _awaitingCode
                      ? 'أدخل الرمز المرتبط برقمك.'
                      : 'استخدم رقم الموبايل للدخول ومتابعة استعاراتك.',
                ),
              ),
            ),
            if (_registering && !_awaitingCode) ...[
              _field(_name, 'الاسم'),
              _field(_password, 'كلمة المرور', password: true, min: 6),
            ],
            _field(
              _phone,
              'رقم الموبايل',
              keyboard: TextInputType.phone,
              enabled: !_awaitingCode && !_busy,
              min: 8,
            ),
            if (_awaitingCode)
              _field(_code, 'رمز التحقق', keyboard: TextInputType.number),
            if (_error != null) Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? 'جارٍ التنفيذ…'
                    : _awaitingCode
                    ? 'تحقّق وسجّل الدخول'
                    : _registering
                    ? 'إنشاء حساب'
                    : 'أرسل رمز الدخول',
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
                    ? 'الرجوع إلى طلب رمز الدخول'
                    : _registering
                    ? 'عندي حساب'
                    : 'سجّل حسابًا جديدًا',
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
        (value) =>
            (value?.trim().length ?? 0) < min ? 'تحقّق من $label.' : null,
  ),
);
