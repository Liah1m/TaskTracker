import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import 'habit_models.dart';
import 'habit_icons.dart';

/// Ячейка сетки привычек (docs/03-ux-flows.md, S1).
class HabitCell extends StatelessWidget {
  const HabitCell({
    super.key,
    required this.view,
    required this.onTap,
    required this.onLongPress,
  });

  final HabitView view;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(view.habit.color);
    final done = view.isDone;
    final subtitle = view.isCounter
        ? (done ? '✓' : '${view.todayValue}/${view.habit.target}')
        : (view.streak > 0 ? '🔥 ${view.streak}' : '');

    return Semantics(
      button: true,
      checked: done,
      label: view.habit.title,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: AppDurations.habitToggle,
                    width: AppSizes.habitIconCircle,
                    height: AppSizes.habitIconCircle,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? color : theme.colorScheme.surface,
                      border: Border.all(
                        color: done ? color : color.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      emojiForIcon(view.habit.icon),
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  if (done)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.scaffoldBackgroundColor,
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          size: 18,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                view.habit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 10,
                    color: done ? AppColors.success : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
