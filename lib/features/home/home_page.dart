import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../app/theme/tokens.dart';
import '../tasks/task_edit_sheet.dart';
import '../tasks/task_providers.dart';
import '../tasks/tasks_section.dart';

/// Главный и единственный экран-хост (docs/03-ux-flows.md).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final progress = ref.watch(tasksDayProgressProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.lg,
            AppSpacing.screen,
            96,
          ),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(_dateLabel(now), style: textTheme.titleLarge),
                ),
                _DayProgress(done: progress.done, total: progress.total),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionTitle('ПРИВЫЧКИ'),
            const SizedBox(height: AppSpacing.md),
            const _Placeholder(
              text: 'Пока нет привычек. Добавьте первую — например, пить воду.',
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionTitle('ЗАДАЧИ'),
            const SizedBox(height: AppSpacing.md),
            const TasksSection(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => TaskEditSheet.show(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  String _dateLabel(DateTime date) {
    final raw = DateFormat('d MMMM, EEEE', 'ru').format(date);
    return raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.labelSmall);
  }
}

class _DayProgress extends StatelessWidget {
  const _DayProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final complete = total > 0 && done == total;
    final color = complete ? AppColors.success : theme.textTheme.bodySmall?.color;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Text(
        '$done/$total',
        style: theme.textTheme.labelMedium?.copyWith(
          color: color,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.text});

  final String text;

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
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
