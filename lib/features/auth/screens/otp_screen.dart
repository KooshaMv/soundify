import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/errors.dart';
import 'package:soundify/features/music/data/models.dart';
import 'package:soundify/core/theme.dart';
import 'package:soundify/core/validators.dart';
import 'package:soundify/features/auth/session_controller.dart';
import 'package:soundify/features/auth/widgets/auth_field.dart';
import 'package:soundify/features/auth/screens/login_screen.dart';

enum OtpMode { signup, reset }

/// کد یک‌بارمصر (۶ رقم) با شمارش معکوس برای ارسال مجدد.
///
/// [mode] مشخص می‌کند بعد از تأیید چه اتفاقی می‌افتد:
///  * [OtpMode.signup] → نشست ساخته می‌شود و وارد برنامه می‌شویم
///  * [OtpMode.reset]   → رمز جدید می‌گیریم و به صفحه ورود برمی‌گردیم
class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.mode,
    this.email = '',
    this.password,
    this.sendOnOpen = false,
  });

  final OtpMode mode;
  final String email;

  /// Sign-up only: the password just typed, so the app can log in right
  /// after the account is verified (the verify endpoint returns no tokens).
  final String? password;

  /// Ask the server for a fresh code when the screen opens (used when an
  /// unverified account tries to log in).
  final bool sendOnOpen;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  Timer? _timer;
  int _countdown = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _countdown = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    if (widget.sendOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resend());
    }
  }

  void _tick(Timer t) {
    if (!mounted) return t.cancel();
    if (_countdown <= 1) t.cancel();
    setState(() => _countdown -= 1);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _countdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  Future<void> _resend() async {
    final session = context.read<SessionController>();
    final result = widget.mode == OtpMode.reset
        ? await session.requestPasswordReset(widget.email)
        : await session.requestOtp(widget.email);
    if (result is Success) {
      _startCountdown();
    } else if (mounted) {
      setState(() => _error = (result as Failure).error.message);
    }
  }

  Future<void> _submit() async {
    if (_code.text.trim().length != 6) {
      setState(() => _error = 'کد تأیید باید ۶ رقم باشد.');
      return;
    }
    if (widget.mode == OtpMode.reset && _newPassword.text.length < 8) {
      setState(() => _error = 'رمز عبور جدید باید حداقل ۸ نویسه باشد.');
      return;
    }
    setState(() => _loading = true);
    final session = context.read<SessionController>();
    final result = widget.mode == OtpMode.reset
        ? await session.confirmPasswordReset(
            email: widget.email,
            code: _code.text.trim(),
            newPassword: _newPassword.text,
          )
        : await session.verifyOtp(widget.email, _code.text.trim());
    if (!mounted) return;
    if (result is Failure) {
      setState(() {
        _loading = false;
        _error = result.error.message;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (widget.mode == OtpMode.signup && widget.password != null) {
      // Verified: log straight in with the password typed at sign-up.
      final login = await session.login(widget.email, widget.password!);
      if (!mounted) return;
      if (login case Success(:final value)) {
        await session.applyTokens(
            TokenPair(access: value.access, refresh: value.refresh),
            knownUser: value.user);
        return; // the session gate takes over
      }
    }
    // Password reset, or verification reached from the login screen:
    // back to a fresh login screen on top of the gate.
    setState(() => _loading = false);
    navigator.popUntil((route) => route.isFirst);
    navigator.push(MaterialPageRoute(builder: (_) => const LoginScreen()));
    messenger.showSnackBar(SnackBar(
        content: Text(widget.mode == OtpMode.reset
            ? 'رمز عبور تغییر کرد؛ با رمز جدید وارد شوید.'
            : 'حساب شما تأیید شد؛ وارد شوید.')));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.mode == OtpMode.signup
        ? 'تأیید ایمیل'
        : 'بازیابی رمز عبور';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'کد ۶ رقمی ارسال‌شده به ${widget.email} را وارد کنید.',
                  style: const TextStyle(color: AppColors.darkMuted, fontSize: 14),
                ),
                const SizedBox(height: 22),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A2320),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                          color: Color(0xFFF5C6C4), fontSize: 13.5),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                GestureDetector(
                  onTap: () {},
                  child: SizedBox(
                    height: 64,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        controller: _code,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          letterSpacing: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkText,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: AppColors.darkSurfaceHigh,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: AppColors.accent, width: 1.6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.mode == OtpMode.reset) ...[
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'رمز عبور جدید',
                    controller: _newPassword,
                    obscure: true,
                    validator: Validators.password,
                  ),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: widget.mode == OtpMode.signup
                      ? 'تأیید و ورود'
                      : 'ثبت رمز جدید',
                  onPressed: _submit,
                  loading: _loading,
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _countdown > 0 ? null : _resend,
                  child: Text(
                    _countdown > 0
                        ? 'ارسال مجدد کد تا $_countdown ثانیه'
                        : 'ارسال مجدد کد',
                    style: TextStyle(
                      color: _countdown > 0
                          ? AppColors.darkMuted
                          : AppColors.accent,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
