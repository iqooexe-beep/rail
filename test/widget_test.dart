import 'package:flutter_test/flutter_test.dart';
import 'package:railfast_bd/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('RailFast BD dashboard renders', (tester) async {
    await tester.pumpWidget(const RailFastApp());
    await tester.pumpAndSettle();
    expect(find.text('RailFast BD'), findsOneWidget);
    expect(find.text('Open official booking'), findsOneWidget);
  });
}
