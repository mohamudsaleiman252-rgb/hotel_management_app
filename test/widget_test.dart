import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:hotel_management_app/main.dart';
import 'package:hotel_management_app/providers/app_state.dart';

void main() {
  testWidgets('Hotel app shows authentication', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const HotelApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
