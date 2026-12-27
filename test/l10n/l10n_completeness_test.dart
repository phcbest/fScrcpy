import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/app/app_localizations.dart';
import 'package:fscrcpy/core/scrcpy/scrcpy_error_diagnoser.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';
import 'package:fscrcpy/l10n/generated/app_localizations.dart';

void main() {
  const expectedFiles = <String, String>{
    'en': 'lib/l10n/app_en.arb',
    'zh': 'lib/l10n/app_zh.arb',
    'zh_Hant': 'lib/l10n/app_zh_Hant.arb',
    'ja': 'lib/l10n/app_ja.arb',
    'ko': 'lib/l10n/app_ko.arb',
    'es': 'lib/l10n/app_es.arb',
  };

  final placeholderPattern = RegExp(r'\{([a-zA-Z0-9_]+)\}');

  Set<String> extractPlaceholders(String value) {
    return placeholderPattern
        .allMatches(value)
        .map((m) => m.group(1)!)
        .toSet();
  }

  Map<String, dynamic> loadArb(String path) {
    final file = File(path);
    expect(file.existsSync(), isTrue, reason: 'Missing ARB file: $path');
    final decoded = jsonDecode(file.readAsStringSync());
    expect(decoded, isA<Map<String, dynamic>>());
    return decoded as Map<String, dynamic>;
  }

  group('ARB catalog completeness & integrity', () {
    late Map<String, dynamic> templateArb;
    late Map<String, String> templateEntries;

    setUpAll(() {
      templateArb = loadArb(expectedFiles['en']!);
      templateEntries = <String, String>{
        for (final entry in templateArb.entries)
          if (!entry.key.startsWith('@')) entry.key: entry.value as String,
      };
    });

    test('all 6 ARB locales have identical keys, non-empty values, and matching placeholders', () {
      expect(templateEntries.length, greaterThanOrEqualTo(1000));

      for (final localeEntry in expectedFiles.entries) {
        final localeTag = localeEntry.key;
        final path = localeEntry.value;
        final arb = loadArb(path);
        expect(arb['@@locale'], localeTag, reason: 'Wrong @@locale in $path');

        final entries = <String, String>{
          for (final e in arb.entries)
            if (!e.key.startsWith('@')) e.key: e.value as String,
        };

        final missing = templateEntries.keys.toSet().difference(entries.keys.toSet());
        final extra = entries.keys.toSet().difference(templateEntries.keys.toSet());
        expect(missing, isEmpty, reason: '[$localeTag] Missing keys: $missing');
        expect(extra, isEmpty, reason: '[$localeTag] Unexpected extra keys: $extra');

        var differedFromEn = 0;
        for (final key in templateEntries.keys) {
          final enVal = templateEntries[key]!;
          final val = entries[key]!;
          expect(
            val.trim().isNotEmpty,
            isTrue,
            reason: '[$localeTag] Empty translation for "$key"',
          );

          final expectedPh = extractPlaceholders(enVal);
          final actualPh = extractPlaceholders(val);
          expect(
            actualPh,
            expectedPh,
            reason: '[$localeTag] Placeholder mismatch on "$key": '
                'expected $expectedPh, got $actualPh',
          );

          if (val != enVal) {
            differedFromEn++;
          }
        }

        if (localeTag != 'en') {
          final ratio = differedFromEn / templateEntries.length;
          expect(
            ratio,
            greaterThan(0.80),
            reason: '[$localeTag] Too many entries identical to English '
                '($differedFromEn/${templateEntries.length})',
          );
        }
      }
    });
  });

  group('AppLanguage & locale resolution', () {
    test('AppLanguage parses persisted tags and script aliases cleanly', () {
      expect(AppLanguage.parse('system'), AppLanguage.system);
      expect(AppLanguage.parse('en'), AppLanguage.en);
      expect(AppLanguage.parse('zh'), AppLanguage.zh);
      expect(AppLanguage.parse('zhHant'), AppLanguage.zhHant);
      expect(AppLanguage.parse('zh_Hant'), AppLanguage.zhHant);
      expect(AppLanguage.parse('zh-Hant'), AppLanguage.zhHant);
      expect(AppLanguage.parse('zh_TW'), AppLanguage.zhHant);
      expect(AppLanguage.parse('zh_HK'), AppLanguage.zhHant);
      expect(AppLanguage.parse('ja'), AppLanguage.ja);
      expect(AppLanguage.parse('ko'), AppLanguage.ko);
      expect(AppLanguage.parse('es'), AppLanguage.es);
      expect(AppLanguage.parse('unknown_value'), AppLanguage.system);
      expect(AppLanguage.parse(null), AppLanguage.system);
    });

    test('AppStrings.resolveSupportedLocale routes all locales and defaults unknown to English', () {
      expect(AppStrings.resolveSupportedLocale(null), const Locale('en'));
      expect(
        AppStrings.resolveSupportedLocale(const Locale('de', 'DE')),
        const Locale('en'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('fr', 'FR')),
        const Locale('en'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('zh', 'CN')),
        const Locale('zh'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('zh', 'TW')),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('zh', 'HK')),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(
        AppStrings.resolveSupportedLocale(
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        ),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('ja', 'JP')),
        const Locale('ja'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('ko', 'KR')),
        const Locale('ko'),
      );
      expect(
        AppStrings.resolveSupportedLocale(const Locale('es', 'MX')),
        const Locale('es'),
      );
    });

    test('lookupAppLocalizations and AppStrings work across all 6 supported locales', () {
      const locales = <Locale>[
        Locale('en'),
        Locale('zh'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        Locale('ja'),
        Locale('ko'),
        Locale('es'),
      ];

      expect(AppLocalizations.supportedLocales.length, locales.length);

      final sampleDiag = ScrcpyErrorDiagnoser.diagnose(const [
        'ERROR: Device unauthorized',
      ])!;

      for (final locale in locales) {
        final s = AppStrings.fromLocale(locale);
        expect(s.settingsCenter.trim(), isNotEmpty);
        expect(s.devicesTitle.trim(), isNotEmpty);
        expect(s.scrcpyDiagnosisTitle(sampleDiag).trim(), isNotEmpty);
        expect(s.scrcpyDiagnosisSuggestion(sampleDiag).trim(), isNotEmpty);
        for (final accent in AppAccentColor.values) {
          expect(s.accentColorLabel(accent).trim(), isNotEmpty);
        }
      }
    });
  });
}
