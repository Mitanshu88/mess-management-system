import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class DatabaseSeeder {
  static const Uuid _uuid = Uuid();

  static Future<void> seedInitialData(AppDatabase db) async {
    await db.batch((batch) {
      // Operational departments
      batch.insertAll(
        db.departments,
        [
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'KITCHEN',
            departmentName: 'Kitchen Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'GROCERY',
            departmentName: 'Grocery Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'BAR',
            departmentName: 'Bar Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'FINANCE',
            departmentName: 'Finance & Accounts',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'ADMINISTRATION',
            departmentName: 'Administration',
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Approved application login roles
      batch.insertAll(
        db.userRoles,
        [
          UserRolesCompanion.insert(
            id: _uuid.v4(),
            roleCode: 'SUPER_ADMIN',
            roleName: 'Super Administrator',
            isSystemRole: const Value(true),
          ),
          UserRolesCompanion.insert(
            id: _uuid.v4(),
            roleCode: 'ADMIN',
            roleName: 'Administrator',
            isSystemRole: const Value(true),
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }
}