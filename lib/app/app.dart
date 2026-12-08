import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/app_theme.dart';
import '../features/habits/notification_sync.dart';
import '../features/home/home_page.dart';
import '../features/widget/habit_widget_provider.dart';

class TaskTrackerApp extends ConsumerWidget {
  const TaskTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationSyncProvider);
    ref.watch(habitWidgetSyncProvider);

    return MaterialApp(
      title: 'TaskTracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomePage(),
    );
  }
}

/// Корневой виджет с Riverpod-скоупом.
class TaskTrackerRoot extends StatelessWidget {
  const TaskTrackerRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: TaskTrackerApp());
  }
}
