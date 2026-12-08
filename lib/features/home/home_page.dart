import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/providers/today_provider.dart';
import '../habits/habit_edit_sheet.dart';
import '../habits/habits_grid.dart';
import '../tasks/task_edit_sheet.dart';
import '../tasks/tasks_section.dart';
import 'day_progress.dart';

/// Главный и единственный экран-хост (docs/03-ux-flows.md).
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(todayProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final progress = ref.watch(dayProgressProvider);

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
            _SectionTitle(
              'ПРИВЫЧКИ',
              action: IconButton(
                onPressed: () => HabitEditSheet.show(context),
                icon: const Icon(Icons.add, size: 20),
                tooltip: 'Добавить привычку',
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const HabitsGrid(),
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
  const _SectionTitle(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.labelSmall),
        ),
        ?action,
      ],
    );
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
    final color = complete
        ? AppColors.success
        : theme.textTheme.bodySmall?.color;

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
