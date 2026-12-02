enum ScanOutcome {
  success,
  duplicate,
  rejected,
}

class ScanAttendanceResult {
  const ScanAttendanceResult({
    required this.outcome,
    required this.message,
    this.isGuest = false,
    this.memberId,
    this.memberCode,
    this.displayName,
    this.categoryName,
    this.photoPath,
    this.mealName,
    this.attendanceId,
  });

  final ScanOutcome outcome;
  final String message;
  final bool isGuest;
  final String? memberId;
  final String? memberCode;
  final String? displayName;
  final String? categoryName;
  final String? photoPath;
  final String? mealName;
  final String? attendanceId;

  bool get isSuccess => outcome == ScanOutcome.success;
}

class MealSessionView {
  const MealSessionView({
    required this.id,
    required this.sessionDate,
    required this.mealTypeId,
    required this.mealTypeCode,
    required this.mealTypeName,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.memberCount,
    required this.guestCount,
  });

  final String id;
  final String sessionDate;
  final String mealTypeId;
  final String mealTypeCode;
  final String mealTypeName;
  final String startTime;
  final String endTime;
  final String status;
  final int memberCount;
  final int guestCount;
}

class MemberAttendanceView {
  const MemberAttendanceView({
    required this.id,
    required this.mealSessionId,
    required this.sessionDate,
    required this.mealTypeName,
    required this.memberId,
    required this.memberCode,
    required this.memberName,
    required this.categoryName,
    required this.appliedRatePaise,
    required this.status,
    required this.recordedAt,
  });

  final String id;
  final String mealSessionId;
  final String sessionDate;
  final String mealTypeName;
  final String memberId;
  final String memberCode;
  final String memberName;
  final String categoryName;
  final int appliedRatePaise;
  final String status;
  final DateTime recordedAt;
}

class CategoryAttendanceStat {
  const CategoryAttendanceStat({
    required this.categoryName,
    required this.presentCount,
    required this.totalActiveCount,
  });

  final String categoryName;
  final int presentCount;
  final int totalActiveCount;
}

class DailyAttendanceDashboard {
  const DailyAttendanceDashboard({
    required this.sessionDate,
    required this.totalActiveMembers,
    required this.totalMemberMealsToday,
    required this.totalGuestMealsToday,
    required this.sessions,
    required this.categoryStats,
    required this.presentMemberIds,
    required this.absentMembers,
  });

  final String sessionDate;
  final int totalActiveMembers;
  final int totalMemberMealsToday;
  final int totalGuestMealsToday;
  final List<MealSessionView> sessions;
  final List<CategoryAttendanceStat> categoryStats;
  final Set<String> presentMemberIds;
  final List<AbsentMemberItem> absentMembers;
}

class AbsentMemberItem {
  const AbsentMemberItem({
    required this.memberId,
    required this.memberCode,
    required this.fullName,
    required this.categoryName,
  });

  final String memberId;
  final String memberCode;
  final String fullName;
  final String categoryName;
}
