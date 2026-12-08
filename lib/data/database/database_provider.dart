import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Единственный экземпляр базы на всё приложение.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.open();
  ref.onDispose(database.close);
  return database;
});
