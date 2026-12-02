import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/guest_repository.dart';
import '../domain/guest_models.dart';

final guestRepositoryProvider = FutureProvider<GuestRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return GuestRepository(db);
});

final mealTypesProvider = FutureProvider<List<MealType>>((ref) async {
  final repo = await ref.watch(guestRepositoryProvider.future);
  return repo.listMealTypes();
});

final permanentGuestsProvider =
    FutureProvider<List<PermanentGuestView>>((ref) async {
  final repo = await ref.watch(guestRepositoryProvider.future);
  return repo.listPermanentGuests();
});

final guestVisitsProvider = FutureProvider<List<GuestVisitView>>((ref) async {
  final repo = await ref.watch(guestRepositoryProvider.future);
  return repo.listGuestVisits();
});

final guestAttendanceProvider =
    FutureProvider<List<GuestAttendanceView>>((ref) async {
  final repo = await ref.watch(guestRepositoryProvider.future);
  return repo.listGuestAttendance();
});

final guestInvoicesProvider =
    FutureProvider<List<GuestInvoiceView>>((ref) async {
  final repo = await ref.watch(guestRepositoryProvider.future);
  return repo.listGuestInvoices();
});
