import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precon_wellness/services/auth_service.dart';
import 'package:precon_wellness/widgets/change_password_dialog.dart';

class _FakeAuth extends AuthService {
  final List<String> saved = [];

  @override
  Future<Map<String, dynamic>> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    saved.add(newPassword);
    return {'message': 'Password changed'};
  }
}

void main() {
  testWidgets('checks length and match before saving a new password', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(MaterialApp(
      home: ChangePasswordDialog(accessToken: 't', currentPassword: 'client123', authService: auth),
    ));
    final fields = find.byType(TextField);

    await tester.enterText(fields.at(0), 'short');
    await tester.enterText(fields.at(1), 'short');
    await tester.tap(find.text('Save and continue'));
    await tester.pump();
    expect(find.text('Use at least 8 characters'), findsOneWidget);

    await tester.enterText(fields.at(0), 'long-enough');
    await tester.tap(find.text('Save and continue'));
    await tester.pump();
    expect(find.text("The passwords don't match"), findsOneWidget);
    expect(auth.saved, isEmpty);

    await tester.enterText(fields.at(1), 'long-enough');
    await tester.tap(find.text('Save and continue'));
    await tester.pump();
    expect(auth.saved, ['long-enough']);
  });
}
