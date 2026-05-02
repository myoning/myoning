/// Always fresh, never blank — caching contract.
///
/// `sensitive`  → never serve from cache (auth, plan, customer PII).
/// `heavy`      → serve cached immediately, refresh in background, fade in.
/// `normal`     → fresh window of 5 minutes; older shows shimmer.
enum CachePolicy { sensitive, heavy, normal }

class CacheRules {
  static const Duration freshWindow = Duration(minutes: 5);
  static const Duration minShimmer = Duration(milliseconds: 200);

  /// Simulated network latency in mock mode.
  static const Duration mockLatency = Duration(milliseconds: 600);
}

/// Snapshot returned by a repository: the data and how fresh it is.
class CachedSnapshot<T> {
  final T data;
  final DateTime fetchedAt;
  final bool fromCache;

  const CachedSnapshot({
    required this.data,
    required this.fetchedAt,
    required this.fromCache,
  });

  bool get withinFreshWindow =>
      DateTime.now().difference(fetchedAt) < CacheRules.freshWindow;
}
