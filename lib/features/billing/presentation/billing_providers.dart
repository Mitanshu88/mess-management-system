import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/billing_repository.dart';
import '../domain/billing_models.dart';

final billingRepositoryProvider =
    FutureProvider<BillingRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return BillingRepository(db);
});

final monthlyBillsListProvider =
    FutureProvider.family<List<MonthlyBillView>, String?>(
  (ref, periodMonth) async {
    final repo = await ref.watch(billingRepositoryProvider.future);
    return repo.listBills(periodMonth: periodMonth);
  },
);
