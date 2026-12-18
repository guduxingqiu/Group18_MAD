import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:what_the_health/features/auth/repository/mock_auth_repository.dart';
import 'package:what_the_health/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:what_the_health/features/auth/views/change_password_screen.dart';

void main() {
  testWidgets(
    'Password fields toggle independently and reject incorrect credentials',
    (tester) async {
      final vm = AuthViewModel(MockAuthRepository());
      addTearDown(vm.dispose);
      await tester.runAsync(() async {
        expect(await vm.login('public@wth.com', '123456'), isTrue);
      });
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: vm,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.tap(find.byTooltip('Show password').at(1));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((w) => w.obscureText),
        [true, false, true],
      );
      await tester.tap(find.byTooltip('Hide password'));
      await tester.enterText(fields.first, 'wrong');
      await tester.enterText(fields.at(1), 'abc');
      await tester.enterText(fields.last, 'other');
      await tester.pumpAndSettle();
      expect(find.textContaining('Use 8 or more'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
      for (final i in [1, 2]) {
        await tester.enterText(fields.at(i), 'NewPass8!');
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('Old password is incorrect.'), findsOneWidget);
      await tester.enterText(fields.first, '123456');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      await tester.runAsync(() async {
        expect(await vm.login('public@wth.com', '123456'), isFalse);
        expect(await vm.login('public@wth.com', 'NewPass8!'), isTrue);
      });
    },
  );
}
