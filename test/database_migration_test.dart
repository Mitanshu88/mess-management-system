import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:armess_app/core/database/app_database.dart';

void main() {
  test('V3 to V4 migration preserves existing data', () async {
    final file = File(
      r'D:\ARMESS\Backups\armess_migration_test_v3.sqlite',
    );

    expect(file.existsSync(), isTrue);

    final db = AppDatabase(
      executor: NativeDatabase.createInBackground(file),
    );

    try {
      final version = await db.customSelect(
        'PRAGMA user_version',
      ).getSingle();

      expect(version.read<int>('user_version'), 4);

      final departments = await db.select(db.departments).get();
      final roles = await db.select(db.userRoles).get();
      final staff = await db.select(db.staffUsers).get();

      expect(departments.length, 5);
      expect(roles.length, 2);
      expect(staff.length, 0);

      final integrity = await db.customSelect(
        'PRAGMA integrity_check',
      ).getSingle();

      expect(integrity.read<String>('integrity_check'), 'ok');

      final expectedTables = [
        'user_sessions',
        'login_attempts',
        'user_security_settings',
      ];

      for (final table in expectedTables) {
        final result = await db.customSelect(
          '''
          SELECT COUNT(*) AS total
          FROM sqlite_master
          WHERE type = 'table' AND name = ?
          ''',
          variables: [Variable.withString(table)],
        ).getSingle();

        expect(result.read<int>('total'), 1);
      }

      print('V3 -> V4 migration successful.');
      print('Departments: ${departments.length}');
      print('Roles: ${roles.length}');
      print('Staff accounts: ${staff.length}');
      print('Schema version: 4');
      print('SQLite integrity: ok');
    } finally {
      await db.close();
    }
  });
}

