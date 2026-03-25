import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/providers/app_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DatabaseHelper dbHelper = DatabaseHelper();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await dbHelper.resetLocalSeedData();
  });

  test('forgot password flow resets password and allows login', () async {
    final AuthProvider authProvider = AuthProvider();
    const String email = 'customer1@demo.com';
    const String oldPassword = 'customer123';
    const String newPassword = 'customer999';

    await authProvider.sendPasswordResetCode(email);

    final List<Map<String, dynamic>> rows = await dbHelper.rawQuery(
      'SELECT code, verified FROM password_reset_requests WHERE LOWER(email) = ?',
      [email],
    );

    expect(rows, hasLength(1));
    expect(rows.first['verified'], 0);

    final String code = rows.first['code'] as String;
    expect(code, hasLength(6));

    await authProvider.verifyPasswordResetCode(email, code);
    await authProvider.resetPasswordWithCode(email, newPassword);

    await expectLater(
      () => authProvider.login(email, oldPassword),
      throwsA(isA<Exception>()),
    );

    final bool loginSucceeded = await authProvider.login(email, newPassword);
    expect(loginSucceeded, isTrue);
  });

  test(
    'five wrong verification attempts trigger a five minute block',
    () async {
      final AuthProvider authProvider = AuthProvider();
      const String email = 'customer2@demo.com';

      await authProvider.sendPasswordResetCode(email);

      for (int attempt = 1; attempt <= 4; attempt++) {
        await expectLater(
          () => authProvider.verifyPasswordResetCode(email, '000000'),
          throwsA(
            isA<Exception>().having(
              (Exception error) => error.toString(),
              'message',
              contains('Incorrect verification code'),
            ),
          ),
        );
      }

      await expectLater(
        () => authProvider.verifyPasswordResetCode(email, '000000'),
        throwsA(
          isA<Exception>().having(
            (Exception error) => error.toString(),
            'message',
            contains('Too many incorrect attempts'),
          ),
        ),
      );

      final Duration? remaining = await authProvider
          .getPasswordResetBlockRemaining(email);

      expect(remaining, isNotNull);
      expect(remaining!.inMinutes, greaterThanOrEqualTo(4));

      await expectLater(
        () => authProvider.sendPasswordResetCode(email),
        throwsA(
          isA<Exception>().having(
            (Exception error) => error.toString(),
            'message',
            contains('Please wait'),
          ),
        ),
      );
    },
  );
}
