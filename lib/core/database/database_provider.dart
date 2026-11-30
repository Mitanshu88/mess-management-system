import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'database_seeder.dart';

final databaseProvider = FutureProvider<AppDatabase>((ref) async {
  final database = AppDatabase();

  ref.onDispose(() {
    database.close();
  });

  try {
    await DatabaseSeeder.seedInitialData(database);
    return database;
  } catch (_) {
    await database.close();
    rethrow;
  }
});