import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/device_shortcuts_service.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';

void main() {
  group('DeviceShortcutsService.parseDeveloperState', () {
    test('parses single-RTT developer state snapshot accurately', () {
      const sample = '''
__LAYOUT__
true
__OVERDRAW__
show
__POINTER__
1
__TOUCHES__
0
__ANIM__
0.5
__NIGHT__
Night mode: yes
__PROXY__
192.168.1.25:9000
__TOP__
  topResumedActivity=ActivityRecord{a1b2c3 u0 com.example.shop/.ui.CartActivity t42}
''';
      final state = DeviceShortcutsService.parseDeveloperState(sample);
      expect(state.layoutBounds, isTrue);
      expect(state.gpuOverdraw, isTrue);
      expect(state.pointerLocation, isTrue);
      expect(state.showTouches, isFalse);
      expect(state.animationScale, 0.5);
      expect(state.nightMode, 'yes');
      expect(state.hasHttpProxy, isTrue);
      expect(state.httpProxy, '192.168.1.25:9000');
      expect(state.foregroundPackage, 'com.example.shop');
      expect(state.foregroundActivity, 'com.example.shop.ui.CartActivity');
    });

    test('treats :0 and null proxy values as direct (no proxy)', () {
      const sample = '''
__LAYOUT__
false
__OVERDRAW__
false
__POINTER__
0
__TOUCHES__
1
__ANIM__
1.0
__NIGHT__
Night mode: auto
__PROXY__
:0
__TOP__
''';
      final state = DeviceShortcutsService.parseDeveloperState(sample);
      expect(state.layoutBounds, isFalse);
      expect(state.gpuOverdraw, isFalse);
      expect(state.showTouches, isTrue);
      expect(state.nightMode, 'auto');
      expect(state.hasHttpProxy, isFalse);
      expect(state.httpProxy, isNull);
    });
  });

  group('DeviceShortcutsService.shellSingleQuote', () {
    test('escapes embedded single quotes and query parameters safely', () {
      expect(
        DeviceShortcutsService.shellSingleQuote(
          "myapp://item?a=1&b=it's",
        ),
        "'myapp://item?a=1&b=it'\\''s'",
      );
    });
  });

  group('AppSettings shortcuts persistence', () {
    test('round-trips shellSnippets, recentDeepLinks, and autoClearProxyOnExit',
        () {
      const original = AppSettings(
        autoClearProxyOnExit: false,
        shellSnippets: [
          ShellSnippet(
            id: 's1',
            name: 'Meminfo',
            command: 'dumpsys meminfo com.demo',
          ),
        ],
        recentDeepLinks: ['myapp://home', 'https://example.com/a?x=1'],
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.autoClearProxyOnExit, isFalse);
      expect(restored.shellSnippets.length, 1);
      expect(restored.shellSnippets.first.name, 'Meminfo');
      expect(restored.shellSnippets.first.command, 'dumpsys meminfo com.demo');
      expect(restored.recentDeepLinks, ['myapp://home', 'https://example.com/a?x=1']);
    });
  });
}
