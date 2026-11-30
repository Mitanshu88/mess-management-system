import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'database_provider.dart';

class DatabaseVerificationScreen extends ConsumerWidget {
  const DatabaseVerificationScreen({super.key});

  Future<Map<String, dynamic>> _loadRecords(AppDatabase db) async {
    // Get the actual SQLite database file path.
    final databaseInfo = await db.customSelect(
      'PRAGMA database_list',
    ).get();

    debugPrint(
      'ARMESS ACTIVE DATABASE: '
          '${databaseInfo.map((row) => row.data).toList()}',
    );

    final departments = await db.select(db.departments).get();
    final roles = await db.select(db.userRoles).get();

    return {
      'departments': departments,
      'roles': roles,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final databaseState = ref.watch(databaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ARMESS Database Verification'),
      ),
      body: databaseState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Text('Database Error: $error'),
        ),
        data: (db) => FutureBuilder<Map<String, dynamic>>(
          future: _loadRecords(db),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Verification Error: ${snapshot.error}'),
              );
            }

            final departments =
            snapshot.data!['departments'] as List;
            final roles = snapshot.data!['roles'] as List;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Departments: ${departments.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...departments.map(
                      (department) => ListTile(
                    leading: const Icon(Icons.business),
                    title: Text(department.departmentName),
                    subtitle: Text(department.departmentCode),
                  ),
                ),
                const Divider(height: 30),
                Text(
                  'Staff Roles: ${roles.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...roles.map(
                      (role) => ListTile(
                    leading: const Icon(Icons.badge),
                    title: Text(role.roleName),
                    subtitle: Text(role.roleCode),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}