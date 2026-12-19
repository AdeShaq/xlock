import 'package:flutter/foundation.dart';

/// Web-safe platform checks. `dart:io`'s `Platform.isAndroid` throws
/// "Unsupported operation" in the browser, so all platform branching
/// goes through these helpers instead.
bool get isAndroidDevice =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

bool get isIOSDevice => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
