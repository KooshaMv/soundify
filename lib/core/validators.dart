/// Form-level validators shared by all auth forms.
class Validators {
  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'ایمیل را وارد کنید.';
    final ok = RegExp(r'^[\w\-.+]+@([\w\-]+\.)+[\w\-]{2,}$')
        .hasMatch(value);
    return ok ? null : 'ایمیل معتبر نیست.';
  }

  static String? password(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'رمز عبور را وارد کنید.';
    if (value.length < 8) return 'رمز عبور باید حداقل ۸ نویسه باشد.';
    return null;
  }

  static String? passwordMatch(String a, String b) {
    if (a != b) return 'رمزهای عبور یکسان نیستند.';
    return password(a);
  }

  static String? username(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'نام کاربری را وارد کنید.';
    if (value.length < 3) return 'نام کاربری باید حداقل ۳ نویسه باشد.';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return 'نام کاربری فقط می‌تواند شامل حروف انگلیسی، عدد و _ باشد.';
    }
    return null;
  }

  static String? displayName(String? v) => null;

  static String? notEmpty(String? v, String message) =>
      (v ?? '').trim().isEmpty ? message : null;
}
