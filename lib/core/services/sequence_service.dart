import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// Atomically generates sequential business identifiers (e.g., MEM0001).
/// Must be called inside an active database transaction.
class SequenceService {
  SequenceService(this._db);

  final AppDatabase _db;

  Future<String> nextCode(String prefix, {int defaultPadLength = 4}) async {
    final now = DateTime.now().toUtc();

    final existing = await (_db.select(_db.idSequences)
          ..where((s) => s.prefix.equals(prefix)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.idSequences).insert(
            IdSequencesCompanion.insert(
              prefix: prefix,
              currentValue: const Value(1),
              padLength: defaultPadLength,
              updatedAt: now,
            ),
          );
      return '$prefix${'1'.padLeft(defaultPadLength, '0')}';
    }

    final nextVal = existing.currentValue + 1;
    await (_db.update(_db.idSequences)..where((s) => s.prefix.equals(prefix)))
        .write(
      IdSequencesCompanion(
        currentValue: Value(nextVal),
        updatedAt: Value(now),
      ),
    );

    return '$prefix${nextVal.toString().padLeft(existing.padLength, '0')}';
  }
}
