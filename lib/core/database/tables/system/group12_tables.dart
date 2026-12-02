import 'package:drift/drift.dart';

import '../staff_users.dart';

class Notifications extends Table {
  TextColumn get id => text()();

  TextColumn get title => text()();

  TextColumn get message => text()();

  TextColumn get notificationType => text()();

  TextColumn get severity => text().withDefault(const Constant('INFO'))();

  TextColumn get sourceType => text().nullable()();

  TextColumn get sourceId => text().nullable()();

  TextColumn get targetRoleCode => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class NotificationReads extends Table {
  TextColumn get id => text()();

  TextColumn get notificationId =>
      text().references(Notifications, #id)();

  TextColumn get userId => text().references(StaffUsers, #id)();

  DateTimeColumn get readAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Attachments extends Table {
  TextColumn get id => text()();

  TextColumn get entityType => text()();

  TextColumn get entityId => text()();

  TextColumn get fileName => text()();

  TextColumn get mimeType => text()();

  TextColumn get filePath => text()();

  TextColumn get fileSha256 => text()();

  IntColumn get byteSize => integer()();

  TextColumn get uploadedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get uploadedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ApplicationLogs extends Table {
  TextColumn get id => text()();

  TextColumn get level => text()();

  TextColumn get module => text()();

  TextColumn get message => text()();

  TextColumn get stackTrace => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ReportExports extends Table {
  TextColumn get id => text()();

  TextColumn get reportCode => text()();

  TextColumn get exportFormat => text()();

  TextColumn get filtersJson => text()();

  TextColumn get filePath => text()();

  TextColumn get exportedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get exportedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class DashboardCache extends Table {
  TextColumn get cacheKey => text()();

  TextColumn get payloadJson => text()();

  DateTimeColumn get computedAt => dateTime()();

  DateTimeColumn get expiresAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cacheKey};
}

class DataArchives extends Table {
  TextColumn get id => text()();

  TextColumn get archiveType => text()();

  TextColumn get periodRange => text()();

  TextColumn get filePath => text()();

  TextColumn get sha256Checksum => text()();

  TextColumn get archivedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get archivedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
