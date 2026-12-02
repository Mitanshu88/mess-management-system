class GuestLimitExceededException implements Exception {
  GuestLimitExceededException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PermanentGuestView {
  const PermanentGuestView({
    required this.id,
    required this.guestCode,
    required this.fullName,
    required this.mobileNumber,
    this.defaultSponsorMemberId,
    this.defaultSponsorName,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String guestCode;
  final String fullName;
  final String mobileNumber;
  final String? defaultSponsorMemberId;
  final String? defaultSponsorName;
  final bool isActive;
  final DateTime createdAt;
}

class GuestVisitView {
  const GuestVisitView({
    required this.id,
    required this.guestType,
    this.permanentGuestId,
    this.permanentGuestCode,
    required this.guestName,
    this.mobileNumber,
    required this.sponsorMemberId,
    required this.sponsorMemberCode,
    required this.sponsorMemberName,
    required this.visitStartDate,
    required this.visitEndDate,
    required this.billingMode,
    required this.status,
    this.limitOverrideReason,
    required this.mealTypeIds,
    required this.mealTypeNames,
    required this.qrActive,
    required this.createdAt,
  });

  final String id;
  final String guestType;
  final String? permanentGuestId;
  final String? permanentGuestCode;
  final String guestName;
  final String? mobileNumber;
  final String sponsorMemberId;
  final String sponsorMemberCode;
  final String sponsorMemberName;
  final String visitStartDate;
  final String visitEndDate;
  final String billingMode;
  final String status;
  final String? limitOverrideReason;
  final List<String> mealTypeIds;
  final List<String> mealTypeNames;
  final bool qrActive;
  final DateTime createdAt;
}

class GuestAttendanceView {
  const GuestAttendanceView({
    required this.id,
    required this.guestVisitId,
    required this.guestName,
    required this.mealTypeName,
    required this.attendanceDate,
    required this.appliedRatePaise,
    required this.status,
    required this.recordedAt,
  });

  final String id;
  final String guestVisitId;
  final String guestName;
  final String mealTypeName;
  final String attendanceDate;
  final int appliedRatePaise;
  final String status;
  final DateTime recordedAt;
}

class GuestInvoiceView {
  const GuestInvoiceView({
    required this.id,
    required this.invoiceNo,
    required this.guestVisitId,
    required this.guestName,
    required this.invoiceDate,
    required this.totalAmountPaise,
    required this.paidAmountPaise,
    required this.status,
  });

  final String id;
  final String invoiceNo;
  final String guestVisitId;
  final String guestName;
  final String invoiceDate;
  final int totalAmountPaise;
  final int paidAmountPaise;
  final String status;

  int get outstandingPaise => totalAmountPaise - paidAmountPaise;
}
