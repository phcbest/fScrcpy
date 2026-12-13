import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/network/system_proxy_http_client.dart';

void main() {
  group('SystemProxyConfig.parseWindowsRegistryOutput', () {
    test('parses unified host:port proxy and wildcard bypass rules', () {
      const sample = '''
HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings
    ProxyEnable    REG_DWORD    0x1
    ProxyServer    REG_SZ    127.0.0.1:10808
    ProxyOverride    REG_SZ    <local>;localhost;127.*;192.168.*;*.corp.internal
''';
      final cfg = SystemProxyConfig.parseWindowsRegistryOutput(sample);
      expect(cfg.enabled, isTrue);
      expect(cfg.httpProxy, '127.0.0.1:10808');
      expect(cfg.httpsProxy, '127.0.0.1:10808');

      expect(
        cfg.findProxyForUri(
          Uri.parse('https://github.com/phcbest/fScrcpy'),
          environment: const {},
        ),
        'PROXY 127.0.0.1:10808; DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('http://127.0.0.1:54321/releases'),
          environment: const {},
        ),
        'DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('http://192.168.1.50:8080/manifest.json'),
          environment: const {},
        ),
        'DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('https://cdn.corp.internal/pkg.zip'),
          environment: const {},
        ),
        'DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('http://intranet/file'),
          environment: const {},
        ),
        'DIRECT',
      );
    });

    test('parses per-scheme http/https proxy entries and ignores socks-only', () {
      const sample = '''
    ProxyEnable    REG_DWORD    0x1
    ProxyServer    REG_SZ    http=127.0.0.1:8080;https=127.0.0.1:8443;socks=127.0.0.1:1080
''';
      final cfg = SystemProxyConfig.parseWindowsRegistryOutput(sample);
      expect(cfg.enabled, isTrue);
      expect(
        cfg.findProxyForUri(
          Uri.parse('http://example.com'),
          environment: const {},
        ),
        'PROXY 127.0.0.1:8080; DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('https://example.com'),
          environment: const {},
        ),
        'PROXY 127.0.0.1:8443; DIRECT',
      );
    });

    test('returns disabled when ProxyEnable is 0x0', () {
      const sample = '''
    ProxyEnable    REG_DWORD    0x0
    ProxyServer    REG_SZ    127.0.0.1:10808
''';
      final cfg = SystemProxyConfig.parseWindowsRegistryOutput(sample);
      expect(cfg.enabled, isFalse);
      expect(
        cfg.findProxyForUri(
          Uri.parse('https://github.com'),
          environment: const {},
        ),
        'DIRECT',
      );
    });

    test('prioritizes explicit environment HTTPS_PROXY over system proxy', () {
      const cfg = SystemProxyConfig(
        enabled: true,
        httpProxy: '127.0.0.1:10808',
        httpsProxy: '127.0.0.1:10808',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('https://github.com'),
          environment: const {'HTTPS_PROXY': 'http://127.0.0.1:7890'},
        ),
        'PROXY 127.0.0.1:7890',
      );
    });
  });

  group('SystemProxyConfig.parseMacOsScutilOutput', () {
    test('parses HTTP/HTTPS proxy and ExceptionsList', () {
      const sample = '''
<dictionary> {
  ExceptionsList : <array> {
    0 : *.local
    1 : 169.254/16
  }
  HTTPEnable : 1
  HTTPPort : 7890
  HTTPProxy : 127.0.0.1
  HTTPSEnable : 1
  HTTPSPort : 7890
  HTTPSProxy : 127.0.0.1
}
''';
      final cfg = SystemProxyConfig.parseMacOsScutilOutput(sample);
      expect(cfg.enabled, isTrue);
      expect(
        cfg.findProxyForUri(
          Uri.parse('https://github.com'),
          environment: const {},
        ),
        'PROXY 127.0.0.1:7890; DIRECT',
      );
      expect(
        cfg.findProxyForUri(
          Uri.parse('http://nas.local/a.zip'),
          environment: const {},
        ),
        'DIRECT',
      );
    });
  });
}
