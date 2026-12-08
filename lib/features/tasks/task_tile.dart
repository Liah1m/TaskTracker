import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/utils/date_key.dart';
import '../../core/utils/date_labels.dart';
import '../../data/database/app_database.dart';

/// Строка задачи (docs/03-ux-flows.md, S2).
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onTap,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.color;
    final due = task.dueDate == null ? null : DateKey.parse(task.dueDate!);
    final overdue = !task.isDone && due != null && isOverdue(due);
    final dateColor = overdue ? AppColors.danger : secondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              checked: task.isDone,
              label: task.title,
              child: GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: AnimatedContainer(
                    duration: AppDurations.habitToggle,
                    width: AppSizes.checkbox,
                    height: AppSizes.checkbox,
                    decoration: BoxDecoration(
                      color: task.isDone
                          ? AppColors.success
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: task.isDone
                            ? AppColors.success
                            : theme.dividerColor,
                        width: 1.5,
                      ),
                    ),
                    child: AnimatedOpacity(
                      duration: AppDurations.habitToggle,
                      opacity: task.isDone ? 1 : 0,
                      child: const Icon(
                        Icons.check,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: AppDurations.taskStrike,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      color: task.isDone ? secondary : null,
                      decoration: task.isDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: secondary,
                    ),
                    child: Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (task.notes != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      task.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (due != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          overdue ? Icons.warning_amber : Icons.event,
                          size: 13,
                          color: dateColor,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          dueDateLabel(due),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: dateColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
