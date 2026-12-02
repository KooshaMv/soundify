import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/core/theme.dart';
import 'package:soundify/core/validators.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/auth/widgets/auth_field.dart';
import 'package:soundify/features/auth/screens/otp_screen.dart';

/// فراموشی رمز: مرحله ۱ ایمیل، سپس کد + رمز جدید (OtpScreen).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  final bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final result =
        await context.read<SessionController>().requestPasswordReset(
              _email.text.trim(),
            );
    setState(() => _loading = false);
    if (!mounted) return;
    switch (result) {
      case Success():
        // ignore: use_build_context_synchronously
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) =>
                OtpScreen(mode: OtpMode.reset, email: _email.text.trim())));
      case Failure(:final error):
        setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('فراموشی رمز عبور')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                      'ایمیل حساب خود را وارد کنید تا کد بازیابی برایتان ارسال شود.',
                      style: TextStyle(
                          color: AppColors.darkMuted, fontSize: 14)),
                  const SizedBox(height: 22),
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
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                      label: 'ارسال کد بازیابی',
                      onPressed: _submit,
                      loading: _loading),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
