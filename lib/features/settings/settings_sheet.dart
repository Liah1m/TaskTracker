import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/tokens.dart';
import '../../core/errors.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/settings/settings_providers.dart';
import '../../data/backup/backup_providers.dart';

/// Настройки: напоминания и бэкап (docs/03-ux-flows.md).
class SettingsSheet extends ConsumerStatefulWidget {
  const SettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const SettingsSheet(),
    );
  }

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  bool _busy = false;

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ref.read(backupServiceProvider).exportToFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          fileNameOverrides: [file.uri.pathSegments.last],
          subject: 'Бэкап TaskTracker',
        ),
      );
    } on AppFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось экспортировать данные')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    if (_busy) return;

    List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'Выберите бэкап TaskTracker',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть файл')),
        );
      }
      return;
    }
    if (picked.isEmpty || !mounted) return;

    final file = picked.first;
    final replace = await _askMode(file.name);
    if (replace == null || !mounted) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final temp = File(
        '${(await Directory.systemTemp.createTemp()).path}/${file.name}',
      );
      await temp.writeAsBytes(await file.xFile.readAsBytes(), flush: true);
      final count = await ref
          .read(backupServiceProvider)
          .importFromFile(temp, replace: replace);
      await temp.delete().catchError((_) => temp);
      messenger.showSnackBar(
        SnackBar(content: Text('Импортировано записей: $count')),
      );
    } on AppFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось импортировать данные')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _askMode(String fileName) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Импорт данных'),
        content: Text(
          'Файл: $fileName\n\n'
          '«Дополнить» добавит новые записи, существующие останутся.\n'
          '«Заменить» удалит текущие данные и восстановит всё из файла.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Дополнить'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Заменить'),
          ),
        ],
      ),
    );
  }

  Future<void> _setNotifications(bool value) async {
    final controller = ref.read(notificationsEnabledProvider.notifier);
    if (value) {
      await NotificationService.instance.requestPermissions();
    }
    await controller.set(value);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value ? 'Напоминания включены' : 'Напоминания выключены'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notifications = ref.watch(notificationsEnabledProvider);
    final inset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        inset + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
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
                  child: Text('Настройки', style: theme.textTheme.titleLarge),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Закрыть',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Напоминания'),
              subtitle: const Text('Уведомления о привычках по дням недели'),
              value: notifications,
              onChanged: _busy ? null : _setNotifications,
            ),
            const Divider(height: AppSpacing.xl),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.ios_share),
              title: const Text('Экспорт данных'),
              subtitle: const Text('Сохранить привычки и задачи в JSON'),
              enabled: !_busy,
              onTap: _export,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Импорт данных'),
              subtitle: const Text('Восстановить из файла бэкапа'),
              enabled: !_busy,
              onTap: _import,
            ),
            if (_busy) ...[
              const SizedBox(height: AppSpacing.sm),
              const LinearProgressIndicator(minHeight: 2),
            ],
            const Divider(height: AppSpacing.xl),
            Text(
              'Все данные хранятся только на этом устройстве. '
              'Приложение не отправляет их в сеть.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('TaskTracker 0.3.0', style: theme.textTheme.labelSmall),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}
