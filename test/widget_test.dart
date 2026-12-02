import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_provider.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/auth/data/secure_session_storage.dart';
import 'package:armess_app/features/auth/presentation/auth_providers.dart';
import 'package:armess_app/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestSecureStorage extends SecureSessionStorage {
  StoredSession? _session;

  @override
  Future<void> saveSession({
    required String token,
    required String userId,
    required String sessionId,
  }) async {
    _session = StoredSession(
      token: token,
      userId: userId,
      sessionId: sessionId,
    );
  }

  @override
  Future<StoredSession?> readSession() async => _session;

  @override
  Future<void> clearSession() async {
    _session = null;
  }
}

void main() {
  late AppDatabase db;
  late _TestSecureStorage storage;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    storage = _TestSecureStorage();
    await DatabaseSeeder.seedInitialData(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestApp() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        secureSessionStorageProvider.overrideWithValue(storage),
      ],
      child: const ArmessApp(),
    );
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      if (finder.evaluate().isNotEmpty) return;
    }
  }

  testWidgets('First-run routes to InitialSetupScreen', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await pumpUntilFound(tester, find.text('Create Super Admin'));

    expect(find.text('Create Super Admin'), findsOneWidget);
    expect(find.text('Complete Initial Setup'), findsOneWidget);
  });

  testWidgets('Existing Super Admin without session routes to LoginScreen',
      (tester) async {
    await tester.runAsync(() async {
      final repo = AuthRepository(db);
      await repo.createInitialSuperAdmin(
        loginId: 'root.admin',
        fullName: 'Root Admin',
        password: 'StrongPass1!',
      );
    });

    await tester.pumpWidget(buildTestApp());
    await pumpUntilFound(tester, find.text('Sign In'));

    expect(find.text('Sign In'), findsWidgets);
  });

  testWidgets('Authenticated Super Admin sees desktop sidebar and Backup route',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.runAsync(() async {
      final repo = AuthRepository(db);
      await repo.createInitialSuperAdmin(
        loginId: 'root.admin',
        fullName: 'Root Admin',
        password: 'StrongPass1!',
      );
      final auth = await repo.authenticate(
        loginId: 'root.admin',
        password: 'StrongPass1!',
      );
      await storage.saveSession(
        token: auth.sessionToken!,
        userId: auth.userId!,
        sessionId: auth.sessionId!,
      );
    });

    await tester.pumpWidget(buildTestApp());
    await pumpUntilFound(tester, find.text('Operational Overview'));

    expect(find.text('Operational Overview'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Backup & Restore'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Backup & Restore'), findsOneWidget);
  });

  testWidgets('Authenticated Admin on mobile sees NavigationBar',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.runAsync(() async {
      final repo = AuthRepository(db);
      await repo.createInitialSuperAdmin(
        loginId: 'root.admin',
        fullName: 'Root Admin',
        password: 'StrongPass1!',
      );
      final superLogin = await repo.authenticate(
        loginId: 'root.admin',
        password: 'StrongPass1!',
      );
      await repo.createAdmin(
        createdByUserId: superLogin.userId!,
        loginId: 'mess.admin',
        fullName: 'Mess Admin',
        password: 'StrongPass1!',
        requirePasswordChange: false,
      );
      final adminLogin = await repo.authenticate(
        loginId: 'mess.admin',
        password: 'StrongPass1!',
      );
      await storage.saveSession(
        token: adminLogin.sessionToken!,
        userId: adminLogin.userId!,
        sessionId: adminLogin.sessionId!,
      );
    });

    await tester.pumpWidget(buildTestApp());
    await pumpUntilFound(tester, find.text('Operational Overview'));

    expect(find.text('Operational Overview'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Backup & Restore'), findsNothing);
  });
}
