import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import 'inventory_providers.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(inventoryItemsViewProvider);
    ref.invalidate(inventoryBatchesViewProvider);
    ref.invalidate(stockLedgerViewProvider);
    ref.invalidate(inventoryValuationProvider);
  }

  Future<void> _showAddItemDialog() async {
    final db = await ref.read(databaseProvider.future);
    final cats = await db.select(db.inventoryCategories).get();
    final units = await db.select(db.units).get();
    final locs = await db.select(db.storageLocations).get();

    final nameCtrl = TextEditingController();
    final reorderCtrl = TextEditingController(text: '10');
    var catId = cats.first.id;
    var unitId = units.first.id;
    var locId = locs.first.id;

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Inventory Item'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Item Name *'),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: catId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: cats
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) catId = v;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: unitId,
                      decoration: const InputDecoration(labelText: 'Base Unit'),
                      items: units
                          .map((u) =>
                              DropdownMenuItem(value: u.id, child: Text(u.code)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) unitId = v;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: locId,
                      decoration: const InputDecoration(labelText: 'Store'),
                      items: locs
                          .map((l) =>
                              DropdownMenuItem(value: l.id, child: Text(l.name)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) locId = v;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: reorderCtrl,
                decoration: const InputDecoration(labelText: 'Reorder Level'),
                keyboardType: TextInputType.number,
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
            child: const Text('Save Item'),
          ),
        ],
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final repo = await ref.read(inventoryRepositoryProvider.future);
      final reorder = (int.tryParse(reorderCtrl.text.trim()) ?? 0) * 10000;
      await repo.createInventoryItem(
        name: nameCtrl.text,
        categoryId: catId,
        baseUnitId: unitId,
        defaultLocationId: locId,
        reorderLevelScaled: reorder,
      );
      _refresh();
    }

    nameCtrl.dispose();
    reorderCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(inventoryItemsViewProvider);
    final batchesAsync = ref.watch(inventoryBatchesViewProvider);
    final ledgerAsync = ref.watch(stockLedgerViewProvider);
    final valPaise = ref.watch(inventoryValuationProvider).value ?? 0;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Grocery & Inventory',
            subtitle:
                'Total Usable Stock Valuation: ₹${(valPaise / 100).toStringAsFixed(2)}',
            trailing: FilledButton.icon(
              onPressed: _showAddItemDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Item'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'Items & Stock'),
              Tab(text: 'Batches & Expiry'),
              Tab(text: 'Stock Ledger'),
              Tab(text: 'Procurement & Alerts'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildItemsTab(itemsAsync),
                _buildBatchesTab(batchesAsync),
                _buildLedgerTab(ledgerAsync),
                _buildAlertsTab(itemsAsync),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTab(AsyncValue itemsAsync) {
    return itemsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading inventory items...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (items) {
        if (items.isEmpty) {
          return EmptyStateView(
            title: 'No Inventory Items',
            subtitle: 'Add grocery or bar items to begin stock tracking.',
            action: FilledButton(
              onPressed: _showAddItemDialog,
              child: const Text('Add Item'),
            ),
          );
        }
        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final i = items[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${i.itemCode} · ${i.name}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${i.categoryName} · ${i.locationName}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(i.totalStockScaled / 10000).toStringAsFixed(2)} ${i.unitCode}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: i.isLowStock
                            ? AppTheme.dangerRed
                            : AppTheme.primaryNavy,
                      ),
                    ),
                    if (i.isLowStock)
                      const Text(
                        'LOW STOCK',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.dangerRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBatchesTab(AsyncValue batchesAsync) {
    return batchesAsync.when(
      loading: () => const LoadingStateView(message: 'Loading batches...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (batches) {
        if (batches.isEmpty) {
          return const EmptyStateView(
            title: 'No Inventory Batches',
            subtitle: 'Batches are created upon Goods Receipt verification.',
          );
        }
        return ListView.separated(
          itemCount: batches.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final b = batches[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${b.itemName} · Batch ${b.batchNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${b.locationName} · Status: ${b.batchStatus}${b.expiryDate != null ? ' · Exp: ${b.expiryDate}' : ''}',
                ),
                trailing: Text(
                  '${(b.remainingQtyScaled / 10000).toStringAsFixed(2)} @ ₹${(b.unitCostPaise / 100).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLedgerTab(AsyncValue ledgerAsync) {
    return ledgerAsync.when(
      loading: () => const LoadingStateView(message: 'Loading stock ledger...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (rows) {
        if (rows.isEmpty) {
          return const EmptyStateView(
            title: 'Stock Ledger Empty',
            subtitle: 'All receipts, issues, transfers, and adjustments appear here.',
          );
        }
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final r = rows[index];
            final isIn = r.quantityDeltaScaled > 0;
            return Card(
              child: ListTile(
                title: Text(
                  '${r.movementType} · ${r.itemName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${r.locationName} · Source: ${r.sourceType}'),
                trailing: Text(
                  '${isIn ? '+' : ''}${(r.quantityDeltaScaled / 10000).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isIn ? AppTheme.successGreen : AppTheme.dangerRed,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAlertsTab(AsyncValue itemsAsync) {
    return itemsAsync.when(
      loading: () => const LoadingStateView(message: 'Checking stock alerts...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (items) {
        final lowStock = items.where((i) => i.isLowStock).toList();
        if (lowStock.isEmpty) {
          return const EmptyStateView(
            title: 'No Active Low-Stock Alerts',
            subtitle: 'All items are above configured reorder levels.',
            icon: Icons.check_circle_outline,
          );
        }
        return ListView.separated(
          itemCount: lowStock.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final i = lowStock[index];
            return Card(
              child: ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.warningAmber,
                ),
                title: Text('${i.itemCode} · ${i.name}'),
                subtitle: Text(
                  'Available: ${(i.totalStockScaled / 10000).toStringAsFixed(2)} ${i.unitCode} (Reorder: ${(i.reorderLevelScaled / 10000).toStringAsFixed(2)})',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
