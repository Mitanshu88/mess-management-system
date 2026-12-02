import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../guests/data/guest_repository.dart';
import '../domain/attendance_models.dart';

class AttendanceRepository {
  AttendanceRepository(
    this._db, {
    AuditService? auditService,
    GuestRepository? guestRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _guestRepo = guestRepository ?? GuestRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final GuestRepository _guestRepo;

  static const _uuid = Uuid();

  String _hashToken(String rawToken) {
    return sha256.convert(utf8.encode(rawToken)).toString();
  }

  Future<StaffUser> _requireActiveSuperAdmin(String userId) async {
    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || user.accountStatus != 'ACTIVE') {
      throw StateError('An active Super Admin account is required.');
    }
    final superRole = await (_db.select(_db.userRoles)
          ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
        .getSingle();
    if (user.roleId != superRole.id) {
      throw StateError('Only a Super Admin can perform this action.');
    }
    return user;
  }

  Future<List<MealSessionView>> prepareSessionsForDate({
    required String sessionDate,
    required String actorUserId,
  }) async {
    final mealTypes = await (_db.select(_db.mealTypes)
          ..where((m) => m.isActive.equals(true))
          ..orderBy([(m) => OrderingTerm.asc(m.displayOrder)]))
        .get();

    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      for (final meal in mealTypes) {
        final existing = await (_db.select(_db.mealSessions)
              ..where((s) =>
                  s.sessionDate.equals(sessionDate) &
                  s.mealTypeId.equals(meal.id)))
            .getSingleOrNull();
        if (existing == null) {
          await _db.into(_db.mealSessions).insert(
                MealSessionsCompanion.insert(
                  id: _uuid.v4(),
                  sessionDate: sessionDate,
                  mealTypeId: meal.id,
                  openedBy: actorUserId,
                  openedAt: now,
                ),
              );
        }
      }
    });

    return listSessionsForDate(sessionDate);
  }

  Future<List<MealSessionView>> listSessionsForDate(String sessionDate) async {
    final mealTypes = await (_db.select(_db.mealTypes)
          ..orderBy([(m) => OrderingTerm.asc(m.displayOrder)]))
        .get();
    final mealMap = {for (final m in mealTypes) m.id: m};

    final sessions = await (_db.select(_db.mealSessions)
          ..where((s) => s.sessionDate.equals(sessionDate)))
        .get();

    final memberAtts = await (_db.select(_db.memberMealAttendance)
          ..where((a) => a.status.equals('VALID')))
        .get();
    final guestAtts = await (_db.select(_db.guestMealAttendance)
          ..where((a) => a.status.equals('VALID')))
        .get();

    final views = sessions.map((s) {
      final meal = mealMap[s.mealTypeId]!;
      return MealSessionView(
        id: s.id,
        sessionDate: s.sessionDate,
        mealTypeId: s.mealTypeId,
        mealTypeCode: meal.code,
        mealTypeName: meal.name,
        startTime: meal.defaultStartTime,
        endTime: meal.defaultEndTime,
        status: s.status,
        memberCount: memberAtts.where((a) => a.mealSessionId == s.id).length,
        guestCount: guestAtts.where((a) => a.mealSessionId == s.id).length,
      );
    }).toList();

    views.sort(
      (a, b) => mealMap[a.mealTypeId]!
          .displayOrder
          .compareTo(mealMap[b.mealTypeId]!.displayOrder),
    );
    return views;
  }

  Future<void> closeMealSession({
    required String sessionId,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final session = await (_db.select(_db.mealSessions)
            ..where((s) => s.id.equals(sessionId)))
          .getSingleOrNull();
      if (session == null) throw StateError('Meal session not found.');
      if (session.status == 'CLOSED') return;

      await (_db.update(_db.mealSessions)..where((s) => s.id.equals(sessionId)))
          .write(
        MealSessionsCompanion(
          status: const Value('CLOSED'),
          closedBy: Value(actorUserId),
          closedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: 'MEAL_SESSION_CLOSED',
        entityType: 'MEAL_SESSION',
        entityId: sessionId,
        actorUserId: actorUserId,
        summary: 'Closed meal session ${session.sessionDate}.',
        createdAt: now,
      );
    });
  }

  Future<void> reopenMealSession({
    required String sessionId,
    required String superAdminUserId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reason is required to reopen a closed session.');
    }
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await _requireActiveSuperAdmin(superAdminUserId);
      final session = await (_db.select(_db.mealSessions)
            ..where((s) => s.id.equals(sessionId)))
          .getSingleOrNull();
      if (session == null) throw StateError('Meal session not found.');

      await (_db.update(_db.mealSessions)..where((s) => s.id.equals(sessionId)))
          .write(
        MealSessionsCompanion(
          status: const Value('REOPENED'),
          reopenedBy: Value(superAdminUserId),
          reopenedAt: Value(now),
          reopenReason: Value(reason.trim()),
        ),
      );

      await _audit.logEvent(
        eventType: 'MEAL_SESSION_REOPENED',
        entityType: 'MEAL_SESSION',
        entityId: sessionId,
        actorUserId: superAdminUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Reopened meal session ${session.sessionDate}.',
        reason: reason.trim(),
        createdAt: now,
      );
    });
  }

  Future<ScanAttendanceResult> scanQrForAttendance({
    required String rawQrToken,
    required String mealSessionId,
    required String recordedByUserId,
  }) async {
    final trimmed = rawQrToken.trim();
    if (trimmed.isEmpty) {
      return const ScanAttendanceResult(
        outcome: ScanOutcome.rejected,
        message: 'QR token cannot be empty.',
      );
    }

    if (trimmed.startsWith('ARMESS:GST:')) {
      try {
        final attId = await _guestRepo.recordGuestAttendanceByQr(
          rawQrToken: trimmed,
          mealSessionId: mealSessionId,
          recordedByUserId: recordedByUserId,
        );
        return ScanAttendanceResult(
          outcome: ScanOutcome.success,
          message: 'Guest attendance recorded.',
          isGuest: true,
          attendanceId: attId,
        );
      } catch (e) {
        final msg = e.toString().replaceFirst('Bad state: ', '');
        return ScanAttendanceResult(
          outcome: msg.contains('already recorded')
              ? ScanOutcome.duplicate
              : ScanOutcome.rejected,
          message: msg,
          isGuest: true,
        );
      }
    }

    final tokenHash = _hashToken(trimmed);
    final now = DateTime.now().toUtc();
    late ScanAttendanceResult result;

    await _db.transaction(() async {
      final session = await (_db.select(_db.mealSessions)
            ..where((s) => s.id.equals(mealSessionId)))
          .getSingleOrNull();
      if (session == null ||
          (session.status != 'OPEN' && session.status != 'REOPENED')) {
        result = const ScanAttendanceResult(
          outcome: ScanOutcome.rejected,
          message: 'Meal session is closed or unavailable.',
        );
        return;
      }

      final mealType = await (_db.select(_db.mealTypes)
            ..where((m) => m.id.equals(session.mealTypeId)))
          .getSingle();

      final cred = await (_db.select(_db.memberQrCredentials)
            ..where((q) => q.qrTokenHash.equals(tokenHash)))
          .getSingleOrNull();
      if (cred == null || !cred.isActive) {
        result = const ScanAttendanceResult(
          outcome: ScanOutcome.rejected,
          message: 'Invalid or replaced QR credential.',
        );
        return;
      }

      final member = await (_db.select(_db.members)
            ..where((m) => m.id.equals(cred.memberId)))
          .getSingle();
      final category = await (_db.select(_db.memberCategories)
            ..where((c) => c.id.equals(member.currentCategoryId)))
          .getSingle();

      if (member.status != 'ACTIVE') {
        result = ScanAttendanceResult(
          outcome: ScanOutcome.rejected,
          message: 'Member ${member.memberCode} is inactive.',
          memberId: member.id,
          memberCode: member.memberCode,
          displayName: member.fullName,
          categoryName: category.name,
          photoPath: member.photoPath,
          mealName: mealType.name,
        );
        return;
      }

      final existing = await (_db.select(_db.memberMealAttendance)
            ..where((a) =>
                a.mealSessionId.equals(mealSessionId) &
                a.memberId.equals(member.id) &
                a.status.equals('VALID')))
          .getSingleOrNull();
      if (existing != null) {
        result = ScanAttendanceResult(
          outcome: ScanOutcome.duplicate,
          message: 'Attendance Already Recorded',
          memberId: member.id,
          memberCode: member.memberCode,
          displayName: member.fullName,
          categoryName: category.name,
          photoPath: member.photoPath,
          mealName: mealType.name,
          attendanceId: existing.id,
        );
        return;
      }

      final effCatHistory = await (_db.select(_db.memberCategoryHistory)
            ..where((h) =>
                h.memberId.equals(member.id) &
                h.effectiveFromDate.isSmallerOrEqualValue(session.sessionDate))
            ..orderBy([(h) => OrderingTerm.desc(h.effectiveFromDate)])
            ..limit(1))
          .getSingleOrNull();
      final effectiveCategoryId =
          effCatHistory?.categoryId ?? member.currentCategoryId;

      final effCategory = await (_db.select(_db.memberCategories)
            ..where((c) => c.id.equals(effectiveCategoryId)))
          .getSingle();

      final rateRow = await (_db.select(_db.mealRates)
            ..where((r) =>
                r.memberCategoryId.equals(effectiveCategoryId) &
                r.mealTypeId.equals(session.mealTypeId) &
                r.effectiveFromDate.isSmallerOrEqualValue(session.sessionDate))
            ..orderBy([(r) => OrderingTerm.desc(r.effectiveFromDate)])
            ..limit(1))
          .getSingleOrNull();

      if (rateRow == null) {
        result = const ScanAttendanceResult(
          outcome: ScanOutcome.rejected,
          message: 'No applicable meal rate configured for this category.',
        );
        return;
      }

      final attId = _uuid.v4();
      await _db.into(_db.memberMealAttendance).insert(
            MemberMealAttendanceCompanion.insert(
              id: attId,
              mealSessionId: mealSessionId,
              memberId: member.id,
              memberCategoryIdSnapshot: effectiveCategoryId,
              appliedRatePaise: rateRow.memberRatePaise,
              qrCredentialId: Value(cred.id),
              recordedBy: recordedByUserId,
              recordedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'MEMBER_ATTENDANCE_RECORDED',
        entityType: 'MEMBER_MEAL_ATTENDANCE',
        entityId: attId,
        actorUserId: recordedByUserId,
        summary:
            'Recorded ${mealType.name} attendance for ${member.memberCode}.',
        afterData: {
          'memberId': member.id,
          'mealSessionId': mealSessionId,
          'appliedRatePaise': rateRow.memberRatePaise,
        },
        createdAt: now,
      );

      result = ScanAttendanceResult(
        outcome: ScanOutcome.success,
        message: 'Attendance recorded for ${member.fullName}',
        memberId: member.id,
        memberCode: member.memberCode,
        displayName: member.fullName,
        categoryName: effCategory.name,
        photoPath: member.photoPath,
        mealName: mealType.name,
        attendanceId: attId,
      );
    });

    return result;
  }

  Future<String> correctAttendance({
    required String superAdminUserId,
    required String action,
    String? targetAttendanceId,
    String? memberId,
    String? mealSessionId,
    String? newMealSessionId,
    required String reason,
  }) async {
    if (action != 'ADD' && action != 'VOID' && action != 'CHANGE_SESSION') {
      throw ArgumentError('Unsupported correction action: $action');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError('Correction reason is required.');
    }

    final now = DateTime.now().toUtc();
    final correctionId = _uuid.v4();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(superAdminUserId);

      String resolvedMemberId;
      String resolvedSessionId;
      String? resolvedTargetAttId = targetAttendanceId;
      Map<String, Object?>? originalSnap;
      late Map<String, Object?> correctedSnap;

      if (action == 'ADD') {
        if (memberId == null || mealSessionId == null) {
          throw ArgumentError('memberId and mealSessionId are required for ADD.');
        }
        final member = await (_db.select(_db.members)
              ..where((m) => m.id.equals(memberId)))
            .getSingleOrNull();
        if (member == null || member.status != 'ACTIVE') {
          throw StateError('Active member not found.');
        }

        final session = await (_db.select(_db.mealSessions)
              ..where((s) => s.id.equals(mealSessionId)))
            .getSingleOrNull();
        if (session == null) throw StateError('Meal session not found.');

        final dup = await (_db.select(_db.memberMealAttendance)
              ..where((a) =>
                  a.mealSessionId.equals(mealSessionId) &
                  a.memberId.equals(memberId) &
                  a.status.equals('VALID')))
            .getSingleOrNull();
        if (dup != null) {
          throw StateError('Valid attendance already exists for this session.');
        }

        final rateRow = await (_db.select(_db.mealRates)
              ..where((r) =>
                  r.memberCategoryId.equals(member.currentCategoryId) &
                  r.mealTypeId.equals(session.mealTypeId) &
                  r.effectiveFromDate
                      .isSmallerOrEqualValue(session.sessionDate))
              ..orderBy([(r) => OrderingTerm.desc(r.effectiveFromDate)])
              ..limit(1))
            .getSingle();

        final newAttId = _uuid.v4();
        await _db.into(_db.memberMealAttendance).insert(
              MemberMealAttendanceCompanion.insert(
                id: newAttId,
                mealSessionId: mealSessionId,
                memberId: memberId,
                memberCategoryIdSnapshot: member.currentCategoryId,
                appliedRatePaise: rateRow.memberRatePaise,
                qrCredentialId: const Value(null),
                recordedBy: superAdminUserId,
                recordedAt: now,
              ),
            );

        resolvedTargetAttId = newAttId;
        resolvedMemberId = memberId;
        resolvedSessionId = mealSessionId;
        correctedSnap = {
          'attendanceId': newAttId,
          'memberId': memberId,
          'mealSessionId': mealSessionId,
          'status': 'VALID',
        };
      } else {
        if (targetAttendanceId == null) {
          throw ArgumentError('targetAttendanceId is required for $action.');
        }
        final existing = await (_db.select(_db.memberMealAttendance)
              ..where((a) => a.id.equals(targetAttendanceId)))
            .getSingleOrNull();
        if (existing == null || existing.status != 'VALID') {
          throw StateError('Valid attendance record not found.');
        }

        resolvedMemberId = existing.memberId;
        resolvedSessionId = existing.mealSessionId;
        originalSnap = {
          'attendanceId': existing.id,
          'memberId': existing.memberId,
          'mealSessionId': existing.mealSessionId,
          'status': existing.status,
          'appliedRatePaise': existing.appliedRatePaise,
        };

        if (action == 'VOID') {
          await (_db.update(_db.memberMealAttendance)
                ..where((a) => a.id.equals(existing.id)))
              .write(
            MemberMealAttendanceCompanion(
              status: const Value('VOIDED'),
              voidReason: Value(reason.trim()),
            ),
          );
          correctedSnap = {
            ...originalSnap,
            'status': 'VOIDED',
            'voidReason': reason.trim(),
          };
        } else {
          // CHANGE_SESSION
          if (newMealSessionId == null ||
              newMealSessionId == existing.mealSessionId) {
            throw ArgumentError('A different destination session is required.');
          }
          final destSession = await (_db.select(_db.mealSessions)
                ..where((s) => s.id.equals(newMealSessionId)))
              .getSingleOrNull();
          if (destSession == null) {
            throw StateError('Destination meal session not found.');
          }
          final dup = await (_db.select(_db.memberMealAttendance)
                ..where((a) =>
                    a.mealSessionId.equals(newMealSessionId) &
                    a.memberId.equals(existing.memberId) &
                    a.status.equals('VALID')))
              .getSingleOrNull();
          if (dup != null) {
            throw StateError(
              'Member already has valid attendance in destination session.',
            );
          }

          final rateRow = await (_db.select(_db.mealRates)
                ..where((r) =>
                    r.memberCategoryId
                        .equals(existing.memberCategoryIdSnapshot) &
                    r.mealTypeId.equals(destSession.mealTypeId) &
                    r.effectiveFromDate
                        .isSmallerOrEqualValue(destSession.sessionDate))
                ..orderBy([(r) => OrderingTerm.desc(r.effectiveFromDate)])
                ..limit(1))
              .getSingle();

          await (_db.update(_db.memberMealAttendance)
                ..where((a) => a.id.equals(existing.id)))
              .write(
            MemberMealAttendanceCompanion(
              mealSessionId: Value(newMealSessionId),
              appliedRatePaise: Value(rateRow.memberRatePaise),
            ),
          );
          correctedSnap = {
            ...originalSnap,
            'mealSessionId': newMealSessionId,
            'appliedRatePaise': rateRow.memberRatePaise,
          };
        }
      }

      final approvalId = _uuid.v4();
      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'ATTENDANCE_CORRECTION',
              sourceType: 'ATTENDANCE_CORRECTION',
              sourceId: correctionId,
              requestedBy: superAdminUserId,
              requestedAt: now,
              requestReason: reason.trim(),
              status: const Value('APPROVED'),
              decidedBy: Value(superAdminUserId),
              decidedAt: Value(now),
              decisionReason: Value(reason.trim()),
            ),
          );

      await _db.into(_db.approvalActions).insert(
            ApprovalActionsCompanion.insert(
              id: _uuid.v4(),
              approvalRequestId: approvalId,
              action: 'APPROVE',
              actorUserId: superAdminUserId,
              reason: Value(reason.trim()),
              actedAt: now,
            ),
          );

      await _db.into(_db.attendanceCorrections).insert(
            AttendanceCorrectionsCompanion.insert(
              id: correctionId,
              action: action,
              targetAttendanceId: Value(resolvedTargetAttId),
              memberId: resolvedMemberId,
              mealSessionId: resolvedSessionId,
              newMealSessionId: Value(newMealSessionId),
              originalSnapshotJson: Value(
                originalSnap == null ? null : jsonEncode(originalSnap),
              ),
              correctedSnapshotJson: jsonEncode(correctedSnap),
              reason: reason.trim(),
              approvalRequestId: Value(approvalId),
              correctedBy: superAdminUserId,
              correctedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'ATTENDANCE_CORRECTED',
        entityType: 'ATTENDANCE_CORRECTION',
        entityId: correctionId,
        actorUserId: superAdminUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Attendance correction ($action) applied.',
        beforeData: originalSnap,
        afterData: correctedSnap,
        reason: reason.trim(),
        createdAt: now,
      );
    });

    return correctionId;
  }

  Future<DailyAttendanceDashboard> getDailyDashboard(String sessionDate) async {
    final sessions = await listSessionsForDate(sessionDate);
    final sessionIds = sessions.map((s) => s.id).toSet();

    final activeMembers = await (_db.select(_db.members)
          ..where((m) => m.status.equals('ACTIVE')))
        .get();
    final categories = await _db.select(_db.memberCategories).get();
    final catMap = {for (final c in categories) c.id: c.name};

    final validMemberAtts = await (_db.select(_db.memberMealAttendance)
          ..where((a) => a.status.equals('VALID')))
        .get();
    final todayAtts = validMemberAtts
        .where((a) => sessionIds.contains(a.mealSessionId))
        .toList();

    final presentIds = todayAtts.map((a) => a.memberId).toSet();
    final absentMembers = activeMembers
        .where((m) => !presentIds.contains(m.id))
        .map(
          (m) => AbsentMemberItem(
            memberId: m.id,
            memberCode: m.memberCode,
            fullName: m.fullName,
            categoryName: catMap[m.currentCategoryId] ?? '',
          ),
        )
        .toList();

    final categoryStats = categories.where((c) => c.isActive).map((c) {
      final catMembers =
          activeMembers.where((m) => m.currentCategoryId == c.id).toList();
      final catPresent =
          catMembers.where((m) => presentIds.contains(m.id)).length;
      return CategoryAttendanceStat(
        categoryName: c.name,
        presentCount: catPresent,
        totalActiveCount: catMembers.length,
      );
    }).toList();

    final totalGuestMeals =
        sessions.fold<int>(0, (sum, s) => sum + s.guestCount);

    return DailyAttendanceDashboard(
      sessionDate: sessionDate,
      totalActiveMembers: activeMembers.length,
      totalMemberMealsToday: todayAtts.length,
      totalGuestMealsToday: totalGuestMeals,
      sessions: sessions,
      categoryStats: categoryStats,
      presentMemberIds: presentIds,
      absentMembers: absentMembers,
    );
  }

  Future<List<MemberAttendanceView>> listMemberAttendance({
    String? startDate,
    String? endDate,
    String? mealTypeId,
    String? categoryId,
    String? memberId,
  }) async {
    final rows = await (_db.select(_db.memberMealAttendance)
          ..orderBy([(a) => OrderingTerm.desc(a.recordedAt)]))
        .get();
    final sessions = await _db.select(_db.mealSessions).get();
    final sessionMap = {for (final s in sessions) s.id: s};
    final mealTypes = await _db.select(_db.mealTypes).get();
    final mealMap = {for (final m in mealTypes) m.id: m.name};
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m};
    final categories = await _db.select(_db.memberCategories).get();
    final catMap = {for (final c in categories) c.id: c.name};

    return rows.where((a) {
      final s = sessionMap[a.mealSessionId];
      if (s == null) return false;
      if (startDate != null && s.sessionDate.compareTo(startDate) < 0) {
        return false;
      }
      if (endDate != null && s.sessionDate.compareTo(endDate) > 0) {
        return false;
      }
      if (mealTypeId != null && s.mealTypeId != mealTypeId) return false;
      if (categoryId != null && a.memberCategoryIdSnapshot != categoryId) {
        return false;
      }
      if (memberId != null && a.memberId != memberId) return false;
      return true;
    }).map((a) {
      final s = sessionMap[a.mealSessionId]!;
      final m = memberMap[a.memberId];
      return MemberAttendanceView(
        id: a.id,
        mealSessionId: a.mealSessionId,
        sessionDate: s.sessionDate,
        mealTypeName: mealMap[s.mealTypeId] ?? '',
        memberId: a.memberId,
        memberCode: m?.memberCode ?? '',
        memberName: m?.fullName ?? '',
        categoryName: catMap[a.memberCategoryIdSnapshot] ?? '',
        appliedRatePaise: a.appliedRatePaise,
        status: a.status,
        recordedAt: a.recordedAt,
      );
    }).toList();
  }
}
