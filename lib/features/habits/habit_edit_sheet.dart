import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/errors.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/utils/weekday_mask.dart';
import '../../data/database/app_database.dart';
import '../../domain/streak.dart';
import 'habit_icons.dart';
import 'habit_providers.dart';

/// Bottom sheet создания и редактирования привычки (docs/03-ux-flows.md, S4).
class HabitEditSheet extends ConsumerStatefulWidget {
  const HabitEditSheet({super.key, this.habit});

  final Habit? habit;

  bool get isEditing => habit != null;

  static Future<void> show(BuildContext context, {Habit? habit}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => HabitEditSheet(habit: habit),
    );
  }

  @override
  ConsumerState<HabitEditSheet> createState() => _HabitEditSheetState();
}

class _HabitEditSheetState extends ConsumerState<HabitEditSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.habit?.title ?? '',
  );
  late final TextEditingController _target = TextEditingController(
    text: (widget.habit?.target ?? 1).toString(),
  );
  late final TextEditingController _unit = TextEditingController(
    text: widget.habit?.unit ?? '',
  );

  late String _icon = widget.habit?.icon ?? defaultHabitIcon;
  late int _color =
      widget.habit?.color ?? AppColors.habitPalette.first.toARGB32();
  late int _type = widget.habit?.type ?? HabitType.binary;
  late int _weekdays = widget.habit?.weekdays ?? WeekdayMask.everyDay;
  late String? _reminderTime = widget.habit?.reminderTime;

  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final controller = ref.read(habitsControllerProvider);
    final target = int.tryParse(_target.text.trim()) ?? 0;

    if (_reminderTime != null) {
      await NotificationService.instance.requestPermissions();
    }

    try {
      if (widget.isEditing) {
        await controller.update(
          widget.habit!,
          title: _title.text,
          icon: _icon,
          color: _color,
          type: _type,
          target: target,
          unit: _unit.text,
          weekdays: _weekdays,
          reminderTime: _reminderTime,
        );
      } else {
        await controller.create(
          title: _title.text,
          icon: _icon,
          color: _color,
          type: _type,
          target: target,
          unit: _unit.text,
          weekdays: _weekdays,
          reminderTime: _reminderTime,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickReminderTime() async {
    final current = _reminderTime ?? '09:00';
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      ),
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _reminderTime = formatted);
  }

  Future<void> _delete() async {
    final habit = widget.habit;
    if (habit == null) return;

    final controller = ref.read(habitsControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await controller.archive(habit.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Привычка удалена'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () => controller.restore(habit.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        bottomInset + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.isEditing ? 'Привычка' : 'Новая привычка',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Закрыть',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _title,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Название',
                errorText: _error,
                counterText: '',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Label('Иконка'),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final entry in habitIcons.entries)
                  _IconOption(
                    emoji: entry.value,
                    selected: entry.key == _icon,
                    onTap: () => setState(() => _icon = entry.key),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _Label('Цвет'),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final color in AppColors.habitPalette)
                  _ColorOption(
                    color: color,
                    selected: color.toARGB32() == _color,
                    onTap: () => setState(() => _color = color.toARGB32()),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _Label('Тип'),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: HabitType.binary, label: Text('Да/Нет')),
                ButtonSegment(value: HabitType.counter, label: Text('Счётчик')),
              ],
              selected: {_type},
              onSelectionChanged: (selection) =>
                  setState(() => _type = selection.first),
            ),
            if (_type == HabitType.counter) ...[
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _target,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Цель',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: _unit,
                      decoration: const InputDecoration(
                        labelText: 'Единица',
                        hintText: 'стаканов',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                _Label('Дни недели'),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      setState(() => _weekdays = WeekdayMask.everyDay),
                  child: const Text('Каждый день'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (
                  var weekday = DateTime.monday;
                  weekday <= DateTime.sunday;
                  weekday++
                )
                  FilterChip(
                    label: Text(_weekdayLabels[weekday - 1]),
                    selected: WeekdayMask.includesWeekday(_weekdays, weekday),
                    onSelected: (_) => setState(
                      () => _weekdays = WeekdayMask.toggle(_weekdays, weekday),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                _Label('Напоминание'),
                const Spacer(),
                Switch(
                  value: _reminderTime != null,
                  onChanged: (on) =>
                      setState(() => _reminderTime = on ? '09:00' : null),
                ),
              ],
            ),
            if (_reminderTime != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _pickReminderTime,
                  icon: const Icon(Icons.alarm, size: 18),
                  label: Text(_reminderTime!),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Придёт в выбранные дни недели. Разрешение спросим при сохранении.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                if (widget.isEditing)
                  TextButton.icon(
                    onPressed: _saving ? null : _delete,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Удалить'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(widget.isEditing ? 'Сохранить' : 'Добавить'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _weekdayLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.labelSmall);
  }
}

class _IconOption extends StatelessWidget {
  const _IconOption({
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.surfaceContainerHighest,
          border: Border.all(
            color: selected ? AppColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: selected ? Colors.white : Colors.transparent,
            width: 3,
          ),
          boxShadow: selected
              ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 8)]
              : null,
        ),
      ),
    );
  }
}
