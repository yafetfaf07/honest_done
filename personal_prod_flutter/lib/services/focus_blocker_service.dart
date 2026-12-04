import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class BlockerPermissions {
  const BlockerPermissions({
    required this.usageAccess,
    required this.overlay,
  });

  final bool usageAccess;
  final bool overlay;

  bool get allGranted => usageAccess && overlay;
}

/// Bridges Flutter to Android's on-device [FocusBlockerService].
///
/// On non-Android platforms every method degrades gracefully to a no-op so
/// desktop, web, and widget tests continue to work without platform errors.
class FocusBlockerService {
  const FocusBlockerService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.personal_prod/focus_blocker');

  static const List<String> tiktokPackages = [
    'com.zhiliaoapp.musically',
    'com.ss.android.ugc.trill',
    'com.zhiliaoapp.musically.go',
    'com.ss.android.ugc.trill.go',
    'com.tiktok.lite.go',
  ];
  static const List<String> instagramPackages = ['com.instagram.android'];
  static const List<String> youtubePackages = ['com.google.android.youtube'];

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<BlockerPermissions> hasPermissions() async {
    if (!isSupported) {
      return const BlockerPermissions(usageAccess: false, overlay: false);
    }
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('hasPermissions');
      return BlockerPermissions(
        usageAccess: res?['usageAccess'] as bool? ?? false,
        overlay: res?['overlay'] as bool? ?? false,
      );
    } on PlatformException {
      return const BlockerPermissions(usageAccess: false, overlay: false);
    } on MissingPluginException {
      return const BlockerPermissions(usageAccess: false, overlay: false);
    }
  }

  static Future<void> openUsageAccessSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openUsageAccessSettings');
    } on PlatformException {
      // Ignore on unsupported devices.
    }
  }

  static Future<void> openOverlaySettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openOverlaySettings');
    } on PlatformException {
      // Ignore on unsupported devices.
    }
  }

  static Future<void> startBlocking({
    required List<String> packages,
    required String sessionTitle,
  }) async {
    if (!isSupported || packages.isEmpty) return;
    try {
      await _channel.invokeMethod<void>('startBlocking', {
        'packages': packages,
        'sessionTitle': sessionTitle,
      });
    } on PlatformException {
      // Ignore if service cannot start.
    }
  }

  static Future<void> stopBlocking() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stopBlocking');
    } on PlatformException {
      // Ignore on teardown.
    }
  }
}
