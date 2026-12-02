import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/features/music/data/models.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/core/theme.dart';
import 'package:soundify/core/validators.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/auth/widgets/auth_field.dart';
import 'package:soundify/features/auth/screens/otp_screen.dart';
import 'package:soundify/features/auth/screens/register_screen.dart';
import 'package:soundify/features/auth/screens/forgot_password_screen.dart';

/// ورود با ایمیل و رمز عبور (+ ورود با اثر انگشت / چهره اگر فعال باشد).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final session = context.read<SessionController>();
    final result = await session.login(_email.text.trim(), _password.text);
    setState(() => _loading = false);
    switch (result) {
      case Success(:final value):
        await session.applyTokens(
            TokenPair(access: value.access, refresh: value.refresh),
            knownUser: value.user);
      case Failure(:final error):
        if (error.code == 403) {
          // حساب تأیید نشده است → صفحه کد یک‌بارمصر
          // ignore: use_build_context_synchronously
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => OtpScreen(
                    mode: OtpMode.signup,
                    email: _email.text.trim(),
                    password: _password.text,
                    sendOnOpen: true,
                  )));
        } else {
          setState(() => _error = error.message);
        }
    }
  }

  Future<void> _tryBiometric() async {
    final error =
        await context.read<SessionController>().unlockWithBiometric();
    if (error != null && mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('ورود')),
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
                    label: 'ایمیل',
                    controller: _email,
                    hint: 'example@mail.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'رمز عبور',
                    controller: _password,
                    obscure: _obscure,
                    validator: Validators.password,
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                      label: 'ورود', onPressed: _submit, loading: _loading),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen())),
                    child: const Text('رمز عبور را فراموش کرده‌اید؟',
                        style: TextStyle(
                            color: AppColors.darkMuted, fontSize: 13.5)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('حساب ندارید؟ ',
                          style: TextStyle(color: AppColors.darkMuted)),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                                builder: (_) => const RegisterScreen())),
                        child: const Text('ثبت‌نام کنید',
                            style: TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  if (session.canUseBiometric &&
                      session.biometricEnabled &&
                      session.hasStoredSession) ...[
                    const SizedBox(height: 26),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.darkText,
                          side: const BorderSide(
                              color: AppColors.accent, width: 1.4),
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      icon: const Icon(Icons.fingerprint_rounded,
                          color: AppColors.accent),
                      label: const Text('ورود با اثر انگشت / چهره'),
                      onPressed: _tryBiometric,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
