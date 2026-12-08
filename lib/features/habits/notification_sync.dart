import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/settings/settings_providers.dart';
import 'habit_providers.dart';

/// Синхронизирует запланированные напоминания с привычками и настройкой.
final notificationSyncProvider = Provider<void>((ref) {
  Future<void> sync() async {
    if (!ref.read(notificationsEnabledProvider)) {
      await NotificationService.instance.cancelAll();
      return;
    }
    final habits = ref.read(activeHabitsProvider).value;
    if (habits != null) {
      await NotificationService.instance.rescheduleAll(habits);
    }
  }

  ref.listen(activeHabitsProvider, (_, _) => sync());
  ref.listen(notificationsEnabledProvider, (_, _) => sync());
  sync();
});
