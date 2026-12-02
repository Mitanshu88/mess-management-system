import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../attendance/presentation/attendance_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../guests/presentation/guest_providers.dart';
import 'kitchen_providers.dart';

class KitchenScreen extends ConsumerStatefulWidget {
  const KitchenScreen({super.key});

  @override
  ConsumerState<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends ConsumerState<KitchenScreen>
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
    ref.invalidate(dishesListProvider);
    ref.invalidate(kitchenRequisitionsProvider);
  }

  Future<void> _showCreateDishDialog() async {
    final nameCtrl = TextEditingController();
    final servingsCtrl = TextEditingController(text: '10');
    final prepCtrl = TextEditingController(text: '30');
    final instrCtrl = TextEditingController();
    final cats = await ref.read(dishCategoriesProvider.future);
    var catId = cats.isNotEmpty ? cats.first.id : '';

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Dish & Recipe v1'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Dish Name *'),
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
                    child: TextField(
                      controller: servingsCtrl,
                      decoration: const InputDecoration(labelText: 'Servings *'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: prepCtrl,
                      decoration: const InputDecoration(labelText: 'Prep (min)'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: instrCtrl,
                decoration: const InputDecoration(labelText: 'Instructions'),
                maxLines: 2,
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
            child: const Text('Save Dish'),
          ),
        ],
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final actorId = ref.read(authControllerProvider).value?.session?.userId;
      if (actorId != null) {
        final repo = await ref.read(kitchenRepositoryProvider.future);
        final servings = int.tryParse(servingsCtrl.text.trim()) ?? 10;
        final prepMin = int.tryParse(prepCtrl.text.trim()) ?? 30;
        await repo.createDishWithRecipe(
          createdByUserId: actorId,
          name: nameCtrl.text,
          categoryId: catId,
          servingQtyScaled: servings * 10000,
          prepTimeMinutes: prepMin,
          instructions: instrCtrl.text.isEmpty ? 'Standard prep' : instrCtrl.text,
          ingredients: const [],
        );
        _refresh();
      }
    }

    nameCtrl.dispose();
    servingsCtrl.dispose();
    prepCtrl.dispose();
    instrCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dishesAsync = ref.watch(dishesListProvider);
    final reqsAsync = ref.watch(kitchenRequisitionsProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Kitchen Management',
            subtitle: 'Dishes, versioned recipes, menus, preparation, and requisitions.',
            trailing: FilledButton.icon(
              onPressed: _showCreateDishDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Dish'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'Dishes & Recipes'),
              Tab(text: 'Daily Menus'),
              Tab(text: 'Meal Preparation'),
              Tab(text: 'Requisitions'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDishesTab(dishesAsync),
                _buildMenusTab(dishesAsync),
                _buildPreparationTab(),
                _buildRequisitionsTab(reqsAsync),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDishesTab(AsyncValue dishesAsync) {
    return dishesAsync.when(
      loading: () => const LoadingStateView(message: 'Loading dishes...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (dishes) {
        if (dishes.isEmpty) {
          return EmptyStateView(
            title: 'No Dishes Configured',
            subtitle: 'Add dishes and recipes to build daily menus.',
            action: FilledButton(
              onPressed: _showCreateDishDialog,
              child: const Text('Add First Dish'),
            ),
          );
        }
        return ListView.separated(
          itemCount: dishes.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final d = dishes[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${d.code} · ${d.name}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${d.categoryName} · Recipe v${d.currentRecipeVersion} · Servings: ${(d.defaultServingQtyScaled / 10000).toStringAsFixed(0)}',
                ),
                trailing: Text(
                  d.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: d.isActive
                        ? AppTheme.successGreen
                        : AppTheme.dangerRed,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMenusTab(AsyncValue dishesAsync) {
    final mealsAsync = ref.watch(mealTypesProvider);
    final today = DateUtilities.todayIstIsoDate();

    return mealsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading meals...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (meals) => ListView.separated(
        itemCount: meals.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final meal = meals[index];
          return Card(
            child: ListTile(
              title: Text(
                '${meal.name} ($today)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${meal.defaultStartTime} – ${meal.defaultEndTime}'),
              trailing: OutlinedButton(
                onPressed: () async {
                  final dishes = dishesAsync.value ?? [];
                  if (dishes.isEmpty) return;
                  final actorId =
                      ref.read(authControllerProvider).value?.session?.userId;
                  if (actorId == null) return;
                  final repo = await ref.read(kitchenRepositoryProvider.future);
                  await repo.setDailyMenuItem(
                    menuDate: today,
                    mealTypeId: meal.id,
                    dishId: dishes.first.id,
                    recipeId: dishes.first.currentRecipeId,
                    actorUserId: actorId,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Added ${dishes.first.name} to ${meal.name} menu.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Add Dish'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPreparationTab() {
    final today = DateUtilities.todayIstIsoDate();
    final dashAsync = ref.watch(dailyAttendanceDashboardProvider(today));
    return dashAsync.when(
      loading: () => const LoadingStateView(message: 'Loading sessions...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (dash) {
        if (dash.sessions.isEmpty) {
          return const EmptyStateView(
            title: 'No Meal Sessions Prepared',
            subtitle: 'Prepare meal sessions in Attendance first.',
          );
        }
        return ListView.separated(
          itemCount: dash.sessions.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final s = dash.sessions[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${s.mealTypeName} · ${s.sessionDate}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('Session Status: ${s.status}'),
                trailing: Text('Present: ${s.memberCount + s.guestCount}'),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequisitionsTab(AsyncValue reqsAsync) {
    return reqsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading requisitions...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (reqs) {
        if (reqs.isEmpty) {
          return const EmptyStateView(
            title: 'No Kitchen Requisitions',
            subtitle: 'Ingredient requests to Main Grocery Store will appear here.',
          );
        }
        return ListView.separated(
          itemCount: reqs.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final r = reqs[index];
            return Card(
              child: ListTile(
                title: Text(
                  r.requisitionNo,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${r.itemCount} item(s) · Status: ${r.status}'),
              ),
            );
          },
        );
      },
    );
  }
}
