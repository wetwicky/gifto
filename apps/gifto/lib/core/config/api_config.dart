/// Origin of the gifto API.
///
/// Override with `--dart-define=API_BASE_URL=...`. Defaults to the local API.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:5080',
);
