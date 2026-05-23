/// Base URL of the Phoenix storefront API.
///
/// Defaults to production. Override at build time for other environments:
///
///   flutter build web --dart-define=API_BASE_URL=https://api-staging.myoning.com
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.myoning.com',
);
