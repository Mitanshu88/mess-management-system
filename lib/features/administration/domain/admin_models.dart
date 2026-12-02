class StaffAdminView {
  const StaffAdminView({
    required this.id,
    required this.employeeCode,
    required this.loginId,
    required this.fullName,
    required this.roleCode,
    required this.roleName,
    required this.accountStatus,
    required this.mustChangePassword,
    required this.failedLoginAttempts,
    this.mobileNumber,
    this.email,
    this.lastLoginAt,
    required this.createdAt,
  });

  final String id;
  final String employeeCode;
  final String loginId;
  final String fullName;
  final String roleCode;
  final String roleName;
  final String accountStatus;
  final bool mustChangePassword;
  final int failedLoginAttempts;
  final String? mobileNumber;
  final String? email;
  final DateTime? lastLoginAt;
  final DateTime createdAt;

  bool get isSuperAdmin => roleCode == 'SUPER_ADMIN';
  bool get isActive => accountStatus == 'ACTIVE';
}

class SystemSettingView {
  const SystemSettingView({
    required this.id,
    required this.settingKey,
    required this.category,
    required this.settingValue,
    required this.valueType,
    required this.version,
    this.description,
    this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String settingKey;
  final String category;
  final String settingValue;
  final String valueType;
  final int version;
  final String? description;
  final String? updatedByName;
  final DateTime updatedAt;
}

class SystemSettingVersionView {
  const SystemSettingVersionView({
    required this.id,
    required this.settingKey,
    required this.version,
    this.previousValue,
    required this.newValue,
    this.reason,
    this.changedByName,
    required this.changedAt,
  });

  final String id;
  final String settingKey;
  final int version;
  final String? previousValue;
  final String newValue;
  final String? reason;
  final String? changedByName;
  final DateTime changedAt;
}

class ApprovalRuleView {
  const ApprovalRuleView({
    required this.id,
    required this.actionType,
    required this.requiresSuperAdmin,
    this.thresholdPaise,
    required this.isActive,
  });

  final String id;
  final String actionType;
  final bool requiresSuperAdmin;
  final int? thresholdPaise;
  final bool isActive;
}

class ApprovalRequestView {
  const ApprovalRequestView({
    required this.id,
    required this.actionType,
    required this.sourceType,
    required this.sourceId,
    required this.requestedBy,
    required this.requestedByName,
    required this.requestedAt,
    required this.requestReason,
    required this.status,
    this.decidedBy,
    this.decidedByName,
    this.decidedAt,
    this.decisionReason,
  });

  final String id;
  final String actionType;
  final String sourceType;
  final String sourceId;
  final String requestedBy;
  final String requestedByName;
  final DateTime requestedAt;
  final String requestReason;
  final String status;
  final String? decidedBy;
  final String? decidedByName;
  final DateTime? decidedAt;
  final String? decisionReason;

  bool get isPending => status == 'PENDING';
}

class AuditLogView {
  const AuditLogView({
    required this.id,
    required this.eventType,
    required this.entityType,
    required this.entityId,
    this.actorUserId,
    this.actorName,
    this.actorRoleCode,
    required this.summary,
    this.beforeJson,
    this.afterJson,
    this.reason,
    required this.createdAt,
  });

  final String id;
  final String eventType;
  final String entityType;
  final String entityId;
  final String? actorUserId;
  final String? actorName;
  final String? actorRoleCode;
  final String summary;
  final String? beforeJson;
  final String? afterJson;
  final String? reason;
  final DateTime createdAt;
}

class NotificationView {
  const NotificationView({
    required this.id,
    required this.title,
    required this.message,
    required this.notificationType,
    required this.severity,
    this.sourceType,
    this.sourceId,
    this.targetRoleCode,
    required this.createdAt,
    required this.isRead,
    this.readAt,
  });

  final String id;
  final String title;
  final String message;
  final String notificationType;
  final String severity;
  final String? sourceType;
  final String? sourceId;
  final String? targetRoleCode;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;
}

class ApplicationLogView {
  const ApplicationLogView({
    required this.id,
    required this.level,
    required this.module,
    required this.message,
    this.stackTrace,
    required this.createdAt,
  });

  final String id;
  final String level;
  final String module;
  final String message;
  final String? stackTrace;
  final DateTime createdAt;
}

class DataArchiveView {
  const DataArchiveView({
    required this.id,
    required this.archiveType,
    required this.periodRange,
    required this.filePath,
    required this.sha256Checksum,
    required this.archivedByName,
    required this.archivedAt,
  });

  final String id;
  final String archiveType;
  final String periodRange;
  final String filePath;
  final String sha256Checksum;
  final String archivedByName;
  final DateTime archivedAt;
}
