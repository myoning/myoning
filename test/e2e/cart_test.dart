// E2E: a buyer opens a product on Vero's storefront, adds it to the cart, and
// the storefront's cart CTA reflects the item. Drives real taps through the
// pushed product-detail sub-route.

import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'storefront_actions.dart';

void main() {
  setUp(resetRouter);

  testWidgets('4 · adding a product to the cart shows the cart CTA', (
    tester,
  ) async {
    useMobileSurface(tester);
    ignoreDirectoryOverflows();
    await pumpApp(tester);

    await openVeroStorefront(tester);

    // Cart starts empty → no bottom cart CTA.
    expect(find.textContaining('Ver carrito'), findsNothing);

    // Tap a product card → product detail opens (pushed /vero/p/<id>).
    await tester.tap(find.text('Lemon pie clásico'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // The detail screen's primary CTA adds to the cart (label carries the
    // price, e.g. "Agregar al carrito · $15.000").
    expect(find.textContaining('Agregar al carrito'), findsOneWidget);
    await tester.tap(find.textContaining('Agregar al carrito'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // Back on the storefront, the cart CTA now reports exactly 1 item.
    expect(find.textContaining('Ver carrito · 1 items'), findsOneWidget);
  });
}
