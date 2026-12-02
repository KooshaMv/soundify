import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soundify/features/auth/screens/onboarding_screen.dart';
import 'package:soundify/features/auth/session_controller.dart';

void main() {
  testWidgets('onboarding: Next walks through all slides, then finishes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = SessionController.instance;
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: session,
      child: const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: OnboardingScreen()),
      ),
    ));

    expect(find.text('گوش کنید، بی‌وقفه'), findsOneWidget);
    await tester.tap(find.text('بعدی'));
    await tester.pumpAndSettle();
    expect(find.text('امن و سریع'), findsOneWidget);
    expect(session.onboardingSeen, isFalse);

    await tester.tap(find.text('بعدی'));
    await tester.pumpAndSettle();
    expect(find.text('شروع کنیم'), findsOneWidget);

    await tester.tap(find.text('شروع کنیم'));
    await tester.pumpAndSettle();
    expect(session.onboardingSeen, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_seen'), isTrue);
  });
}
