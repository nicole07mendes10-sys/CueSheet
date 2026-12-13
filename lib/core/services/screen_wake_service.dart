import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Controls whether the device display stays awake while reading sheet cues.
abstract interface class ScreenWakeService {
  /// Requests that the device screen remain awake.
  Future<void> enable();

  /// Releases the active keep-screen-awake request.
  Future<void> disable();
}

/// Default [ScreenWakeService] backed by `wakelock_plus` with safe fallback
/// when invoked in tests or unsupported environments.
class WakelockPlusScreenWakeService implements ScreenWakeService {
  /// Creates a [WakelockPlusScreenWakeService].
  const WakelockPlusScreenWakeService();

  @override
  Future<void> enable() async {
    try {
      await WakelockPlus.enable();
    } on MissingPluginException {
      // Safe no-op in headless widget tests without platform channels.
    } on PlatformException {
      // Ignore platform channel failures so the reader remains responsive.
    }
  }

  @override
  Future<void> disable() async {
    try {
      await WakelockPlus.disable();
    } on MissingPluginException {
      // Safe no-op in headless widget tests without platform channels.
    } on PlatformException {
      // Ignore platform channel failures so disposal stays clean.
    }
  }
}
