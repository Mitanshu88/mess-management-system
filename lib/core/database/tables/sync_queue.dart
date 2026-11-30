import 'package:drift/drift.dart';

class SyncQueue extends Table {
  // Unique record ID
  TextColumn get id => text()();

  // Type of operation: CREATE, UPDATE, DELETE
  TextColumn get operation => text()();

  // Module: KITCHEN, GROCERY, BAR, FINANCE, ADMIN
  TextColumn get module => text()();

  // Table or entity being modified
  TextColumn get entityType => text()();

  // ID of the affected record
  TextColumn get entityId => text()();

  // JSON data to be synchronised
  TextColumn get payload => text()();

  // Prevent duplicate synchronisation
  TextColumn get idempotencyKey => text().unique()();

  // PENDING, SYNCING, SYNCED, FAILED, CONFLICT
  TextColumn get syncStatus =>
      text().withDefault(const Constant('PENDING'))();

  // Number of retry attempts
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0))();

  // Last synchronisation attempt
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();

  // Successful synchronisation timestamp
  DateTimeColumn get syncedAt => dateTime().nullable()();

  // Error details
  TextColumn get errorMessage => text().nullable()();

  // Record creation timestamp
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
