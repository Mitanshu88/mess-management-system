import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/member_models.dart';
import 'member_providers.dart';

class _ContactEntry {
  _ContactEntry({
    String phone = '',
    this.type = 'MOBILE',
    this.isPrimary = false,
  }) : controller = TextEditingController(text: phone);

  final TextEditingController controller;
  String type;
  bool isPrimary;

  void dispose() => controller.dispose();
}

Future<bool> showMemberFormDialog(
  BuildContext context, {
  MemberDetail? existing,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _MemberFormDialog(existing: existing),
  );
  return result ?? false;
}

class _MemberFormDialog extends ConsumerStatefulWidget {
  const _MemberFormDialog({this.existing});

  final MemberDetail? existing;

  @override
  ConsumerState<_MemberFormDialog> createState() => _MemberFormDialogState();
}

class _MemberFormDialogState extends ConsumerState<_MemberFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _joiningDateController;
  late final TextEditingController _rankController;
  late final TextEditingController _officialIdController;
  late final TextEditingController _emailController;
  late final TextEditingController _unitController;
  late final TextEditingController _addressController;
  final List<_ContactEntry> _contacts = [];

  String? _selectedCategoryId;
  bool _submitting = false;
  String? _errorMessage;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.fullName ?? '');
    _joiningDateController = TextEditingController(
      text: e?.joiningDate ?? DateUtilities.todayIstIsoDate(),
    );
    _rankController = TextEditingController(text: e?.rankDesignation ?? '');
    _officialIdController = TextEditingController(text: e?.officialId ?? '');
    _emailController = TextEditingController(text: e?.email ?? '');
    _unitController = TextEditingController(text: e?.departmentUnit ?? '');
    _addressController = TextEditingController(text: e?.address ?? '');
    _selectedCategoryId = e?.categoryId;

    if (e != null && e.contacts.isNotEmpty) {
      for (final c in e.contacts) {
        _contacts.add(
          _ContactEntry(
            phone: c.phoneNumber,
            type: c.contactType,
            isPrimary: c.isPrimary,
          ),
        );
      }
    } else {
      _contacts.add(_ContactEntry(isPrimary: true));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _joiningDateController.dispose();
    _rankController.dispose();
    _officialIdController.dispose();
    _emailController.dispose();
    _unitController.dispose();
    _addressController.dispose();
    for (final c in _contacts) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final repo = await ref.read(memberRepositoryProvider.future);
      final contactInputs = _contacts
          .where((c) => c.controller.text.trim().isNotEmpty)
          .map(
            (c) => MemberContactInput(
              phoneNumber: c.controller.text.trim(),
              contactType: c.type,
              isPrimary: c.isPrimary,
            ),
          )
          .toList();

      if (_isEdit) {
        await repo.updateMember(
          updatedByUserId: actorId,
          memberId: widget.existing!.id,
          fullName: _nameController.text,
          rankDesignation: _rankController.text,
          officialId: _officialIdController.text,
          email: _emailController.text,
          departmentUnit: _unitController.text,
          address: _addressController.text,
          contacts: contactInputs,
        );
      } else {
        await repo.createMember(
          createdByUserId: actorId,
          fullName: _nameController.text,
          categoryId: _selectedCategoryId!,
          joiningDate: _joiningDateController.text.trim(),
          rankDesignation: _rankController.text,
          officialId: _officialIdController.text,
          email: _emailController.text,
          departmentUnit: _unitController.text,
          address: _addressController.text,
          contacts: contactInputs,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(memberCategoriesProvider);

    return AlertDialog(
      title: Text(_isEdit ? 'Edit Member' : 'Register New Member'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppTheme.dangerRed),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Full name is required.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                if (!_isEdit) ...[
                  categoriesAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('Failed to load categories: $e'),
                    data: (categories) {
                      _selectedCategoryId ??=
                          categories.isNotEmpty ? categories.first.id : null;
                      return DropdownButtonFormField<String>(
                        initialValue: _selectedCategoryId,
                        decoration: const InputDecoration(
                          labelText: 'Member Category *',
                        ),
                        items: categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedCategoryId = v),
                        validator: (v) =>
                            v == null ? 'Category is required.' : null,
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _joiningDateController,
                    decoration: const InputDecoration(
                      labelText: 'Joining Date (YYYY-MM-DD) *',
                    ),
                    validator: (v) {
                      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$')
                          .hasMatch(v?.trim() ?? '')) {
                        return 'Use YYYY-MM-DD format.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _rankController,
                        decoration: const InputDecoration(
                          labelText: 'Rank / Designation',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _officialIdController,
                        decoration: const InputDecoration(
                          labelText: 'Official ID (Encrypted)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'Department / Unit',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Email'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Contact Numbers',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _contacts.add(_ContactEntry());
                        });
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Contact'),
                    ),
                  ],
                ),
                ..._contacts.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: DropdownButtonFormField<String>(
                            initialValue: item.type,
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'MOBILE',
                                child: Text('Mobile'),
                              ),
                              DropdownMenuItem(
                                value: 'ALTERNATE',
                                child: Text('Alternate'),
                              ),
                              DropdownMenuItem(
                                value: 'EMERGENCY',
                                child: Text('Emergency'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => item.type = v);
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextFormField(
                            controller: item.controller,
                            decoration: const InputDecoration(
                              hintText: 'Phone number',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Primary contact',
                          icon: Icon(
                            item.isPrimary
                                ? Icons.star
                                : Icons.star_border,
                            color: item.isPrimary
                                ? AppTheme.warningAmber
                                : Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              for (var i = 0; i < _contacts.length; i++) {
                                _contacts[i].isPrimary = i == idx;
                              }
                            });
                          },
                        ),
                        if (_contacts.length > 1)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () {
                              setState(() {
                                final removed = _contacts.removeAt(idx);
                                removed.dispose();
                                if (_contacts.every((c) => !c.isPrimary)) {
                                  _contacts.first.isPrimary = true;
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  );
                }),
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
          child: _submitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(_isEdit ? 'Save Changes' : 'Register Member'),
        ),
      ],
    );
  }
}
