import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/members/data/member_export_service.dart';
import 'package:armess_app/features/members/data/member_repository.dart';
import 'package:armess_app/features/members/domain/member_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestKeyStore implements KeyMaterialStore {
  final Map<String, String> _keys = {};

  @override
  Future<String?> readKey(String keyName) async => _keys[keyName];

  @override
  Future<void> writeKey(String keyName, String base64Value) async {
    _keys[keyName] = base64Value;
  }
}

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late MemberRepository memberRepo;
  late String actorId;
  late String officerCategoryId;
  late String staffCategoryId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    authRepo = AuthRepository(db);
    memberRepo = MemberRepository(
      db,
      cryptoService: CryptoService(keyStore: _TestKeyStore()),
    );

    await DatabaseSeeder.seedInitialData(db);
    await authRepo.createInitialSuperAdmin(
      loginId: 'root.admin',
      fullName: 'Root Admin',
      password: 'StrongPass1!',
    );
    final login = await authRepo.authenticate(
      loginId: 'root.admin',
      password: 'StrongPass1!',
    );
    actorId = login.userId!;

    final categories = await memberRepo.listCategories();
    officerCategoryId =
        categories.firstWhere((c) => c.code == 'OFFICER').id;
    staffCategoryId =
        categories.firstWhere((c) => c.code == 'STAFF').id;
  });

  tearDown(() async {
    await db.close();
  });

  test('registers members with sequential MEM codes, encrypted ID, and QR',
      () async {
    final m1Id = await memberRepo.createMember(
      createdByUserId: actorId,
      fullName: 'Maj. Vikram Singh',
      categoryId: officerCategoryId,
      joiningDate: '2026-11-01',
      officialId: 'OFF-9981',
      contacts: const [
        MemberContactInput(phoneNumber: '9876543210', isPrimary: true),
        MemberContactInput(
          phoneNumber: '9123456780',
          contactType: 'ALTERNATE',
        ),
      ],
    );

    final m2Id = await memberRepo.createMember(
      createdByUserId: actorId,
      fullName: 'Capt. Ananya Rao',
      categoryId: officerCategoryId,
      joiningDate: '2026-11-02',
    );

    final d1 = await memberRepo.getMemberDetail(m1Id);
    final d2 = await memberRepo.getMemberDetail(m2Id);

    expect(d1, isNotNull);
    expect(d1!.memberCode, 'MEM0001');
    expect(d1.officialId, 'OFF-9981');
    expect(d1.contacts.length, 2);
    expect(d1.contacts.where((c) => c.isPrimary).length, 1);
    expect(d1.activeQr, isNotNull);
    expect(d1.activeQr!.qrVersion, 1);

    expect(d2!.memberCode, 'MEM0002');

    // Search by Official ID via HMAC lookup hash
    final foundByOfficialId = await memberRepo.searchMembers(query: 'off-9981');
    expect(foundByOfficialId.length, 1);
    expect(foundByOfficialId.single.id, m1Id);

    // Search by alternate phone number
    final foundByPhone = await memberRepo.searchMembers(query: '9123456780');
    expect(foundByPhone.length, 1);
    expect(foundByPhone.single.id, m1Id);
  });

  test('category change preserves effective-dated history', () async {
    final memberId = await memberRepo.createMember(
      createdByUserId: actorId,
      fullName: 'Rohan Mehta',
      categoryId: staffCategoryId,
      joiningDate: '2026-10-01',
    );

    await memberRepo.changeMemberCategory(
      changedByUserId: actorId,
      memberId: memberId,
      newCategoryId: officerCategoryId,
      effectiveFromDate: '2026-11-15',
      reason: 'Commissioned',
    );

    final detail = await memberRepo.getMemberDetail(memberId);
    expect(detail!.categoryId, officerCategoryId);
    expect(detail.categoryHistory.length, 2);
  });

  test('status change records history and replacing QR invalidates old version',
      () async {
    final memberId = await memberRepo.createMember(
      createdByUserId: actorId,
      fullName: 'Suresh Nair',
      categoryId: staffCategoryId,
      joiningDate: '2026-10-01',
    );

    final beforeQr = (await memberRepo.getMemberDetail(memberId))!.activeQr!;
    final replacedQr = await memberRepo.replaceQrCredential(
      actorUserId: actorId,
      memberId: memberId,
      reason: 'Lost ID card',
    );

    expect(replacedQr.qrVersion, 2);
    expect(replacedQr.qrPayload, isNot(equals(beforeQr.qrPayload)));

    await memberRepo.setMemberStatus(
      changedByUserId: actorId,
      memberId: memberId,
      isActive: false,
      effectiveDate: '2026-11-20',
      reason: 'Posted out',
    );

    final detail = await memberRepo.getMemberDetail(memberId);
    expect(detail!.status, 'INACTIVE');
    expect(detail.statusHistory.length, 2);
  });

  test('exports member list to CSV and detail to PDF', () async {
    final memberId = await memberRepo.createMember(
      createdByUserId: actorId,
      fullName: 'Kiran Verma',
      categoryId: officerCategoryId,
      joiningDate: '2026-11-01',
    );

    final list = await memberRepo.searchMembers();
    final csv = MemberExportService.toCsv(list);
    expect(csv, contains('MEM0001'));
    expect(csv, contains('Kiran Verma'));

    final detail = await memberRepo.getMemberDetail(memberId);
    final pdfBytes = await MemberExportService.buildMemberDetailPdf(detail!);
    expect(pdfBytes.isNotEmpty, isTrue);
  });
}
