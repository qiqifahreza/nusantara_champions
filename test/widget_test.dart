import 'package:flutter_test/flutter_test.dart';
import 'package:nusantara_champions/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NusantaraChampionsApp());
    expect(find.text('NUSANTARA'), findsOneWidget);
  });
}
