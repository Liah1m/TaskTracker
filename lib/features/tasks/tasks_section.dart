import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../data/database/app_database.dart';
import 'task_edit_sheet.dart';
import 'task_providers.dart';
import 'task_tile.dart';

/// Секция «Задачи» на главной: активные + свёрнутая группа «Выполнено».
class TasksSection extends ConsumerWidget {
  const TasksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeTasksProvider);
    final completed = ref.watch(completedTasksProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        active.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (error, _) => _ErrorState(
            onRetry: () => ref.invalidate(activeTasksProvider),
          ),
          data: (tasks) {
            if (tasks.isEmpty) {
              return const _EmptyState();
            }
            return Column(
              children: [
                for (final task in tasks)
                  Dismissible(
                    key: ValueKey(task.id),
                    direction: DismissDirection.endToStart,
                    background: const _DeleteBackground(),
                    onDismissed: (_) => _deleteWithUndo(context, ref, task),
                    child: TaskTile(
                      task: task,
                      onToggle: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(tasksControllerProvider)
                            .setDone(task.id, done: true);
                      },
                      onTap: () => TaskEditSheet.show(context, task: task),
                    ),
                  ),
              ],
            );
          },
        ),
        completed.maybeWhen(
          data: (tasks) =>
              tasks.isEmpty ? const SizedBox.shrink() : _CompletedGroup(tasks),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }

  void _deleteWithUndo(BuildContext context, WidgetRef ref, Task task) {
    final controller = ref.read(tasksControllerProvider);
    controller.delete(task.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Задача удалена'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () => controller.restore(task.id),
          ),
        ),
      );
  }
}

class _CompletedGroup extends ConsumerStatefulWidget {
  const _CompletedGroup(this.tasks);

  final List<Task> tasks;

  @override
  ConsumerState<_CompletedGroup> createState() => _CompletedGroupState();
}

class _CompletedGroupState extends ConsumerState<_CompletedGroup> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: AppDurations.taskStrike,
                  child: Icon(
                    Icons.expand_more,
                    size: 18,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Выполнено (${widget.tasks.length})',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: AppDurations.moveToCompleted,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Column(
                  children: [
                    for (final task in widget.tasks)
                      TaskTile(
                        task: task,
                        onToggle: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(tasksControllerProvider)
                              .setDone(task.id, done: false);
                        },
                        onTap: () => TaskEditSheet.show(context, task: task),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: const Icon(Icons.delete_outline, color: AppColors.danger),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
      child: Text(
        'Задач нет. Нажмите +, чтобы добавить.',
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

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
            'Не удалось загрузить задачи',
            style: theme.textTheme.bodySmall,
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Повторить')),
      ],
    );
  }
}
