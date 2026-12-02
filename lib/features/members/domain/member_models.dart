class MemberContactInput {
  const MemberContactInput({
    required this.phoneNumber,
    this.contactType = 'MOBILE',
    this.isPrimary = false,
  });

  final String phoneNumber;
  final String contactType;
  final bool isPrimary;
}

class MemberListItem {
  const MemberListItem({
    required this.id,
    required this.memberCode,
    required this.fullName,
    required this.categoryId,
    required this.categoryName,
    required this.joiningDate,
    required this.status,
    this.primaryPhone,
    this.rankDesignation,
    this.departmentUnit,
  });

  final String id;
  final String memberCode;
  final String fullName;
  final String categoryId;
  final String categoryName;
  final String joiningDate;
  final String status;
  final String? primaryPhone;
  final String? rankDesignation;
  final String? departmentUnit;
}

class MemberContactView {
  const MemberContactView({
    required this.id,
    required this.contactType,
    required this.phoneNumber,
    required this.isPrimary,
  });

  final String id;
  final String contactType;
  final String phoneNumber;
  final bool isPrimary;
}

class MemberCategoryHistoryView {
  const MemberCategoryHistoryView({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.effectiveFromDate,
    this.effectiveToDate,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final String effectiveFromDate;
  final String? effectiveToDate;
  final String reason;
  final DateTime createdAt;
}

class MemberStatusHistoryView {
  const MemberStatusHistoryView({
    required this.id,
    this.previousStatus,
    required this.newStatus,
    required this.effectiveDate,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String? previousStatus;
  final String newStatus;
  final String effectiveDate;
  final String reason;
  final DateTime createdAt;
}

class MemberDocumentView {
  const MemberDocumentView({
    required this.id,
    required this.documentType,
    required this.documentTitle,
    required this.filePath,
    required this.uploadedAt,
  });

  final String id;
  final String documentType;
  final String documentTitle;
  final String filePath;
  final DateTime uploadedAt;
}

class MemberQrInfo {
  const MemberQrInfo({
    required this.credentialId,
    required this.qrVersion,
    required this.qrPayload,
    required this.issuedAt,
  });

  final String credentialId;
  final int qrVersion;
  final String qrPayload;
  final DateTime issuedAt;
}

class MemberDetail {
  const MemberDetail({
    required this.id,
    required this.memberCode,
    required this.fullName,
    required this.categoryId,
    required this.categoryName,
    required this.joiningDate,
    required this.status,
    this.deactivatedDate,
    this.rankDesignation,
    this.officialId,
    this.email,
    this.departmentUnit,
    this.address,
    this.photoPath,
    required this.contacts,
    required this.categoryHistory,
    required this.statusHistory,
    required this.documents,
    this.activeQr,
    this.attendanceCount = 0,
    this.billsCount = 0,
    this.paymentsTotalPaise = 0,
    this.outstandingBalancePaise = 0,
  });

  final String id;
  final String memberCode;
  final String fullName;
  final String categoryId;
  final String categoryName;
  final String joiningDate;
  final String status;
  final String? deactivatedDate;
  final String? rankDesignation;
  final String? officialId;
  final String? email;
  final String? departmentUnit;
  final String? address;
  final String? photoPath;
  final List<MemberContactView> contacts;
  final List<MemberCategoryHistoryView> categoryHistory;
  final List<MemberStatusHistoryView> statusHistory;
  final List<MemberDocumentView> documents;
  final MemberQrInfo? activeQr;
  final int attendanceCount;
  final int billsCount;
  final int paymentsTotalPaise;
  final int outstandingBalancePaise;
}
