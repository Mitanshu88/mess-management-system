import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/administration_repository.dart';
import '../domain/admin_models.dart';

final administrationRepositoryProvider =
    FutureProvider<AdministrationRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AdministrationRepository(db);
});

final staffAccountsProvider =
    FutureProvider<List<StaffAdminView>>((ref) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listStaffAccounts();
});

final systemSettingsListProvider =
    FutureProvider<List<SystemSettingView>>((ref) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listSettings();
});

final approvalRulesProvider =
    FutureProvider<List<ApprovalRuleView>>((ref) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listApprovalRules();
});

final approvalRequestsProvider =
    FutureProvider.family<List<ApprovalRequestView>, String?>(
        (ref, status) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listApprovalRequests(status: status);
});

final auditLogsListProvider = FutureProvider.family<List<AuditLogView>,
    ({String? eventType, String? entityType, String? search})>(
  (ref, filter) async {
    final repo = await ref.watch(administrationRepositoryProvider.future);
    return repo.listAuditLogs(
      eventType: filter.eventType,
      entityType: filter.entityType,
      searchQuery: filter.search,
    );
  },
);

final notificationsListProvider =
    FutureProvider<List<NotificationView>>((ref) async {
  final auth = ref.watch(authControllerProvider).value;
  final session = auth?.session;
  if (session == null) return [];
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listNotificationsForUser(
    session.userId,
    roleCode: session.roleCode,
  );
});

final applicationLogsListProvider =
    FutureProvider.family<List<ApplicationLogView>, String?>(
        (ref, level) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listApplicationLogs(level: level);
});

final dataArchivesListProvider =
    FutureProvider<List<DataArchiveView>>((ref) async {
  final repo = await ref.watch(administrationRepositoryProvider.future);
  return repo.listDataArchives();
});
