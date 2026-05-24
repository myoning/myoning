// E2E: full buyer checkout. From a cart with one item, the buyer opens the
// cart sheet, proceeds to checkout, fills name + departamento, and taps
// "Pedir por WhatsApp". We observe the wa.me URL by faking the url_launcher
// platform (no real WhatsApp / no real launch), and assert the cart clears.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// `link.dart` provides the `LinkDelegate` type that the platform interface's
// `linkDelegate` getter returns; the package barrel does not re-export it.
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'harness.dart';
import 'storefront_actions.dart';

/// A fake url_launcher platform that records the launched URL instead of
/// opening anything, and reports success. The modern `launchUrl(Uri, ...)`
/// facade calls [launchUrl] directly; [launch] is overridden as a defensive
/// fallback for the legacy path.
class _RecordingUrlLauncher extends UrlLauncherPlatform {
  String? lastLaunched;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    lastLaunched = url;
    return true;
  }

  @override
  Future<bool> launch(
    String url, {
    required bool useSafariVC,
    required bool useWebView,
    required bool enableJavaScript,
    required bool enableDomStorage,
    required bool universalLinksOnly,
    required Map<String, String> headers,
    String? webOnlyWindowName,
  }) async {
    lastLaunched = url;
    return true;
  }
}

/// Finds a [TextField] by its decoration's hint text.
Finder _fieldWithHint(String hint) {
  return find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );
}

void main() {
  late UrlLauncherPlatform original;
  late _RecordingUrlLauncher fake;

  setUp(() {
    resetRouter();
    original = UrlLauncherPlatform.instance;
    fake = _RecordingUrlLauncher();
    UrlLauncherPlatform.instance = fake;
  });

  tearDown(() {
    UrlLauncherPlatform.instance = original;
  });

  testWidgets(
    '5 · full checkout opens a wa.me link with Vero\'s phone and clears cart',
    (tester) async {
      useMobileSurface(tester);
      ignoreDirectoryOverflows();
      await pumpApp(tester);

      await openVeroStorefront(tester);
      await addProductToCart(tester, 'Lemon pie clásico');

      // "Agregar al carrito" raised a floating SnackBar that overlays the
      // bottom cart CTA; let its 2s timer elapse (and the exit animation
      // settle) so the tap below lands on the CTA, not the SnackBar.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Open the cart sheet from the storefront CTA.
      expect(find.textContaining('Ver carrito · 1 items'), findsOneWidget);
      await tester.tap(find.textContaining('Ver carrito · 1 items'));
      await tester.pumpAndSettle();

      // The cart sheet's WhatsApp CTA carries the subtotal; tapping it pops the
      // cart and opens the checkout sheet.
      expect(find.text('Tu carrito'), findsOneWidget);
      await tester.tap(find.textContaining('Pedir por WhatsApp ·'));
      await tester.pumpAndSettle();

      // Checkout sheet is up.
      expect(find.text('Confirmar pedido'), findsOneWidget);

      // Fill the required fields (name + departamento).
      await tester.enterText(_fieldWithHint('Camila Rojas'), 'Samuel Pérez');
      await tester.enterText(_fieldWithHint('Dpto 808'), 'Dpto 1204');
      await tester.pumpAndSettle();

      // Send: the checkout CTA is exactly "Pedir por WhatsApp" (no suffix).
      await tester.tap(find.text('Pedir por WhatsApp'));
      await tester.pumpAndSettle();

      // The fake launcher received a wa.me link addressed to Vero's phone
      // digits (+56912345678 → 56912345678) with a prefilled text payload.
      expect(fake.lastLaunched, isNotNull);
      expect(fake.lastLaunched, startsWith('https://wa.me/56912345678?text='));

      // On success the cart is cleared: returning to the storefront, the cart
      // CTA is gone.
      expect(find.textContaining('Ver carrito'), findsNothing);
    },
  );
}
