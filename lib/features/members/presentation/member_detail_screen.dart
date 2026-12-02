import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/member_export_service.dart';
import '../domain/member_models.dart';
import 'member_form_dialog.dart';
import 'member_providers.dart';

class MemberDetailScreen extends ConsumerWidget {
  const MemberDetailScreen({
    super.key,
    required this.memberId,
  });

  final String memberId;

  Future<void> _editMember(
    BuildContext context,
    WidgetRef ref,
    MemberDetail detail,
  ) async {
    final updated = await showMemberFormDialog(context, existing: detail);
    if (updated) {
      ref.invalidate(memberDetailProvider(memberId));
      ref.invalidate(memberSearchResultsProvider);
    }
  }

  Future<void> _toggleStatus(
    BuildContext context,
    WidgetRef ref,
    MemberDetail detail,
  ) async {
    final isActivating = detail.status != 'ACTIVE';
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isActivating ? 'Activate Member' : 'Deactivate Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isActivating
                  ? 'Reactivate ${detail.fullName} (${detail.memberCode})?'
                  : 'Deactivate ${detail.fullName} (${detail.memberCode})? Inactive members cannot record future attendance or billing.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Reason *'),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: Text(isActivating ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || reason.isEmpty) return;
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;

    final repo = await ref.read(memberRepositoryProvider.future);
    await repo.setMemberStatus(
      changedByUserId: actorId,
      memberId: detail.id,
      isActive: isActivating,
      effectiveDate: DateUtilities.todayIstIsoDate(),
      reason: reason,
    );

    ref.invalidate(memberDetailProvider(memberId));
    ref.invalidate(memberSearchResultsProvider);
  }

  Future<void> _replaceQr(
    BuildContext context,
    WidgetRef ref,
    MemberDetail detail,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace QR Credential'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Replacing the QR credential immediately invalidates the previous QR code.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Reason *'),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Replace QR'),
          ),
        ],
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || reason.isEmpty) return;
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;

    final repo = await ref.read(memberRepositoryProvider.future);
    await repo.replaceQrCredential(
      actorUserId: actorId,
      memberId: detail.id,
      reason: reason,
    );

    ref.invalidate(memberDetailProvider(memberId));
  }

  Future<void> _printDetail(MemberDetail detail) async {
    final pdfBytes = await MemberExportService.buildMemberDetailPdf(detail);
    await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(memberDetailProvider(memberId));

    return detailAsync.when(
      loading: () => const LoadingStateView(message: 'Loading member profile...'),
      error: (e, _) => ErrorStateView(
        message: e.toString(),
        onRetry: () => ref.invalidate(memberDetailProvider(memberId)),
      ),
      data: (detail) {
        if (detail == null) {
          return EmptyStateView(
            title: 'Member Not Found',
            action: OutlinedButton(
              onPressed: () => context.go('/members'),
              child: const Text('Back to Members'),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/members'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: SectionHeader(
                      title: '${detail.memberCode} · ${detail.fullName}',
                      subtitle:
                          '${detail.categoryName} · Joined ${detail.joiningDate} · ${detail.status}',
                      trailing: Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _printDetail(detail),
                            icon: const Icon(Icons.print_outlined, size: 18),
                            label: const Text('Print PDF'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _editMember(context, ref, detail),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit'),
                          ),
                          FilledButton(
                            onPressed: () => _toggleStatus(context, ref, detail),
                            child: Text(
                              detail.status == 'ACTIVE'
                                  ? 'Deactivate'
                                  : 'Activate',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 480,
                    child: EnterpriseCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profile Details',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const Divider(height: 20),
                          _infoRow('Member Code', detail.memberCode),
                          _infoRow('Category', detail.categoryName),
                          _infoRow('Status', detail.status),
                          _infoRow('Joining Date', detail.joiningDate),
                          if (detail.rankDesignation != null)
                            _infoRow('Rank / Designation', detail.rankDesignation!),
                          if (detail.officialId != null)
                            _infoRow('Official ID', detail.officialId!),
                          if (detail.departmentUnit != null)
                            _infoRow('Department / Unit', detail.departmentUnit!),
                          if (detail.email != null)
                            _infoRow('Email', detail.email!),
                          if (detail.address != null)
                            _infoRow('Address', detail.address!),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 300,
                    child: EnterpriseCard(
                      child: Column(
                        children: [
                          const Text(
                            'Member QR Credential',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (detail.activeQr != null) ...[
                            QrImageView(
                              data: detail.activeQr!.qrPayload,
                              size: 160,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Version ${detail.activeQr!.qrVersion}',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: () => _replaceQr(context, ref, detail),
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Replace QR'),
                            ),
                          ] else
                            const Text('No active QR credential.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              EnterpriseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Contacts & Membership History',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const Divider(height: 20),
                    ...detail.contacts.map(
                      (c) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.phone_outlined, size: 18),
                        title: Text(c.phoneNumber),
                        subtitle: Text(
                          '${c.contactType}${c.isPrimary ? ' (Primary)' : ''}',
                        ),
                      ),
                    ),
                    const Divider(height: 20),
                    ...detail.categoryHistory.map(
                      (h) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.category_outlined, size: 18),
                        title: Text('Category: ${h.categoryName}'),
                        subtitle: Text(
                          'From ${h.effectiveFromDate}${h.effectiveToDate != null ? ' to ${h.effectiveToDate}' : ''} · ${h.reason}',
                        ),
                      ),
                    ),
                    ...detail.statusHistory.map(
                      (h) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.history, size: 18),
                        title: Text('Status: ${h.newStatus}'),
                        subtitle: Text('${h.effectiveDate} · ${h.reason}'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
