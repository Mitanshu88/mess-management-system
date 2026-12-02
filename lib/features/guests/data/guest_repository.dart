import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/crypto_service.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../payments/data/payment_repository.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/guest_models.dart';

class GuestRepository {
  GuestRepository(
    this._db, {
    CryptoService? cryptoService,
    AuditService? auditService,
    SequenceService? sequenceService,
    PaymentRepository? paymentRepository,
  })  : _crypto = cryptoService ?? CryptoService(),
        _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _payments = paymentRepository ?? PaymentRepository(_db);

  final AppDatabase _db;
  final CryptoService _crypto;
  final AuditService _audit;
  final SequenceService _sequences;
  final PaymentRepository _payments;

  static const _uuid = Uuid();

  String _generateRandomToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return 'ARMESS:GST:${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  String _hashToken(String rawToken) {
    return sha256.convert(utf8.encode(rawToken)).toString();
  }

  Future<List<MealType>> listMealTypes() async {
    return (_db.select(_db.mealTypes)
          ..where((m) => m.isActive.equals(true))
          ..orderBy([(m) => OrderingTerm.asc(m.displayOrder)]))
        .get();
  }

  Future<GuestPolicy> getActiveGuestPolicy() async {
    final row = await (_db.select(_db.guestPolicies)
          ..orderBy([(p) => OrderingTerm.desc(p.effectiveFromDate)])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) {
      throw StateError('Guest policy is missing. Run DatabaseSeeder first.');
    }
    return row;
  }

  Future<String> createPermanentGuest({
    required String createdByUserId,
    required String fullName,
    required String mobileNumber,
    String? defaultSponsorMemberId,
  }) async {
    final name = fullName.trim();
    final mobile = mobileNumber.trim();
    if (name.isEmpty) throw ArgumentError('Guest name is required.');
    if (mobile.isEmpty) {
      throw ArgumentError('Mobile number is required for permanent guests.');
    }

    final id = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      if (defaultSponsorMemberId != null) {
        final sponsor = await (_db.select(_db.members)
              ..where((m) => m.id.equals(defaultSponsorMemberId)))
            .getSingleOrNull();
        if (sponsor == null || sponsor.status != 'ACTIVE') {
          throw StateError('Default sponsor member must be active.');
        }
      }

      final guestCode = await _sequences.nextCode('GST', defaultPadLength: 4);

      await _db.into(_db.permanentGuests).insert(
            PermanentGuestsCompanion.insert(
              id: id,
              guestCode: guestCode,
              fullName: name,
              mobileNumber: mobile,
              defaultSponsorMemberId: Value(defaultSponsorMemberId),
              createdBy: createdByUserId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'PERMANENT_GUEST_CREATED',
        entityType: 'PERMANENT_GUEST',
        entityId: id,
        actorUserId: createdByUserId,
        summary: 'Registered permanent guest $guestCode ($name).',
        afterData: {'guestCode': guestCode, 'fullName': name},
        createdAt: now,
      );
    });

    return id;
  }

  Future<void> setPermanentGuestActive({
    required String actorUserId,
    required String permanentGuestId,
    required bool isActive,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final guest = await (_db.select(_db.permanentGuests)
            ..where((g) => g.id.equals(permanentGuestId)))
          .getSingleOrNull();
      if (guest == null) throw StateError('Permanent guest not found.');

      await (_db.update(_db.permanentGuests)
            ..where((g) => g.id.equals(permanentGuestId)))
          .write(
        PermanentGuestsCompanion(
          isActive: Value(isActive),
          updatedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: isActive
            ? 'PERMANENT_GUEST_ACTIVATED'
            : 'PERMANENT_GUEST_DEACTIVATED',
        entityType: 'PERMANENT_GUEST',
        entityId: permanentGuestId,
        actorUserId: actorUserId,
        summary:
            'Permanent guest ${guest.guestCode} marked ${isActive ? 'ACTIVE' : 'INACTIVE'}.',
        createdAt: now,
      );
    });
  }

  Future<List<PermanentGuestView>> listPermanentGuests({
    bool activeOnly = false,
    String? query,
  }) async {
    final rows = await (_db.select(_db.permanentGuests)
          ..orderBy([(g) => OrderingTerm.asc(g.guestCode)]))
        .get();

    final members = await _db.select(_db.members).get();
    final memberNames = {for (final m in members) m.id: m.fullName};
    final q = query?.trim().toLowerCase() ?? '';

    return rows.where((g) {
      if (activeOnly && !g.isActive) return false;
      if (q.isEmpty) return true;
      return g.guestCode.toLowerCase().contains(q) ||
          g.fullName.toLowerCase().contains(q) ||
          g.mobileNumber.toLowerCase().contains(q);
    }).map((g) {
      return PermanentGuestView(
        id: g.id,
        guestCode: g.guestCode,
        fullName: g.fullName,
        mobileNumber: g.mobileNumber,
        defaultSponsorMemberId: g.defaultSponsorMemberId,
        defaultSponsorName: g.defaultSponsorMemberId != null
            ? memberNames[g.defaultSponsorMemberId]
            : null,
        isActive: g.isActive,
        createdAt: g.createdAt,
      );
    }).toList();
  }

  Future<String> createGuestVisit({
    required String createdByUserId,
    required String guestType,
    String? permanentGuestId,
    required String guestName,
    String? mobileNumber,
    required String sponsorMemberId,
    required String visitStartDate,
    required String visitEndDate,
    required String billingMode,
    required List<String> mealTypeIds,
    String? overrideBySuperAdminUserId,
    String? limitOverrideReason,
  }) async {
    if (guestType != 'TEMPORARY' && guestType != 'PERMANENT') {
      throw ArgumentError('Invalid guest type.');
    }
    if (billingMode != 'SPONSOR_BILL' && billingMode != 'SEPARATE_BILL') {
      throw ArgumentError('Invalid billing mode.');
    }
    if (visitEndDate.compareTo(visitStartDate) < 0) {
      throw ArgumentError('Visit end date cannot be before start date.');
    }
    if (mealTypeIds.isEmpty) {
      throw ArgumentError('At least one meal type must be selected.');
    }

    final trimmedName = guestName.trim();
    if (trimmedName.isEmpty && guestType == 'TEMPORARY') {
      throw ArgumentError('Guest name is required.');
    }

    final rawToken = _generateRandomToken();
    final tokenHash = _hashToken(rawToken);
    final encryptedPayload = await _crypto.encryptField(rawToken);
    final visitId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final sponsor = await (_db.select(_db.members)
            ..where((m) => m.id.equals(sponsorMemberId)))
          .getSingleOrNull();
      if (sponsor == null || sponsor.status != 'ACTIVE') {
        throw StateError('Sponsor member must be active.');
      }

      var resolvedName = trimmedName;
      var resolvedMobile = mobileNumber?.trim();
      if (guestType == 'PERMANENT') {
        if (permanentGuestId == null) {
          throw ArgumentError('Permanent guest selection is required.');
        }
        final perm = await (_db.select(_db.permanentGuests)
              ..where((g) => g.id.equals(permanentGuestId)))
            .getSingleOrNull();
        if (perm == null || !perm.isActive) {
          throw StateError('Selected permanent guest is invalid or inactive.');
        }
        resolvedName = perm.fullName;
        resolvedMobile ??= perm.mobileNumber;
      }

      // Check daily limits across each day of the visit.
      final policy = await getActiveGuestPolicy();
      final activeVisits = await (_db.select(_db.guestVisits)
            ..where((v) => v.status.equals('ACTIVE')))
          .get();

      final startDt = DateTime.parse(visitStartDate);
      final endDt = DateTime.parse(visitEndDate);
      var limitBreached = false;
      String? breachMessage;

      for (var d = startDt;
          !d.isAfter(endDt);
          d = d.add(const Duration(days: 1))) {
        final iso = DateUtilities.formatIsoDate(d);
        final dayVisits = activeVisits.where(
          (v) =>
              v.visitStartDate.compareTo(iso) <= 0 &&
              v.visitEndDate.compareTo(iso) >= 0,
        );
        final memberCount =
            dayVisits.where((v) => v.sponsorMemberId == sponsorMemberId).length;
        final totalCount = dayVisits.length;

        if (memberCount >= policy.maxDailyGuestsPerMember) {
          limitBreached = true;
          breachMessage =
              'Daily guest limit per member (${policy.maxDailyGuestsPerMember}) reached on $iso.';
          break;
        }
        if (totalCount >= policy.maxDailyTotalGuests) {
          limitBreached = true;
          breachMessage =
              'Overall daily guest limit (${policy.maxDailyTotalGuests}) reached on $iso.';
          break;
        }
      }

      String? approvalId;
      if (limitBreached) {
        if (overrideBySuperAdminUserId == null ||
            (limitOverrideReason?.trim().isEmpty ?? true)) {
          throw GuestLimitExceededException(breachMessage!);
        }

        // Verify actor is an active Super Admin.
        final superRole = await (_db.select(_db.userRoles)
              ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
            .getSingle();
        final superUser = await (_db.select(_db.staffUsers)
              ..where((u) => u.id.equals(overrideBySuperAdminUserId)))
            .getSingleOrNull();
        if (superUser == null ||
            superUser.accountStatus != 'ACTIVE' ||
            superUser.roleId != superRole.id) {
          throw StateError('Only an active Super Admin can override limits.');
        }

        approvalId = _uuid.v4();
        await _db.into(_db.approvalRequests).insert(
              ApprovalRequestsCompanion.insert(
                id: approvalId,
                actionType: 'GUEST_LIMIT_OVERRIDE',
                sourceType: 'GUEST_VISIT',
                sourceId: visitId,
                requestedBy: createdByUserId,
                requestedAt: now,
                requestReason: limitOverrideReason!.trim(),
                status: const Value('APPROVED'),
                decidedBy: Value(overrideBySuperAdminUserId),
                decidedAt: Value(now),
                decisionReason: Value(limitOverrideReason.trim()),
              ),
            );
      }

      await _db.into(_db.guestVisits).insert(
            GuestVisitsCompanion.insert(
              id: visitId,
              guestType: guestType,
              permanentGuestId: Value(permanentGuestId),
              guestName: resolvedName,
              mobileNumber: Value(
                (resolvedMobile?.isEmpty ?? true) ? null : resolvedMobile,
              ),
              sponsorMemberId: sponsorMemberId,
              visitStartDate: visitStartDate,
              visitEndDate: visitEndDate,
              billingMode: billingMode,
              limitOverrideReason: Value(limitOverrideReason?.trim()),
              approvalRequestId: Value(approvalId),
              createdBy: createdByUserId,
              createdAt: now,
            ),
          );

      for (final mealId in mealTypeIds.toSet()) {
        await _db.into(_db.guestVisitMealTypes).insert(
              GuestVisitMealTypesCompanion.insert(
                id: _uuid.v4(),
                guestVisitId: visitId,
                mealTypeId: mealId,
              ),
            );
      }

      await _db.into(_db.guestQrCredentials).insert(
            GuestQrCredentialsCompanion.insert(
              id: _uuid.v4(),
              guestVisitId: visitId,
              qrTokenHash: tokenHash,
              qrPayloadEncrypted: encryptedPayload,
              expiresAfterDate: visitEndDate,
              issuedBy: createdByUserId,
              issuedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: limitBreached
            ? 'GUEST_VISIT_CREATED_WITH_OVERRIDE'
            : 'GUEST_VISIT_CREATED',
        entityType: 'GUEST_VISIT',
        entityId: visitId,
        actorUserId: createdByUserId,
        summary: 'Created $guestType guest visit for $resolvedName.',
        reason: limitOverrideReason?.trim(),
        createdAt: now,
      );
    });

    return visitId;
  }

  Future<void> cancelGuestVisit({
    required String actorUserId,
    required String guestVisitId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Cancellation reason is required.');
    }

    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final visit = await (_db.select(_db.guestVisits)
            ..where((v) => v.id.equals(guestVisitId)))
          .getSingleOrNull();
      if (visit == null) throw StateError('Guest visit not found.');
      if (visit.status == 'CANCELLED') return;

      await (_db.update(_db.guestVisits)
            ..where((v) => v.id.equals(guestVisitId)))
          .write(
        GuestVisitsCompanion(
          status: const Value('CANCELLED'),
          cancelReason: Value(reason.trim()),
          cancelledBy: Value(actorUserId),
          cancelledAt: Value(now),
        ),
      );

      await (_db.update(_db.guestQrCredentials)
            ..where((q) => q.guestVisitId.equals(guestVisitId)))
          .write(
        GuestQrCredentialsCompanion(
          isActive: const Value(false),
          revokedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: 'GUEST_VISIT_CANCELLED',
        entityType: 'GUEST_VISIT',
        entityId: guestVisitId,
        actorUserId: actorUserId,
        summary: 'Cancelled guest visit for ${visit.guestName}.',
        reason: reason.trim(),
        createdAt: now,
      );
    });
  }

  Future<String?> getVisitQrPayload(String guestVisitId) async {
    final cred = await (_db.select(_db.guestQrCredentials)
          ..where((q) =>
              q.guestVisitId.equals(guestVisitId) & q.isActive.equals(true)))
        .getSingleOrNull();
    if (cred == null) return null;
    return _crypto.decryptField(cred.qrPayloadEncrypted);
  }

  Future<List<GuestVisitView>> listGuestVisits({String? status}) async {
    final visits = await (_db.select(_db.guestVisits)
          ..orderBy([(v) => OrderingTerm.desc(v.createdAt)]))
        .get();
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m};
    final perms = await _db.select(_db.permanentGuests).get();
    final permMap = {for (final p in perms) p.id: p};
    final mealTypes = await _db.select(_db.mealTypes).get();
    final mealMap = {for (final m in mealTypes) m.id: m.name};
    final visitMeals = await _db.select(_db.guestVisitMealTypes).get();
    final creds = await _db.select(_db.guestQrCredentials).get();
    final credMap = {for (final c in creds) c.guestVisitId: c.isActive};

    return visits
        .where((v) => status == null || status.isEmpty || v.status == status)
        .map((v) {
      final sponsor = memberMap[v.sponsorMemberId];
      final perm =
          v.permanentGuestId != null ? permMap[v.permanentGuestId] : null;
      final mIds = visitMeals
          .where((vm) => vm.guestVisitId == v.id)
          .map((vm) => vm.mealTypeId)
          .toList();
      return GuestVisitView(
        id: v.id,
        guestType: v.guestType,
        permanentGuestId: v.permanentGuestId,
        permanentGuestCode: perm?.guestCode,
        guestName: v.guestName,
        mobileNumber: v.mobileNumber,
        sponsorMemberId: v.sponsorMemberId,
        sponsorMemberCode: sponsor?.memberCode ?? '',
        sponsorMemberName: sponsor?.fullName ?? '',
        visitStartDate: v.visitStartDate,
        visitEndDate: v.visitEndDate,
        billingMode: v.billingMode,
        status: v.status,
        limitOverrideReason: v.limitOverrideReason,
        mealTypeIds: mIds,
        mealTypeNames: mIds.map((id) => mealMap[id] ?? '').toList(),
        qrActive: credMap[v.id] ?? false,
        createdAt: v.createdAt,
      );
    }).toList();
  }

  Future<String> openMealSession({
    required String sessionDate,
    required String mealTypeId,
    required String openedByUserId,
  }) async {
    final existing = await (_db.select(_db.mealSessions)
          ..where((s) =>
              s.sessionDate.equals(sessionDate) &
              s.mealTypeId.equals(mealTypeId)))
        .getSingleOrNull();
    if (existing != null) {
      if (existing.status == 'CLOSED') {
        throw StateError('Meal session for $sessionDate is already closed.');
      }
      return existing.id;
    }

    final id = _uuid.v4();
    await _db.into(_db.mealSessions).insert(
          MealSessionsCompanion.insert(
            id: id,
            sessionDate: sessionDate,
            mealTypeId: mealTypeId,
            openedBy: openedByUserId,
            openedAt: DateTime.now().toUtc(),
          ),
        );
    return id;
  }

  Future<String> recordGuestAttendanceByQr({
    required String rawQrToken,
    required String mealSessionId,
    required String recordedByUserId,
  }) async {
    final tokenHash = _hashToken(rawQrToken.trim());
    final now = DateTime.now().toUtc();
    final attendanceId = _uuid.v4();

    await _db.transaction(() async {
      final session = await (_db.select(_db.mealSessions)
            ..where((s) => s.id.equals(mealSessionId)))
          .getSingleOrNull();
      if (session == null ||
          (session.status != 'OPEN' && session.status != 'REOPENED')) {
        throw StateError('Meal session is not open for attendance.');
      }

      final cred = await (_db.select(_db.guestQrCredentials)
            ..where((q) => q.qrTokenHash.equals(tokenHash)))
          .getSingleOrNull();
      if (cred == null || !cred.isActive) {
        throw StateError('Invalid or revoked guest QR credential.');
      }

      if (session.sessionDate.compareTo(cred.expiresAfterDate) > 0) {
        throw StateError('Guest QR credential has expired.');
      }

      final visit = await (_db.select(_db.guestVisits)
            ..where((v) => v.id.equals(cred.guestVisitId)))
          .getSingleOrNull();
      if (visit == null || visit.status != 'ACTIVE') {
        throw StateError('Guest visit is not active.');
      }

      if (session.sessionDate.compareTo(visit.visitStartDate) < 0 ||
          session.sessionDate.compareTo(visit.visitEndDate) > 0) {
        throw StateError('Attendance date is outside the authorised visit period.');
      }

      final allowedMeal = await (_db.select(_db.guestVisitMealTypes)
            ..where((m) =>
                m.guestVisitId.equals(visit.id) &
                m.mealTypeId.equals(session.mealTypeId)))
          .getSingleOrNull();
      if (allowedMeal == null) {
        throw StateError('Guest is not authorised for this meal type.');
      }

      final duplicate = await (_db.select(_db.guestMealAttendance)
            ..where((a) =>
                a.guestVisitId.equals(visit.id) &
                a.mealSessionId.equals(mealSessionId) &
                a.status.equals('VALID')))
          .getSingleOrNull();
      if (duplicate != null) {
        throw StateError('Guest attendance already recorded for this meal.');
      }

      // Resolve sponsor member category on attendance date.
      final catHistory = await (_db.select(_db.memberCategoryHistory)
            ..where((h) =>
                h.memberId.equals(visit.sponsorMemberId) &
                h.effectiveFromDate.isSmallerOrEqualValue(session.sessionDate))
            ..orderBy([(h) => OrderingTerm.desc(h.effectiveFromDate)])
            ..limit(1))
          .getSingleOrNull();

      final sponsor = await (_db.select(_db.members)
            ..where((m) => m.id.equals(visit.sponsorMemberId)))
          .getSingle();

      final categoryId = catHistory?.categoryId ?? sponsor.currentCategoryId;

      final rateRow = await (_db.select(_db.mealRates)
            ..where((r) =>
                r.memberCategoryId.equals(categoryId) &
                r.mealTypeId.equals(session.mealTypeId) &
                r.effectiveFromDate.isSmallerOrEqualValue(session.sessionDate))
            ..orderBy([(r) => OrderingTerm.desc(r.effectiveFromDate)])
            ..limit(1))
          .getSingleOrNull();

      if (rateRow == null) {
        throw StateError('No applicable guest meal rate configured.');
      }

      await _db.into(_db.guestMealAttendance).insert(
            GuestMealAttendanceCompanion.insert(
              id: attendanceId,
              guestVisitId: visit.id,
              mealSessionId: mealSessionId,
              attendanceDate: session.sessionDate,
              appliedRatePaise: rateRow.guestRatePaise,
              qrCredentialId: Value(cred.id),
              recordedBy: recordedByUserId,
              recordedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'GUEST_ATTENDANCE_RECORDED',
        entityType: 'GUEST_MEAL_ATTENDANCE',
        entityId: attendanceId,
        actorUserId: recordedByUserId,
        summary:
            'Recorded guest attendance for ${visit.guestName} on ${session.sessionDate}.',
        afterData: {'appliedRatePaise': rateRow.guestRatePaise},
        createdAt: now,
      );
    });

    return attendanceId;
  }

  Future<String> generateGuestInvoice({
    required String guestVisitId,
    required String createdByUserId,
  }) async {
    final invoiceId = _uuid.v4();
    final now = DateTime.now().toUtc();
    final today = DateUtilities.todayIstIsoDate(now);

    await _db.transaction(() async {
      final visit = await (_db.select(_db.guestVisits)
            ..where((v) => v.id.equals(guestVisitId)))
          .getSingleOrNull();
      if (visit == null) throw StateError('Guest visit not found.');
      if (visit.billingMode != 'SEPARATE_BILL') {
        throw StateError('Visit is configured for SPONSOR_BILL, not SEPARATE_BILL.');
      }

      final attendances = await (_db.select(_db.guestMealAttendance)
            ..where((a) =>
                a.guestVisitId.equals(guestVisitId) & a.status.equals('VALID')))
          .get();

      final existingLines = await (_db.select(_db.guestInvoiceLines)
            ..where((l) => l.isReversed.equals(false)))
          .get();
      final billedAttendanceIds =
          existingLines.map((l) => l.guestAttendanceId).toSet();

      final unbilled = attendances
          .where((a) => !billedAttendanceIds.contains(a.id))
          .toList();

      if (unbilled.isEmpty) {
        throw StateError('No unbilled guest attendance records found.');
      }

      final totalPaise =
          unbilled.fold<int>(0, (sum, a) => sum + a.appliedRatePaise);
      final invoiceNo =
          await _sequences.nextCode('GINV', defaultPadLength: 6);

      await _db.into(_db.guestInvoices).insert(
            GuestInvoicesCompanion.insert(
              id: invoiceId,
              invoiceNo: invoiceNo,
              guestVisitId: guestVisitId,
              invoiceDate: today,
              totalAmountPaise: totalPaise,
              status: const Value('FINALISED'),
              createdBy: createdByUserId,
              createdAt: now,
            ),
          );

      for (final att in unbilled) {
        await _db.into(_db.guestInvoiceLines).insert(
              GuestInvoiceLinesCompanion.insert(
                id: _uuid.v4(),
                guestInvoiceId: invoiceId,
                guestAttendanceId: att.id,
                description: 'Guest Meal (${att.attendanceDate})',
                ratePaise: att.appliedRatePaise,
                amountPaise: att.appliedRatePaise,
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'GUEST_INVOICE_GENERATED',
        entityType: 'GUEST_INVOICE',
        entityId: invoiceId,
        actorUserId: createdByUserId,
        summary: 'Generated guest invoice $invoiceNo for ${visit.guestName}.',
        afterData: {'totalAmountPaise': totalPaise},
        createdAt: now,
      );
    });

    return invoiceId;
  }

  Future<void> recordGuestInvoicePayment({
    required String invoiceId,
    required int amountPaise,
    required String actorUserId,
    String paymentMethodCode = 'CASH',
  }) async {
    await _payments.postGuestInvoicePayment(
      guestInvoiceId: invoiceId,
      lines: [
        PaymentLineInput(
          paymentMethodCode: paymentMethodCode,
          amountPaise: amountPaise,
        ),
      ],
      receivedByUserId: actorUserId,
    );
  }

  Future<List<GuestAttendanceView>> listGuestAttendance() async {
    final rows = await (_db.select(_db.guestMealAttendance)
          ..orderBy([(a) => OrderingTerm.desc(a.recordedAt)]))
        .get();
    final visits = await _db.select(_db.guestVisits).get();
    final visitMap = {for (final v in visits) v.id: v};
    final sessions = await _db.select(_db.mealSessions).get();
    final sessionMap = {for (final s in sessions) s.id: s};
    final mealTypes = await _db.select(_db.mealTypes).get();
    final mealMap = {for (final m in mealTypes) m.id: m.name};

    return rows.map((a) {
      final visit = visitMap[a.guestVisitId];
      final session = sessionMap[a.mealSessionId];
      return GuestAttendanceView(
        id: a.id,
        guestVisitId: a.guestVisitId,
        guestName: visit?.guestName ?? 'Guest',
        mealTypeName:
            session != null ? (mealMap[session.mealTypeId] ?? '') : '',
        attendanceDate: a.attendanceDate,
        appliedRatePaise: a.appliedRatePaise,
        status: a.status,
        recordedAt: a.recordedAt,
      );
    }).toList();
  }

  Future<List<GuestInvoiceView>> listGuestInvoices() async {
    final rows = await (_db.select(_db.guestInvoices)
          ..orderBy([(i) => OrderingTerm.desc(i.createdAt)]))
        .get();
    final visits = await _db.select(_db.guestVisits).get();
    final visitMap = {for (final v in visits) v.id: v};

    return rows.map((i) {
      return GuestInvoiceView(
        id: i.id,
        invoiceNo: i.invoiceNo,
        guestVisitId: i.guestVisitId,
        guestName: visitMap[i.guestVisitId]?.guestName ?? 'Guest',
        invoiceDate: i.invoiceDate,
        totalAmountPaise: i.totalAmountPaise,
        paidAmountPaise: i.paidAmountPaise,
        status: i.status,
      );
    }).toList();
  }
}
