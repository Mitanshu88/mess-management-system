import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import 'billing_providers.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  late String _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateUtilities.todayIstIsoDate().substring(0, 7);
  }

  Future<void> _generateDrafts() async {
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;
    final repo = await ref.read(billingRepositoryProvider.future);
    final created = await repo.generateDraftBillsForMonth(
      periodMonth: _selectedMonth,
      actorUserId: actorId,
    );
    ref.invalidate(monthlyBillsListProvider(_selectedMonth));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Generated ${created.length} draft bill(s) for $_selectedMonth.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(monthlyBillsListProvider(_selectedMonth));

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Monthly Billing',
            subtitle: 'Period: $_selectedMonth (Pro-rata, Meals, Guests, Bar & Advances)',
            trailing: FilledButton.icon(
              onPressed: _generateDrafts,
              icon: const Icon(Icons.calculate_outlined, size: 18),
              label: const Text('Generate Draft Bills'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: billsAsync.when(
              loading: () =>
                  const LoadingStateView(message: 'Loading monthly bills...'),
              error: (e, _) => ErrorStateView(message: e.toString()),
              data: (bills) {
                if (bills.isEmpty) {
                  return EmptyStateView(
                    title: 'No Bills for $_selectedMonth',
                    subtitle: 'Generate draft bills to calculate charges.',
                    action: FilledButton(
                      onPressed: _generateDrafts,
                      child: const Text('Generate Draft Bills'),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: bills.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final b = bills[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${b.billNo} · ${b.memberCode} ${b.memberName}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Net: ₹${(b.netPayablePaise / 100).toStringAsFixed(2)} · Paid: ₹${(b.paidAmountPaise / 100).toStringAsFixed(2)} · Due: ₹${(b.outstandingPaise / 100).toStringAsFixed(2)} · ${b.status}',
                        ),
                        trailing: b.status == 'DRAFT' || b.status == 'APPROVED'
                            ? FilledButton(
                                onPressed: () async {
                                  final actorId = ref
                                      .read(authControllerProvider)
                                      .value
                                      ?.session
                                      ?.userId;
                                  if (actorId == null) return;
                                  final repo = await ref
                                      .read(billingRepositoryProvider.future);
                                  await repo.finaliseBill(
                                    billId: b.id,
                                    actorUserId: actorId,
                                  );
                                  ref.invalidate(
                                    monthlyBillsListProvider(_selectedMonth),
                                  );
                                },
                                child: const Text('Finalise'),
                              )
                            : const Chip(label: Text('FINALISED')),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
