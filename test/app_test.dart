import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/main.dart';

void main() {
  testWidgets('shows the app name', (tester) async {
    await tester.pumpWidget(const MyWatchHistoryApp());
    expect(find.text('My Watch History'), findsOneWidget);
  });
}
