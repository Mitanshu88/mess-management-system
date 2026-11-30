import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/departments.dart';
import 'tables/user_roles.dart';
import 'tables/staff_users.dart';
import 'tables/user_sessions.dart';
import 'tables/login_attempts.dart';
import 'tables/user_security_settings.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Departments,
    UserRoles,
    StaffUsers,
    UserSessions,
    LoginAttempts,
    UserSecuritySettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          // Version 1 -> Version 2
          if (from < 2) {
            await customStatement('''
              CREATE TABLE staff_users_new (
                id TEXT NOT NULL PRIMARY KEY,
                employee_code TEXT NOT NULL UNIQUE,
                password_hash TEXT NOT NULL,
                full_name TEXT NOT NULL,
                role_id TEXT NOT NULL REFERENCES user_roles(id),
                department_id TEXT REFERENCES departments(id),
                must_change_password INTEGER NOT NULL DEFAULT 1,
                failed_login_attempts INTEGER NOT NULL DEFAULT 0,
                account_status TEXT NOT NULL DEFAULT 'ACTIVE',
                preferred_language TEXT NOT NULL DEFAULT 'en',
                last_login_at INTEGER,
                password_changed_at INTEGER,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');

            await customStatement('''
              INSERT INTO staff_users_new (
                id, employee_code, password_hash, full_name,
                role_id, department_id, must_change_password,
                failed_login_attempts, account_status,
                preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              )
              SELECT
                id, employee_code, password_hash, full_name,
                role_id, department_id, 1, 0,
                CASE WHEN is_active = 1
                  THEN 'ACTIVE' ELSE 'INACTIVE' END,
                preferred_language, last_login_at, NULL,
                created_at, updated_at
              FROM staff_users
            ''');

            await customStatement('DROP TABLE staff_users');

            await customStatement(
              'ALTER TABLE staff_users_new RENAME TO staff_users',
            );
          }

          // Version 2 -> Version 3
          if (from < 3) {
            final obsoleteAccounts = await customSelect('''
              SELECT COUNT(*) AS total
              FROM staff_users
              WHERE role_id NOT IN (
                SELECT id
                FROM user_roles
                WHERE role_code IN ('SUPER_ADMIN', 'ADMIN')
              )
            ''').getSingle();

            final accountCount = obsoleteAccounts.read<int>('total');

            if (accountCount > 0) {
              throw StateError(
                'Migration stopped: $accountCount account(s) use '
                'obsolete roles. Review these accounts before migration.',
              );
            }

            await customStatement('''
              CREATE TABLE staff_users_new (
                id TEXT NOT NULL PRIMARY KEY,
                employee_code TEXT NOT NULL UNIQUE,
                password_hash TEXT NOT NULL,
                full_name TEXT NOT NULL,
                role_id TEXT NOT NULL REFERENCES user_roles(id),
                must_change_password INTEGER NOT NULL DEFAULT 1,
                failed_login_attempts INTEGER NOT NULL DEFAULT 0,
                account_status TEXT NOT NULL DEFAULT 'ACTIVE',
                preferred_language TEXT NOT NULL DEFAULT 'en',
                last_login_at INTEGER,
                password_changed_at INTEGER,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');

            await customStatement('''
              INSERT INTO staff_users_new (
                id, employee_code, password_hash, full_name,
                role_id, must_change_password, failed_login_attempts,
                account_status, preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              )
              SELECT
                id, employee_code, password_hash, full_name,
                role_id, must_change_password, failed_login_attempts,
                account_status, preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              FROM staff_users
            ''');

            await customStatement('DROP TABLE staff_users');

            await customStatement(
              'ALTER TABLE staff_users_new RENAME TO staff_users',
            );

            await customStatement('''
              DELETE FROM user_roles
              WHERE role_code NOT IN ('SUPER_ADMIN', 'ADMIN')
            ''');

            await customStatement('DROP TABLE IF EXISTS sync_queue');
          }

          // Version 3 -> Version 4
          if (from < 4) {
            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN login_id TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN login_id_normalized TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN mobile_number TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN email TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN created_by TEXT',
            );

            await migrator.createTable(userSessions);
            await migrator.createTable(loginAttempts);
            await migrator.createTable(userSecuritySettings);

            await customStatement('''
              CREATE UNIQUE INDEX idx_staff_users_login_normalized
              ON staff_users(login_id_normalized)
              WHERE login_id_normalized IS NOT NULL
            ''');

            await customStatement('''
              CREATE INDEX idx_user_sessions_user_active
              ON user_sessions(user_id, is_active)
            ''');

            await customStatement('''
              CREATE UNIQUE INDEX idx_user_sessions_one_active
              ON user_sessions(user_id)
              WHERE is_active = 1
            ''');

            await customStatement('''
              CREATE INDEX idx_login_attempts_normalized_time
              ON login_attempts(normalized_login_id, attempted_at)
            ''');

            await customStatement('''
              CREATE INDEX idx_login_attempts_user
              ON login_attempts(user_id)
            ''');
          }
        },
      );
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'armess_database');
}
