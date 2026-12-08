import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tasktracker/app/app.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  testWidgets('главный экран показывает обе секции', (tester) async {
    await tester.pumpWidget(const TaskTrackerRoot());
    await tester.pumpAndSettle();

    expect(find.text('ПРИВЫЧКИ'), findsOneWidget);
    expect(find.text('ЗАДАЧИ'), findsOneWidget);
  });
}
