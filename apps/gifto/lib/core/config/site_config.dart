/// Origin of the static site that serves `/confidentialite` and `/conditions`.
///
/// Override with `--dart-define=SITE_BASE_URL=...`. Defaults to the local
/// Static Web Apps CLI port.
const siteBaseUrl = String.fromEnvironment(
  'SITE_BASE_URL',
  defaultValue: 'http://localhost:4280',
);
