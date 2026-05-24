// E2E: buyer discovery flows that start at the splash and exercise the public
// directory and a storefront, driving real taps and asserting on real copy +
// real mock data (Vero's store and products).

import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  setUp(resetRouter);

  testWidgets('1 · buyer lands on the splash and opens the directory', (
    tester,
  ) async {
    useMobileSurface(tester);
    ignoreDirectoryOverflows();
    await pumpApp(tester);

    // The splash brands the app and offers the two entry points.
    expect(find.text('myoning'), findsOneWidget);
    expect(find.text('Vitrinear tiendas'), findsOneWidget);
    expect(find.text('Crear mi tienda'), findsOneWidget);

    // Tap the buyer CTA → navigate to /tiendas.
    await tester.tap(find.text('Vitrinear tiendas'));
    await tester.pumpAndSettle();

    // The directory renders: a real section heading + Vero's real store card.
    expect(find.text('Lo más pedido en tu zona'), findsOneWidget);
    expect(find.text('Las tortas de Vero'), findsWidgets);
  });

  testWidgets('2 · tapping the Vero card opens her storefront with products', (
    tester,
  ) async {
    useMobileSurface(tester);
    ignoreDirectoryOverflows();
    await pumpApp(tester);

    await tester.tap(find.text('Vitrinear tiendas'));
    await tester.pumpAndSettle();

    // Tap the "Las tortas de Vero" card (the "Esta semana" week card).
    await tester.tap(find.text('Las tortas de Vero').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // Storefront header shows the store name (from MockData.vero) and at least
    // one real product from MockData.veroProducts is listed.
    expect(find.text('Las tortas de Vero'), findsWidgets);
    expect(find.text('Lemon pie clásico'), findsOneWidget);
    expect(find.text('Tres leches de chocolate'), findsOneWidget);
  });

  testWidgets('3 · the "Sin gluten" pill switches the directory to results', (
    tester,
  ) async {
    useMobileSurface(tester);
    ignoreDirectoryOverflows();
    await pumpApp(tester);

    await tester.tap(find.text('Vitrinear tiendas'));
    await tester.pumpAndSettle();

    // No filter active yet → no results header.
    expect(find.textContaining('Limpiar filtros'), findsNothing);

    // Tap the "Sin gluten" quick-filter pill.
    await tester.tap(find.text('Sin gluten'));
    await tester.pumpAndSettle();

    // The view switches to RESULTADOS mode: a count header + "Limpiar filtros".
    // Only Vero carries the 'sin gluten' tag in the directory data, so exactly
    // one store matches.
    expect(find.textContaining('Limpiar filtros'), findsOneWidget);
    expect(find.textContaining('Resultados · 1 tienda'), findsOneWidget);
    expect(find.text('Las tortas de Vero'), findsWidgets);
  });
}
