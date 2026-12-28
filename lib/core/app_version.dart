/// Application version constants synchronized from the root `VERSION` file.
///
/// Update `VERSION` and run `scripts/sync_version.ps1` to keep `pubspec.yaml`
/// and this file in sync.
class AppVersion {
  const AppVersion._();

  static const String full = '1.1.2+9';
  static const String name = '1.1.2';
  static const int buildNumber = 9;
  static const String display = 'v$name';
}
