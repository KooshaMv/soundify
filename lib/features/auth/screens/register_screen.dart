import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/core/validators.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/auth/widgets/auth_field.dart';
import 'package:soundify/features/auth/screens/otp_screen.dart';

/// ثبت‌نام: نام کاربری، ایمیل، رمز عبور و تکرار رمز + اعتبارسنجی کامل.
/// After a successful registration the user is taken to the OTP screen.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _displayName.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final session = context.read<SessionController>();
    final result = await session.register(
      email: _email.text.trim(),
      username: _username.text.trim(),
      password: _password.text,
      displayName: _displayName.text.trim().isEmpty ? null : _displayName.text.trim(),
    );
    setState(() => _loading = false);
    switch (result) {
      case Success():
        // ignore: use_build_context_synchronously
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) =>
                OtpScreen(
                    mode: OtpMode.signup,
                    email: _email.text.trim(),
                    password: _password.text)));
      case Failure(:final error):
        setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('ثبت‌نام')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3A2320),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFFF5C6C4), fontSize: 13.5)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  AuthField(
                    label: 'نام کاربری',
                    controller: _username,
                    hint: 'student01',
                    validator: Validators.username,
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'ایمیل',
                    controller: _email,
                    hint: 'example@mail.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'نام نمایشی (اختیاری)',
                    controller: _displayName,
                    validator: Validators.displayName,
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'رمز عبور',
                    controller: _password,
                    obscure: _obscure,
                    validator: (v) => Validators.passwordMatch(
                        _password.text, _confirm.text),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'تکرار رمز عبور',
                    controller: _confirm,
                    obscure: _obscure,
                    validator: (v) => Validators.passwordMatch(
                        _password.text, _confirm.text),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                      label: 'ثبت‌نام', onPressed: _submit, loading: _loading),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
