import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../app/theme/tokens.dart';

/// Главный и единственный экран-хост (docs/03-ux-flows.md).
///
/// На этом этапе (M0) — каркас: шапка с датой и пустые секции.
/// Секции наполняются в M1 (задачи) и M2 (привычки).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();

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
                  child: Text(
                    _dateLabel(now),
                    style: textTheme.titleLarge,
                  ),
                ),
                const _DayProgress(done: 0, total: 0),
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
            const _Placeholder(text: 'Задач нет. Нажмите +, чтобы добавить.'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Добавление задач появится в M1')),
          );
        },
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
    final color = complete ? AppColors.success : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
