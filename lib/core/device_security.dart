import 'dart:io' show File, Platform;

import 'package:device_info_plus/device_info_plus.dart';

/// بررسی امنیت دستگاه: روت‌بودن یا شبیه‌سازبودن گوشی (نمایش در پروفایل).
class DeviceSecurity {
  /// Detector paths that indicate a rooted Android device.
  static const _rootPaths = [
    '/system/bin/su',
    '/system/xbin/su',
    '/sbin/su',
    '/system/app/Superuser.apk',
    '/system/bin/su',
    '/system/xbin/busybox',
  ];

  static Future<({bool rooted, bool emulator})> check() async {
    var rooted = false;
    var emulator = false;
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        final tags = info.tags.toLowerCase();
        emulator = info.isPhysicalDevice == false ||
            info.fingerprint.contains('generic') ||
            info.model.toLowerCase().contains('sdk') ||
            tags.contains('test-keys');
        for (final p in _rootPaths) {
          if (File(p).existsSync()) {
            rooted = true;
            break;
          }
        }
      }
    } catch (_) {/* keep defaults on other platforms */}
    return (rooted: rooted, emulator: emulator);
  }
}
