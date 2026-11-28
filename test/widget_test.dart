import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/app/app.dart';

void main() {
  testWidgets('Aegis Vault app launch test', (WidgetTester tester) async {
    await tester.pumpWidget(const AegisVaultApp());
    await tester.pump();
    expect(find.byType(AegisVaultApp), findsOneWidget);
  });
}
