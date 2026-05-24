import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myoning/main.dart';
import 'package:myoning/util/clp.dart';

void main() {
  test('clp formats Chilean pesos with dots as thousand separators', () {
    expect(clp(0), '\$0');
    expect(clp(1000), '\$1.000');
    expect(clp(18000), '\$18.000');
    expect(clp(1234567), '\$1.234.567');
  });

  testWidgets('App boots and shows splash', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyoningApp()));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('myoning'), findsOneWidget);
    expect(find.text('Vitrinear tiendas'), findsOneWidget);
    expect(find.text('Crear mi tienda'), findsOneWidget);
  });
}
