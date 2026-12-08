import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import 'habit_cell.dart';
import 'habit_edit_sheet.dart';
import 'habit_models.dart';
import 'habit_providers.dart';

/// Сетка привычек, запланированных на сегодня.
class HabitsGrid extends ConsumerWidget {
  const HabitsGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(activeHabitsProvider);
    final views = ref.watch(habitsTodayProvider);

    return habitsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, _) => _HabitsError(
        onRetry: () => ref.invalidate(activeHabitsProvider),
      ),
      data: (_) {
        if (views.isEmpty) {
          return _EmptyHabits(onAdd: () => HabitEditSheet.show(context));
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.78,
          ),
          itemCount: views.length,
          itemBuilder: (context, index) {
            final view = views[index];
            return HabitCell(
              view: view,
              onTap: () => _tap(ref, view),
              onLongPress: () => _showActions(context, ref, view),
            );
          },
        );
      },
    );
  }

  void _tap(WidgetRef ref, HabitView view) {
    final reachesTarget =
        view.isCounter &&
        !view.isDone &&
        view.todayValue + 1 >= view.habit.target;
    if (reachesTarget) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    ref.read(habitsControllerProvider).toggle(view.habit);
  }

  Future<void> _showActions(
    BuildContext context,
    WidgetRef ref,
    HabitView view,
  ) async {
    final theme = Theme.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      view.habit.title,
                      style: theme.textTheme.bodyLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(
                view.isDone ? Icons.undo : Icons.check_circle_outline,
              ),
              title: Text(
                view.isDone ? 'Сбросить отметку' : 'Отметить на сегодня',
              ),
              onTap: () => Navigator.of(sheetContext).pop('toggle'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Изменить'),
              onTap: () => Navigator.of(sheetContext).pop('edit'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.danger,
              ),
              title: const Text(
                'Удалить',
                style: TextStyle(color: AppColors.danger),
              ),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );

    if (action == null || !context.mounted) return;

    switch (action) {
      case 'toggle':
        ref.read(habitsControllerProvider).toggle(view.habit);
      case 'edit':
        HabitEditSheet.show(context, habit: view.habit);
      case 'delete':
        _deleteWithUndo(context, ref, view);
    }
  }

  void _deleteWithUndo(BuildContext context, WidgetRef ref, HabitView view) {
    HapticFeedback.heavyImpact();
    final controller = ref.read(habitsControllerProvider);
    controller.archive(view.habit.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Привычка удалена'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () => controller.restore(view.habit.id),
          ),
        ),
      );
  }
}

class _EmptyHabits extends StatelessWidget {
  const _EmptyHabits({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'На сегодня привычек нет. Добавьте первую — например, пить воду.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: onAdd, child: const Text('Добавить привычку')),
        ],
      ),
    );
  }
}

class _HabitsError extends StatelessWidget {
  const _HabitsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Не удалось загрузить привычки',
            style: theme.textTheme.bodySmall,
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Повторить')),
      ],
    );
  }
}
