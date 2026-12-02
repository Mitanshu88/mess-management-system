import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/crypto_service.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../domain/member_models.dart';

class MemberRepository {
  MemberRepository(
    this._db, {
    CryptoService? cryptoService,
    AuditService? auditService,
    SequenceService? sequenceService,
  })  : _crypto = cryptoService ?? CryptoService(),
        _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db);

  final AppDatabase _db;
  final CryptoService _crypto;
  final AuditService _audit;
  final SequenceService _sequences;

  static const _uuid = Uuid();

  Future<String> _buildQrPayload(String memberId, int version) async {
    final sig = await _crypto.computeLookupHash('QR:$memberId:v$version');
    return 'ARMESS:MEM:$memberId:v$version:${sig.substring(0, 16)}';
  }

  String _hashQrToken(String payload) {
    return sha256.convert(utf8.encode(payload)).toString();
  }

  Future<List<MemberCategory>> listCategories({bool activeOnly = true}) async {
    final query = _db.select(_db.memberCategories);
    if (activeOnly) {
      query.where((c) => c.isActive.equals(true));
    }
    query.orderBy([(c) => OrderingTerm.asc(c.name)]);
    return query.get();
  }

  Future<String> createMember({
    required String createdByUserId,
    required String fullName,
    required String categoryId,
    required String joiningDate,
    String? rankDesignation,
    String? officialId,
    String? email,
    String? departmentUnit,
    String? address,
    String? photoPath,
    List<MemberContactInput> contacts = const [],
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    final validContacts = contacts
        .where((c) => c.phoneNumber.trim().isNotEmpty)
        .toList();

    final trimmedOfficialId = officialId?.trim();
    String? encryptedOfficialId;
    String? officialIdHash;
    if (trimmedOfficialId != null && trimmedOfficialId.isNotEmpty) {
      encryptedOfficialId = await _crypto.encryptField(trimmedOfficialId);
      officialIdHash = await _crypto.computeLookupHash(trimmedOfficialId);
    }

    final memberId = _uuid.v4();
    final qrPayload = await _buildQrPayload(memberId, 1);
    final qrTokenHash = _hashQrToken(qrPayload);
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final category = await (_db.select(_db.memberCategories)
            ..where((c) => c.id.equals(categoryId) & c.isActive.equals(true)))
          .getSingleOrNull();
      if (category == null) {
        throw StateError('Selected member category is invalid or inactive.');
      }

      if (officialIdHash != null) {
        final dup = await (_db.select(_db.memberSensitiveProfiles)
              ..where((p) => p.officialIdHmacHash.equals(officialIdHash!)))
            .getSingleOrNull();
        if (dup != null) {
          throw StateError(
            'A member with this Official ID already exists.',
          );
        }
      }

      final memberCode = await _sequences.nextCode('MEM', defaultPadLength: 4);

      await _db.into(_db.members).insert(
            MembersCompanion.insert(
              id: memberId,
              memberCode: memberCode,
              fullName: trimmedName,
              currentCategoryId: categoryId,
              joiningDate: joiningDate,
              rankDesignation: Value(rankDesignation?.trim()),
              email: Value(email?.trim()),
              departmentUnit: Value(departmentUnit?.trim()),
              address: Value(address?.trim()),
              photoPath: Value(photoPath?.trim()),
              status: const Value('ACTIVE'),
              createdBy: createdByUserId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _replaceContactsInTx(memberId, validContacts, now);

      if (encryptedOfficialId != null && officialIdHash != null) {
        await _db.into(_db.memberSensitiveProfiles).insert(
              MemberSensitiveProfilesCompanion.insert(
                id: _uuid.v4(),
                memberId: memberId,
                officialIdEncrypted: encryptedOfficialId,
                officialIdHmacHash: officialIdHash,
                updatedBy: createdByUserId,
                updatedAt: now,
              ),
            );
      }

      await _db.into(_db.memberCategoryHistory).insert(
            MemberCategoryHistoryCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              categoryId: categoryId,
              effectiveFromDate: joiningDate,
              reason: 'Initial registration',
              changedBy: createdByUserId,
              createdAt: now,
            ),
          );

      await _db.into(_db.memberStatusHistory).insert(
            MemberStatusHistoryCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              previousStatus: const Value(null),
              newStatus: 'ACTIVE',
              effectiveDate: joiningDate,
              reason: 'Initial registration',
              changedBy: createdByUserId,
              createdAt: now,
            ),
          );

      await _db.into(_db.memberQrCredentials).insert(
            MemberQrCredentialsCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              qrTokenHash: qrTokenHash,
              qrVersion: 1,
              issuedBy: createdByUserId,
              issuedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'MEMBER_REGISTERED',
        entityType: 'MEMBER',
        entityId: memberId,
        actorUserId: createdByUserId,
        summary: 'Registered member $memberCode ($trimmedName).',
        afterData: {
          'memberCode': memberCode,
          'fullName': trimmedName,
          'categoryId': categoryId,
          'joiningDate': joiningDate,
        },
        createdAt: now,
      );
    });

    return memberId;
  }

  Future<void> _replaceContactsInTx(
    String memberId,
    List<MemberContactInput> contacts,
    DateTime now,
  ) async {
    await (_db.update(_db.memberContacts)
          ..where((c) => c.memberId.equals(memberId) & c.isActive.equals(true)))
        .write(
      MemberContactsCompanion(
        isActive: const Value(false),
        isPrimary: const Value(false),
        updatedAt: Value(now),
      ),
    );

    if (contacts.isEmpty) return;

    var primaryAssigned = false;
    for (var i = 0; i < contacts.length; i++) {
      final c = contacts[i];
      final makePrimary =
          c.isPrimary ? !primaryAssigned : (!primaryAssigned && i == 0);
      if (makePrimary) primaryAssigned = true;

      await _db.into(_db.memberContacts).insert(
            MemberContactsCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              contactType: Value(c.contactType),
              phoneNumber: c.phoneNumber.trim(),
              isPrimary: Value(makePrimary),
              isActive: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
  }

  Future<void> updateMember({
    required String updatedByUserId,
    required String memberId,
    required String fullName,
    String? rankDesignation,
    String? officialId,
    String? email,
    String? departmentUnit,
    String? address,
    String? photoPath,
    List<MemberContactInput>? contacts,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    final trimmedOfficialId = officialId?.trim();
    String? encryptedOfficialId;
    String? officialIdHash;
    if (trimmedOfficialId != null && trimmedOfficialId.isNotEmpty) {
      encryptedOfficialId = await _crypto.encryptField(trimmedOfficialId);
      officialIdHash = await _crypto.computeLookupHash(trimmedOfficialId);
    }

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.members)
            ..where((m) => m.id.equals(memberId)))
          .getSingleOrNull();
      if (existing == null) {
        throw StateError('Member not found.');
      }

      if (officialIdHash != null) {
        final dup = await (_db.select(_db.memberSensitiveProfiles)
              ..where((p) =>
                  p.officialIdHmacHash.equals(officialIdHash!) &
                  p.memberId.equals(memberId).not()))
            .getSingleOrNull();
        if (dup != null) {
          throw StateError('Another member already uses this Official ID.');
        }
      }

      await (_db.update(_db.members)..where((m) => m.id.equals(memberId)))
          .write(
        MembersCompanion(
          fullName: Value(trimmedName),
          rankDesignation: Value(rankDesignation?.trim()),
          email: Value(email?.trim()),
          departmentUnit: Value(departmentUnit?.trim()),
          address: Value(address?.trim()),
          photoPath: Value(photoPath?.trim()),
          updatedAt: Value(now),
        ),
      );

      if (contacts != null) {
        final valid =
            contacts.where((c) => c.phoneNumber.trim().isNotEmpty).toList();
        await _replaceContactsInTx(memberId, valid, now);
      }

      if (encryptedOfficialId != null && officialIdHash != null) {
        final existingProfile = await (_db.select(_db.memberSensitiveProfiles)
              ..where((p) => p.memberId.equals(memberId)))
            .getSingleOrNull();
        if (existingProfile == null) {
          await _db.into(_db.memberSensitiveProfiles).insert(
                MemberSensitiveProfilesCompanion.insert(
                  id: _uuid.v4(),
                  memberId: memberId,
                  officialIdEncrypted: encryptedOfficialId!,
                  officialIdHmacHash: officialIdHash!,
                  updatedBy: updatedByUserId,
                  updatedAt: now,
                ),
              );
        } else {
          await (_db.update(_db.memberSensitiveProfiles)
                ..where((p) => p.memberId.equals(memberId)))
              .write(
            MemberSensitiveProfilesCompanion(
              officialIdEncrypted: Value(encryptedOfficialId!),
              officialIdHmacHash: Value(officialIdHash!),
              updatedBy: Value(updatedByUserId),
              updatedAt: Value(now),
            ),
          );
        }
      }

      await _audit.logEvent(
        eventType: 'MEMBER_UPDATED',
        entityType: 'MEMBER',
        entityId: memberId,
        actorUserId: updatedByUserId,
        summary: 'Updated member ${existing.memberCode} ($trimmedName).',
        beforeData: {'fullName': existing.fullName},
        afterData: {'fullName': trimmedName},
        createdAt: now,
      );
    });
  }

  Future<void> changeMemberCategory({
    required String changedByUserId,
    required String memberId,
    required String newCategoryId,
    required String effectiveFromDate,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reason is required for category change.');
    }

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final member = await (_db.select(_db.members)
            ..where((m) => m.id.equals(memberId)))
          .getSingleOrNull();
      if (member == null) {
        throw StateError('Member not found.');
      }

      final category = await (_db.select(_db.memberCategories)
            ..where(
                (c) => c.id.equals(newCategoryId) & c.isActive.equals(true)))
          .getSingleOrNull();
      if (category == null) {
        throw StateError('Target category is invalid or inactive.');
      }

      // Close previous open-ended category history record.
      await (_db.update(_db.memberCategoryHistory)
            ..where((h) =>
                h.memberId.equals(memberId) & h.effectiveToDate.isNull()))
          .write(
        MemberCategoryHistoryCompanion(
          effectiveToDate: Value(effectiveFromDate),
        ),
      );

      await _db.into(_db.memberCategoryHistory).insert(
            MemberCategoryHistoryCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              categoryId: newCategoryId,
              effectiveFromDate: effectiveFromDate,
              reason: reason.trim(),
              changedBy: changedByUserId,
              createdAt: now,
            ),
          );

      if (effectiveFromDate.compareTo(DateUtilities.todayIstIsoDate()) <= 0) {
        await (_db.update(_db.members)..where((m) => m.id.equals(memberId)))
            .write(
          MembersCompanion(
            currentCategoryId: Value(newCategoryId),
            updatedAt: Value(now),
          ),
        );
      }

      await _audit.logEvent(
        eventType: 'MEMBER_CATEGORY_CHANGED',
        entityType: 'MEMBER',
        entityId: memberId,
        actorUserId: changedByUserId,
        summary:
            'Member ${member.memberCode} category changed effective $effectiveFromDate.',
        beforeData: {'categoryId': member.currentCategoryId},
        afterData: {
          'categoryId': newCategoryId,
          'effectiveFromDate': effectiveFromDate,
        },
        reason: reason.trim(),
        createdAt: now,
      );
    });
  }

  Future<void> setMemberStatus({
    required String changedByUserId,
    required String memberId,
    required bool isActive,
    required String effectiveDate,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reason is required for status change.');
    }

    final newStatus = isActive ? 'ACTIVE' : 'INACTIVE';
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final member = await (_db.select(_db.members)
            ..where((m) => m.id.equals(memberId)))
          .getSingleOrNull();
      if (member == null) {
        throw StateError('Member not found.');
      }

      if (member.status == newStatus) return;

      await (_db.update(_db.members)..where((m) => m.id.equals(memberId)))
          .write(
        MembersCompanion(
          status: Value(newStatus),
          deactivatedDate: Value(isActive ? null : effectiveDate),
          updatedAt: Value(now),
        ),
      );

      await _db.into(_db.memberStatusHistory).insert(
            MemberStatusHistoryCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              previousStatus: Value(member.status),
              newStatus: newStatus,
              effectiveDate: effectiveDate,
              reason: reason.trim(),
              changedBy: changedByUserId,
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: isActive ? 'MEMBER_ACTIVATED' : 'MEMBER_DEACTIVATED',
        entityType: 'MEMBER',
        entityId: memberId,
        actorUserId: changedByUserId,
        summary: 'Member ${member.memberCode} marked $newStatus.',
        beforeData: {'status': member.status},
        afterData: {'status': newStatus, 'effectiveDate': effectiveDate},
        reason: reason.trim(),
        createdAt: now,
      );
    });
  }

  Future<MemberQrInfo> replaceQrCredential({
    required String actorUserId,
    required String memberId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reason is required to replace a QR credential.');
    }

    final now = DateTime.now().toUtc();
    late MemberQrInfo result;

    await _db.transaction(() async {
      final member = await (_db.select(_db.members)
            ..where((m) => m.id.equals(memberId)))
          .getSingleOrNull();
      if (member == null) {
        throw StateError('Member not found.');
      }

      final currentActive = await (_db.select(_db.memberQrCredentials)
            ..where(
                (q) => q.memberId.equals(memberId) & q.isActive.equals(true)))
          .getSingleOrNull();

      final maxVerRow = await (_db.select(_db.memberQrCredentials)
            ..where((q) => q.memberId.equals(memberId))
            ..orderBy([(q) => OrderingTerm.desc(q.qrVersion)])
            ..limit(1))
          .getSingleOrNull();

      final nextVersion = (maxVerRow?.qrVersion ?? 0) + 1;

      if (currentActive != null) {
        await (_db.update(_db.memberQrCredentials)
              ..where((q) => q.id.equals(currentActive.id)))
            .write(
          MemberQrCredentialsCompanion(
            isActive: const Value(false),
            revokedBy: Value(actorUserId),
            revokedAt: Value(now),
            revokedReason: Value(reason.trim()),
          ),
        );
      }

      final payload = await _buildQrPayload(memberId, nextVersion);
      final tokenHash = _hashQrToken(payload);
      final newId = _uuid.v4();

      await _db.into(_db.memberQrCredentials).insert(
            MemberQrCredentialsCompanion.insert(
              id: newId,
              memberId: memberId,
              qrTokenHash: tokenHash,
              qrVersion: nextVersion,
              issuedBy: actorUserId,
              issuedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'MEMBER_QR_REPLACED',
        entityType: 'MEMBER',
        entityId: memberId,
        actorUserId: actorUserId,
        summary:
            'Replaced QR credential for ${member.memberCode} (v$nextVersion).',
        reason: reason.trim(),
        createdAt: now,
      );

      result = MemberQrInfo(
        credentialId: newId,
        qrVersion: nextVersion,
        qrPayload: payload,
        issuedAt: now,
      );
    });

    return result;
  }

  Future<List<MemberListItem>> searchMembers({
    String? query,
    String? categoryId,
    String? status,
  }) async {
    final trimmedQuery = query?.trim() ?? '';
    String? officialIdMatchMemberId;
    if (trimmedQuery.isNotEmpty) {
      final hmacHash = await _crypto.computeLookupHash(trimmedQuery);
      final sensitive = await (_db.select(_db.memberSensitiveProfiles)
            ..where((p) => p.officialIdHmacHash.equals(hmacHash)))
          .getSingleOrNull();
      officialIdMatchMemberId = sensitive?.memberId;
    }

    final categories = await _db.select(_db.memberCategories).get();
    final categoryMap = {for (final c in categories) c.id: c.name};

    final allContacts = await (_db.select(_db.memberContacts)
          ..where((c) => c.isActive.equals(true)))
        .get();
    final primaryPhoneMap = <String, String>{};
    final allPhonesByMember = <String, List<String>>{};
    for (final c in allContacts) {
      allPhonesByMember.putIfAbsent(c.memberId, () => []).add(c.phoneNumber);
      if (c.isPrimary) {
        primaryPhoneMap[c.memberId] = c.phoneNumber;
      }
    }

    final membersQuery = _db.select(_db.members)
      ..orderBy([(m) => OrderingTerm.asc(m.memberCode)]);
    final rows = await membersQuery.get();

    final lowerQuery = trimmedQuery.toLowerCase();
    return rows.where((m) {
      if (categoryId != null &&
          categoryId.isNotEmpty &&
          m.currentCategoryId != categoryId) {
        return false;
      }
      if (status != null && status.isNotEmpty && m.status != status) {
        return false;
      }
      if (lowerQuery.isEmpty) return true;

      if (m.id == officialIdMatchMemberId) return true;
      if (m.memberCode.toLowerCase().contains(lowerQuery)) return true;
      if (m.fullName.toLowerCase().contains(lowerQuery)) return true;
      if ((m.departmentUnit ?? '').toLowerCase().contains(lowerQuery)) {
        return true;
      }
      final phones = allPhonesByMember[m.id] ?? const [];
      if (phones.any((p) => p.toLowerCase().contains(lowerQuery))) return true;
      return false;
    }).map((m) {
      return MemberListItem(
        id: m.id,
        memberCode: m.memberCode,
        fullName: m.fullName,
        categoryId: m.currentCategoryId,
        categoryName: categoryMap[m.currentCategoryId] ?? 'Unknown',
        joiningDate: m.joiningDate,
        status: m.status,
        primaryPhone: primaryPhoneMap[m.id],
        rankDesignation: m.rankDesignation,
        departmentUnit: m.departmentUnit,
      );
    }).toList();
  }

  Future<MemberDetail?> getMemberDetail(String memberId) async {
    final member = await (_db.select(_db.members)
          ..where((m) => m.id.equals(memberId)))
        .getSingleOrNull();
    if (member == null) return null;

    final categories = await _db.select(_db.memberCategories).get();
    final categoryMap = {for (final c in categories) c.id: c.name};

    final contacts = await (_db.select(_db.memberContacts)
          ..where((c) => c.memberId.equals(memberId) & c.isActive.equals(true))
          ..orderBy([(c) => OrderingTerm.desc(c.isPrimary)]))
        .get();

    final sensitive = await (_db.select(_db.memberSensitiveProfiles)
          ..where((p) => p.memberId.equals(memberId)))
        .getSingleOrNull();
    String? decryptedOfficialId;
    if (sensitive != null) {
      decryptedOfficialId =
          await _crypto.decryptField(sensitive.officialIdEncrypted);
    }

    final catHistory = await (_db.select(_db.memberCategoryHistory)
          ..where((h) => h.memberId.equals(memberId))
          ..orderBy([(h) => OrderingTerm.desc(h.effectiveFromDate)]))
        .get();

    final statusHistory = await (_db.select(_db.memberStatusHistory)
          ..where((h) => h.memberId.equals(memberId))
          ..orderBy([(h) => OrderingTerm.desc(h.createdAt)]))
        .get();

    final docs = await (_db.select(_db.memberDocuments)
          ..where((d) => d.memberId.equals(memberId) & d.isActive.equals(true))
          ..orderBy([(d) => OrderingTerm.desc(d.uploadedAt)]))
        .get();

    final activeQrRow = await (_db.select(_db.memberQrCredentials)
          ..where((q) => q.memberId.equals(memberId) & q.isActive.equals(true)))
        .getSingleOrNull();

    MemberQrInfo? activeQr;
    if (activeQrRow != null) {
      final payload = await _buildQrPayload(memberId, activeQrRow.qrVersion);
      activeQr = MemberQrInfo(
        credentialId: activeQrRow.id,
        qrVersion: activeQrRow.qrVersion,
        qrPayload: payload,
        issuedAt: activeQrRow.issuedAt,
      );
    }

    return MemberDetail(
      id: member.id,
      memberCode: member.memberCode,
      fullName: member.fullName,
      categoryId: member.currentCategoryId,
      categoryName: categoryMap[member.currentCategoryId] ?? 'Unknown',
      joiningDate: member.joiningDate,
      status: member.status,
      deactivatedDate: member.deactivatedDate,
      rankDesignation: member.rankDesignation,
      officialId: decryptedOfficialId,
      email: member.email,
      departmentUnit: member.departmentUnit,
      address: member.address,
      photoPath: member.photoPath,
      contacts: contacts
          .map(
            (c) => MemberContactView(
              id: c.id,
              contactType: c.contactType,
              phoneNumber: c.phoneNumber,
              isPrimary: c.isPrimary,
            ),
          )
          .toList(),
      categoryHistory: catHistory
          .map(
            (h) => MemberCategoryHistoryView(
              id: h.id,
              categoryId: h.categoryId,
              categoryName: categoryMap[h.categoryId] ?? 'Unknown',
              effectiveFromDate: h.effectiveFromDate,
              effectiveToDate: h.effectiveToDate,
              reason: h.reason,
              createdAt: h.createdAt,
            ),
          )
          .toList(),
      statusHistory: statusHistory
          .map(
            (h) => MemberStatusHistoryView(
              id: h.id,
              previousStatus: h.previousStatus,
              newStatus: h.newStatus,
              effectiveDate: h.effectiveDate,
              reason: h.reason,
              createdAt: h.createdAt,
            ),
          )
          .toList(),
      documents: docs
          .map(
            (d) => MemberDocumentView(
              id: d.id,
              documentType: d.documentType,
              documentTitle: d.documentTitle,
              filePath: d.filePath,
              uploadedAt: d.uploadedAt,
            ),
          )
          .toList(),
      activeQr: activeQr,
    );
  }
}
