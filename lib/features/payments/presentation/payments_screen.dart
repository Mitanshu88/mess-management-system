import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/presentation/member_providers.dart';
import '../data/receipt_export_service.dart';
import '../domain/payment_models.dart';
import 'payment_providers.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  Future<void> _showReceivePaymentDialog() async {
    final members = await ref.read(
      memberSearchResultsProvider(const MemberSearchFilter(status: 'ACTIVE'))
          .future,
    );
    if (members.isEmpty) return;

    var memberId = members.first.id;
    var methodCode = 'CASH';
    final amountCtrl = TextEditingController();
    final refCtrl = TextEditingController();

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Member Payment (FIFO)'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: memberId,
                decoration: const InputDecoration(labelText: 'Member *'),
                items: members
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.memberCode} - ${m.fullName}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) memberId = v;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: methodCode,
                decoration: const InputDecoration(labelText: 'Payment Method *'),
                items: const [
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(value: 'ONLINE', child: Text('Online / UPI')),
                  DropdownMenuItem(
                    value: 'BANK_TRANSFER',
                    child: Text('Bank Transfer'),
                  ),
                  DropdownMenuItem(value: 'CHEQUE', child: Text('Cheque')),
                ],
                onChanged: (v) {
                  if (v != null) methodCode = v;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: amountCtrl,
                decoration: const InputDecoration(labelText: 'Amount (INR) *'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: refCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reference / Cheque No (Optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Post Payment'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final actorId = ref.read(authControllerProvider).value?.session?.userId;
      final paise =
          ((double.tryParse(amountCtrl.text.trim()) ?? 0) * 100).round();
      if (actorId != null && paise > 0) {
        final repo = await ref.read(paymentRepositoryProvider.future);
        await repo.postMemberPayment(
          memberId: memberId,
          lines: [
            PaymentLineInput(
              paymentMethodCode: methodCode,
              amountPaise: paise,
              referenceNo: refCtrl.text.trim().isEmpty ? null : refCtrl.text,
            ),
          ],
          receivedByUserId: actorId,
        );
        ref.invalidate(paymentsListProvider);
      }
    }

    amountCtrl.dispose();
    refCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paymentsAsync = ref.watch(paymentsListProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Payments & Receipts',
            subtitle: 'Central payment ledger, FIFO allocations, advances & refunds.',
            trailing: FilledButton.icon(
              onPressed: _showReceivePaymentDialog,
              icon: const Icon(Icons.payments_outlined, size: 18),
              label: const Text('Record Payment'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: paymentsAsync.when(
              loading: () => const LoadingStateView(message: 'Loading payments...'),
              error: (e, _) => ErrorStateView(message: e.toString()),
              data: (payments) {
                if (payments.isEmpty) {
                  return EmptyStateView(
                    title: 'No Payments Recorded',
                    subtitle: 'Record member, guest, or bar payments here.',
                    action: FilledButton(
                      onPressed: _showReceivePaymentDialog,
                      child: const Text('Record Payment'),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: payments.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final p = payments[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${p.receiptNo} · ${p.payerType}${p.memberName != null ? ' (${p.memberName})' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Date: ${p.paymentDate} · Status: ${p.status} · Prints: ${p.printCount}',
                        ),
                        trailing: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '₹${(p.totalAmountPaise / 100).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Print Receipt PDF',
                              icon: const Icon(Icons.print_outlined),
                              onPressed: () async {
                                final repo = await ref
                                    .read(paymentRepositoryProvider.future);
                                await repo.recordReceiptReprint(p.id);
                                final pdf = await ReceiptExportService
                                    .buildPaymentReceiptPdf(p);
                                await Printing.layoutPdf(
                                  onLayout: (_) async => pdf,
                                );
                                ref.invalidate(paymentsListProvider);
                              },
                            ),
                          ],
                        ),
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
