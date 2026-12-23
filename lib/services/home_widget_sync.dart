import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../data/app_repository.dart';
import '../utils/platform_info.dart';

/// Pushes repository values to the Android home-screen widgets.
///
/// The keys, and the `int` type, must match what `AppWidgetProvider.kt` and
/// `BodyWidgetProvider.kt` read. Does nothing on web and iOS.
class HomeWidgetSync {
  HomeWidgetSync(this._repository);

  static const _package = 'com.shadrach.xlock.xlock';

  final AppRepository _repository;
  final Map<String, Map<String, int?>> _lastSent = {};
  Future<void>? _inFlight;
  bool _dirty = false;

  /// Syncs now, then again whenever the repository changes.
  void start() {
    if (!isAndroidDevice) return;
    _repository.addListener(sync);
    sync();
  }

  /// Sends changed values. Calls made while a sync is running are merged into
  /// one follow-up pass, so the last write always carries the latest values.
  Future<void> sync() {
    if (!isAndroidDevice) return Future.value();
    _dirty = true;
    return _inFlight ??= _drain().whenComplete(() => _inFlight = null);
  }

  Future<void> _drain() async {
    while (_dirty) {
      _dirty = false;
      // Before loading finishes the streaks are all 0, which would wipe good data.
      if (!_repository.isLoaded) return;
      final today = _repository.todayLog;
      await _push('AppWidgetProvider', {
        'mentalStreak': _repository.getMentalStreak(),
        'spiritualStreak': _repository.getSpiritualStreak(),
        // The app hides this number behind the PIN, so the widget must too.
        'recoveryStreak': _repository.recoveryLockedWithPin
            ? null
            : _repository.recoveryCleanStreak,
      });
      await _push('BodyWidgetProvider', {
        'waterBottles': today.waterBottles,
        'pushups': today.pushupReps,
      });
    }
  }

  Future<void> _push(String provider, Map<String, int?> values) async {
    if (mapEquals(_lastSent[provider], values)) return;
    try {
      for (final entry in values.entries) {
        await HomeWidget.saveWidgetData<int>(entry.key, entry.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: '$_package.$provider');
      _lastSent[provider] = values;
    } catch (e) {
      debugPrint('Home widget sync error: $e');
    }
  }
}
