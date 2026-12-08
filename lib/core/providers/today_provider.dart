import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/date_key.dart';

/// Текущий день. Обновляется при смене суток и по запросу (возврат из фона).
class TodayNotifier extends Notifier<DateKey> {
  Timer? _timer;

  @override
  DateKey build() {
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => refresh(),
    );
    ref.onDispose(() => _timer?.cancel());
    return DateKey.today();
  }

  void refresh() {
    final today = DateKey.today();
    if (today != state) state = today;
  }
}

final todayProvider = NotifierProvider<TodayNotifier, DateKey>(
  TodayNotifier.new,
);
