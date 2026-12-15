import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/device_apps_service.dart';

void main() {
  group('DeviceAppsService.parsePackageList', () {
    test('parses APK paths containing equals signs and sorts alphabetically', () {
      const sample = '''
package:/data/app/~~abc==/com.zeta.app-xyz==/base.apk=com.zeta.app
package:/data/app/~~def==/com.alpha.app-123==/base.apk=com.alpha.app
''';
      final list = DeviceAppsService.parsePackageList(sample, isSystem: false);
      expect(list.length, 2);
      expect(list[0].packageName, 'com.alpha.app');
      expect(
        list[0].apkPath,
        '/data/app/~~def==/com.alpha.app-123==/base.apk',
      );
      expect(list[0].isSystem, isFalse);
      expect(list[1].packageName, 'com.zeta.app');
    });

    test('parseCombinedPackageList groups user apps before system apps', () {
      const sample = '''
__THIRD__
package:/data/app/base.apk=com.user.demo
__SYS__
package:/system/app/Settings.apk=com.android.settings
''';
      final list = DeviceAppsService.parseCombinedPackageList(sample);
      expect(list.length, 2);
      expect(list[0].packageName, 'com.user.demo');
      expect(list[0].isSystem, isFalse);
      expect(list[1].packageName, 'com.android.settings');
      expect(list[1].isSystem, isTrue);
    });
  });

  group('DeviceAppsService.parsePackageDetails', () {
    test('extracts version, SDK levels, timestamps, and granted permissions', () {
      const sample = '''
  Package [com.example.shop] (123456):
    userId=10248
    codePath=/data/app/~~aaa==/com.example.shop
    versionCode=42 minSdk=24 targetSdk=34
    versionName=2.4.1
    firstInstallTime=2026-01-10 09:00:00
    lastUpdateTime=2026-12-13 15:20:00
    runtime permissions:
      android.permission.CAMERA: granted=true, flags=[ USER_SET ]
      android.permission.RECORD_AUDIO: granted=false
      android.permission.POST_NOTIFICATIONS: granted=true
''';
      final details = DeviceAppsService.parsePackageDetails(
        'com.example.shop',
        sample,
      );
      expect(details.versionName, '2.4.1');
      expect(details.versionCode, '42');
      expect(details.minSdk, '24');
      expect(details.targetSdk, '34');
      expect(details.uid, '10248');
      expect(details.firstInstallTime, '2026-01-10 09:00:00');
      expect(details.lastUpdateTime, '2026-12-13 15:20:00');
      expect(details.grantedPermissions, [
        'android.permission.CAMERA',
        'android.permission.POST_NOTIFICATIONS',
      ]);
      expect(details.runtimePermissions, hasLength(3));
      final byName = {
        for (final p in details.runtimePermissions) p.name: p,
      };
      expect(byName['android.permission.CAMERA']?.granted, isTrue);
      expect(byName['android.permission.RECORD_AUDIO']?.granted, isFalse);
      expect(byName['android.permission.POST_NOTIFICATIONS']?.granted, isTrue);
      expect(byName['android.permission.CAMERA']?.shortName, 'CAMERA');
    });

    test('detects SYSTEM_FIXED runtime permissions and ignores non-runtime sections',
        () {
      const sample = '''
  Package [com.example.sys] (999):
    install permissions:
      android.permission.INTERNET: granted=true
    runtime permissions:
      android.permission.ACCESS_FINE_LOCATION: granted=true, flags=[ SYSTEM_FIXED ]
      android.permission.CAMERA: granted=false, flags=[ USER_SET ]
    other section:
      android.permission.BLUETOOTH: granted=true
''';
      final details = DeviceAppsService.parsePackageDetails(
        'com.example.sys',
        sample,
      );
      expect(details.runtimePermissions, hasLength(2));
      expect(details.runtimePermissions[0].name, 'android.permission.ACCESS_FINE_LOCATION');
      expect(details.runtimePermissions[0].isSystemFixed, isTrue);
      expect(details.runtimePermissions[1].name, 'android.permission.CAMERA');
      expect(details.runtimePermissions[1].granted, isFalse);
      expect(details.runtimePermissions[1].isSystemFixed, isFalse);
    });
  });
}
