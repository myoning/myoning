import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Temporary on-screen navigation tracer used to diagnose the web
/// back/forward-swipe desync. Renders a thin strip at the top of the
/// screen with the last navigation events, so a single swipe on a real
/// device reveals the exact sequence (push / pop / re-navigate).
///
/// REMOVE once the swipe bug is fixed. Gated by [enabled] so it can be left
/// out of production builds.
class NavTrace {
  NavTrace._();

  /// Flip to false (or drive from a build flag) to disable everywhere.
  static const bool enabled = true;

  static final ValueNotifier<List<String>> events =
      ValueNotifier<List<String>>(<String>[]);

  static final Stopwatch _sw = Stopwatch()..start();

  static void log(String line) {
    if (!enabled) return;
    final String t = (_sw.elapsedMilliseconds / 1000).toStringAsFixed(2);
    final List<String> next = <String>[...events.value, '$t  $line'];
    events.value = next.length > 16 ? next.sublist(next.length - 16) : next;
    if (kDebugMode) {
      debugPrint('[navtrace] $t  $line');
    }
  }
}

/// Logs page push/pop/replace on the navigator go_router drives.
class NavTraceObserver extends NavigatorObserver {
  String _name(Route<dynamic>? route) {
    if (route == null) return '∅';
    final String? n = route.settings.name;
    if (n != null && n.isNotEmpty) return n;
    return route.settings.arguments?.toString() ?? route.runtimeType.toString();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    NavTrace.log('PUSH    ${_name(route)}   (under ${_name(previousRoute)})');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    NavTrace.log('POP     ${_name(route)}   (to ${_name(previousRoute)})');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    NavTrace.log('REPLACE ${_name(oldRoute)} => ${_name(newRoute)}');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    NavTrace.log('REMOVE  ${_name(route)}');
  }
}

/// Thin, non-interactive overlay that paints the trace at the top.
class NavTraceOverlay extends StatelessWidget {
  const NavTraceOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!NavTrace.enabled) return child;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          child,
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: Container(
                color: const Color(0xE6000000),
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                child: SafeArea(
                  bottom: false,
                  child: ValueListenableBuilder<List<String>>(
                    valueListenable: NavTrace.events,
                    builder: (_, List<String> lines, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (final String l in lines)
                          Text(
                            l,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF7CFC00),
                              fontSize: 9,
                              height: 1.3,
                              fontFamily: 'monospace',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
