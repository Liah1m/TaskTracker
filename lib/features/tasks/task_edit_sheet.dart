import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/errors.dart';
import '../../core/utils/date_key.dart';
import '../../core/utils/date_labels.dart';
import '../../data/database/app_database.dart';
import 'task_providers.dart';

/// Bottom sheet создания и редактирования задачи (docs/03-ux-flows.md, S3).
class TaskEditSheet extends ConsumerStatefulWidget {
  const TaskEditSheet({super.key, this.task});

  final Task? task;

  bool get isEditing => task != null;

  static Future<void> show(BuildContext context, {Task? task}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => TaskEditSheet(task: task),
    );
  }

  @override
  ConsumerState<TaskEditSheet> createState() => _TaskEditSheetState();
}

class _TaskEditSheetState extends ConsumerState<TaskEditSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.task?.title ?? '',
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.task?.notes ?? '',
  );
  late final FocusNode _titleFocus = FocusNode();

  DateKey? _dueDate;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final due = widget.task?.dueDate;
    _dueDate = due == null ? null : DateKey.parse(due);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isEditing) _titleFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _save({bool close = true}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final controller = ref.read(tasksControllerProvider);
    try {
      if (widget.isEditing) {
        await controller.update(
          widget.task!,
          title: _title.text,
          notes: _notes.text,
          dueDate: _dueDate,
        );
        if (mounted) Navigator.of(context).pop();
      } else {
        await controller.create(
          title: _title.text,
          notes: _notes.text,
          dueDate: _dueDate,
        );
        if (mounted) {
          if (close) {
            Navigator.of(context).pop();
          } else {
            _title.clear();
            _notes.clear();
            setState(() => _dueDate = null);
            _titleFocus.requestFocus();
          }
        }
      }
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final task = widget.task;
    if (task == null) return;

    final controller = ref.read(tasksControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await controller.delete(task.id);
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate?.toDateTime() ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = DateKey.from(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateKey.today();
    final tomorrow = today.addDays(1);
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
                    widget.isEditing ? 'Задача' : 'Новая задача',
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
              focusNode: _titleFocus,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              onSubmitted: (_) => _save(close: false),
              decoration: InputDecoration(
                labelText: 'Название',
                errorText: _error,
                counterText: '',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Заметка',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Сегодня'),
                  selected: _dueDate == today,
                  onSelected: (_) => setState(
                    () => _dueDate = _dueDate == today ? null : today,
                  ),
                ),
                ChoiceChip(
                  label: const Text('Завтра'),
                  selected: _dueDate == tomorrow,
                  onSelected: (_) => setState(
                    () => _dueDate = _dueDate == tomorrow ? null : tomorrow,
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event, size: 16),
                  label: Text(
                    _dueDate == null ? 'Дата' : dueDateLabel(_dueDate!),
                  ),
                  onPressed: _pickDate,
                ),
                if (_dueDate != null)
                  TextButton(
                    onPressed: () => setState(() => _dueDate = null),
                    child: const Text('Убрать'),
                  ),
              ],
            ),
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
