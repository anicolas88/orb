import 'package:flutter_test/flutter_test.dart';
import 'package:orb/core/store.dart';
import 'package:orb/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('la pantalla de inicio arranca y llega al juego', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.load();

    await tester.pumpWidget(const OrbeApp());
    await tester.pump();

    expect(find.bySemanticsLabel('JUGAR'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('JUGAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.bySemanticsLabel('Pausa'), findsOneWidget);
  });
}
