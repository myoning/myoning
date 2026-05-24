// Reusable real-action helpers shared by the cart and checkout e2e tests.
// Each helper drives the app exactly as a user would (taps + navigation),
// keeping the individual tests focused on their assertions.

import 'package:flutter_test/flutter_test.dart';

/// From the splash, open the public directory and tap into Vero's storefront.
/// Leaves the tester settled on the storefront (Productos tab).
Future<void> openVeroStorefront(WidgetTester tester) async {
  await tester.tap(find.text('Vitrinear tiendas'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Las tortas de Vero').first);
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
}

/// On Vero's storefront, open [productName]'s detail and add it to the cart.
/// Returns once the app has settled back on the storefront.
Future<void> addProductToCart(WidgetTester tester, String productName) async {
  await tester.tap(find.text(productName));
  await tester.pumpAndSettle(const Duration(milliseconds: 300));

  // The detail CTA label carries the price (e.g. "Agregar al carrito · $...").
  await tester.tap(find.textContaining('Agregar al carrito'));
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
}
