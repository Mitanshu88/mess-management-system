import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/payment_repository.dart';
import '../domain/payment_models.dart';

final paymentRepositoryProvider =
    FutureProvider<PaymentRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return PaymentRepository(db);
});

final paymentsListProvider =
    FutureProvider<List<PaymentSummaryView>>((ref) async {
  final repo = await ref.watch(paymentRepositoryProvider.future);
  return repo.listPayments();
});
