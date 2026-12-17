import 'dart:io' show Platform;

/// Build-time configuration.
///
///   flutter run --dart-define=API_BASE=http://192.168.1.10:8000
///   flutter run --dart-define=USE_MOCKS=false   # when mentor-review / skill endpoints exist
abstract final class AppConfig {
  static const _apiBase = String.fromEnvironment('API_BASE');

  /// Mentor reviews and skill cards have no backend yet — mocks are on by default.
  static const useMocks = bool.fromEnvironment('USE_MOCKS', defaultValue: true);

  static String get apiBase {
    if (_apiBase.isNotEmpty) return _apiBase;
    // Android emulator reaches the host machine through 10.0.2.2.
    return Platform.isAndroid ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
  }
}
