import 'package:flutttterrr/screens/profile_screen.dart';
import 'package:flutttterrr/services/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(1280, 800),
  ]) {
    testWidgets('profile renders and scrolls above nav at $size', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'token': 'test-token',
        'user_id': 1,
        'user_name': 'Admin Toko',
        'user_email': 'admin@toko.test',
        'user_role': 'admin',
      });
      final session = Session();
      await session.load();

      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileScreen(session: session),
            bottomNavigationBar: const SizedBox(
              height: 87,
              child: ColoredBox(color: Colors.white),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Admin Toko'), findsWidgets);
      expect(find.text('admin@toko.test'), findsWidgets);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Butuh Bantuan?'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);

      final logout = tester.getRect(find.text('Keluar'));
      expect(logout.bottom, lessThanOrEqualTo(size.height - 87));
    });
  }
}
