import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/presentation/member_providers.dart';
import '../data/guest_export_service.dart';
import '../domain/guest_models.dart';
import 'guest_providers.dart';

Future<bool> showPermanentGuestDialog(BuildContext context) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PermanentGuestDialog(),
  );
  return res ?? false;
}

class _PermanentGuestDialog extends ConsumerStatefulWidget {
  const _PermanentGuestDialog();

  @override
  ConsumerState<_PermanentGuestDialog> createState() =>
      _PermanentGuestDialogState();
}

class _PermanentGuestDialogState extends ConsumerState<_PermanentGuestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  String? _sponsorId;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final repo = await ref.read(guestRepositoryProvider.future);
      await repo.createPermanentGuest(
        createdByUserId: actorId,
        fullName: _nameCtrl.text,
        mobileNumber: _mobileCtrl.text,
        defaultSponsorMemberId: _sponsorId,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync =
        ref.watch(memberSearchResultsProvider(const MemberSearchFilter(status: 'ACTIVE')));

    return AlertDialog(
      title: const Text('Register Permanent Guest'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: AppTheme.dangerRed)),
                const SizedBox(height: AppSpacing.sm),
              ],
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Guest Name *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _mobileCtrl,
                decoration: const InputDecoration(labelText: 'Mobile Number *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              membersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
                data: (members) => DropdownButtonFormField<String?>(
                  initialValue: _sponsorId,
                  decoration: const InputDecoration(
                    labelText: 'Default Sponsor Member (Optional)',
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('None')),
                    ...members.map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.memberCode} - ${m.fullName}'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _sponsorId = v),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: const Text('Save Permanent Guest'),
        ),
      ],
    );
  }
}

Future<bool> showGuestVisitDialog(BuildContext context) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _GuestVisitDialog(),
  );
  return res ?? false;
}

class _GuestVisitDialog extends ConsumerStatefulWidget {
  const _GuestVisitDialog();

  @override
  ConsumerState<_GuestVisitDialog> createState() => _GuestVisitDialogState();
}

class _GuestVisitDialogState extends ConsumerState<_GuestVisitDialog> {
  final _formKey = GlobalKey<FormState>();
  String _guestType = 'TEMPORARY';
  String? _permanentGuestId;
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  String? _sponsorId;
  late final TextEditingController _startDateCtrl;
  late final TextEditingController _endDateCtrl;
  String _billingMode = 'SPONSOR_BILL';
  final Set<String> _selectedMealIds = {};
  final _overrideReasonCtrl = TextEditingController();
  bool _needsOverride = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = DateUtilities.todayIstIsoDate();
    _startDateCtrl = TextEditingController(text: today);
    _endDateCtrl = TextEditingController(text: today);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _startDateCtrl.dispose();
    _endDateCtrl.dispose();
    _overrideReasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMealIds.isEmpty) {
      setState(() => _error = 'Select at least one meal type.');
      return;
    }

    final session = ref.read(authControllerProvider).value?.session;
    if (session == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final repo = await ref.read(guestRepositoryProvider.future);
      await repo.createGuestVisit(
        createdByUserId: session.userId,
        guestType: _guestType,
        permanentGuestId: _permanentGuestId,
        guestName: _nameCtrl.text,
        mobileNumber: _mobileCtrl.text,
        sponsorMemberId: _sponsorId!,
        visitStartDate: _startDateCtrl.text.trim(),
        visitEndDate: _endDateCtrl.text.trim(),
        billingMode: _billingMode,
        mealTypeIds: _selectedMealIds.toList(),
        overrideBySuperAdminUserId:
            _needsOverride && session.roleCode == 'SUPER_ADMIN'
                ? session.userId
                : null,
        limitOverrideReason:
            _needsOverride ? _overrideReasonCtrl.text.trim() : null,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on GuestLimitExceededException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          if (session.roleCode == 'SUPER_ADMIN') {
            _needsOverride = true;
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permAsync = ref.watch(permanentGuestsProvider);
    final membersAsync =
        ref.watch(memberSearchResultsProvider(const MemberSearchFilter(status: 'ACTIVE')));
    final mealsAsync = ref.watch(mealTypesProvider);

    return AlertDialog(
      title: const Text('Register Guest Visit'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppTheme.dangerRed),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'TEMPORARY', label: Text('Temporary')),
                    ButtonSegment(value: 'PERMANENT', label: Text('Permanent')),
                  ],
                  selected: {_guestType},
                  onSelectionChanged: (s) =>
                      setState(() => _guestType = s.first),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_guestType == 'PERMANENT') ...[
                  permAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('Error: $e'),
                    data: (perms) {
                      final active = perms.where((p) => p.isActive).toList();
                      return DropdownButtonFormField<String>(
                        initialValue: _permanentGuestId,
                        decoration: const InputDecoration(
                          labelText: 'Permanent Guest *',
                        ),
                        items: active
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.guestCode} - ${p.fullName}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setState(() {
                            _permanentGuestId = v;
                            final found = active.firstWhere((p) => p.id == v);
                            _sponsorId ??= found.defaultSponsorMemberId;
                          });
                        },
                        validator: (v) =>
                            v == null ? 'Select a permanent guest.' : null,
                      );
                    },
                  ),
                ] else ...[
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Guest Name *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Guest name is required.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _mobileCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number (Optional)',
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                membersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (members) => DropdownButtonFormField<String>(
                    initialValue: _sponsorId,
                    decoration: const InputDecoration(
                      labelText: 'Sponsor Member *',
                    ),
                    items: members
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Text('${m.memberCode} - ${m.fullName}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _sponsorId = v),
                    validator: (v) =>
                        v == null ? 'Sponsor member is required.' : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startDateCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Start Date (YYYY-MM-DD) *',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _endDateCtrl,
                        decoration: const InputDecoration(
                          labelText: 'End Date (YYYY-MM-DD) *',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _billingMode,
                  decoration: const InputDecoration(labelText: 'Billing Mode *'),
                  items: const [
                    DropdownMenuItem(
                      value: 'SPONSOR_BILL',
                      child: Text('Sponsor Monthly Bill'),
                    ),
                    DropdownMenuItem(
                      value: 'SEPARATE_BILL',
                      child: Text('Separate Guest Invoice'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _billingMode = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Authorised Meals *',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.xs),
                mealsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (meals) => Wrap(
                    spacing: AppSpacing.sm,
                    children: meals.map((m) {
                      final selected = _selectedMealIds.contains(m.id);
                      return FilterChip(
                        label: Text(m.name),
                        selected: selected,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedMealIds.add(m.id);
                            } else {
                              _selectedMealIds.remove(m.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
                if (_needsOverride) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _overrideReasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Super Admin Limit Override Reason *',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Override reason is required.'
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_needsOverride ? 'Override & Create Visit' : 'Create Visit'),
        ),
      ],
    );
  }
}

Future<void> showGuestQrDialog(
  BuildContext context,
  GuestVisitView visit,
  String qrPayload,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Guest QR Pass · ${visit.guestName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(data: qrPayload, size: 180),
          const SizedBox(height: AppSpacing.sm),
          Text('Valid: ${visit.visitStartDate} to ${visit.visitEndDate}'),
          Text('Meals: ${visit.mealTypeNames.join(', ')}'),
        ],
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: () async {
            final bytes = await GuestExportService.buildGuestPassPdf(
              visit: visit,
              qrPayload: qrPayload,
            );
            await Printing.layoutPdf(onLayout: (_) async => bytes);
          },
          icon: const Icon(Icons.print_outlined, size: 18),
          label: const Text('Print Pass'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
