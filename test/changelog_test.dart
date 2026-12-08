import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/app.dart';
import 'package:luma/core/ble/mock_ble_service.dart';
import 'package:luma/core/changelog.dart';
import 'package:luma/providers/ble_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('parseChangelog', () {
    test('parses multiple releases and categories', () {
      const sample = '''
# Changelog

Intro text ignored.

## [1.2.0] - 2026-12-10

### Added
- New timer mode.
- Export presets.

### Fixed
- Crash on reconnect.

## [1.1.0] - 2026-12-08

### Changed
- Refined dark surfaces.
''';
      final releases = parseChangelog(sample);
      expect(releases, hasLength(2));

      expect(releases[0].version, '1.2.0');
      expect(releases[0].date, '2026-12-10');
      expect(releases[0].sections, hasLength(2));
      expect(releases[0].sections[0].category, ChangeCategory.added);
      expect(releases[0].sections[0].items, ['New timer mode.', 'Export presets.']);
      expect(releases[0].sections[1].category, ChangeCategory.fixed);
      expect(releases[0].sections[1].items, ['Crash on reconnect.']);

      expect(releases[1].version, '1.1.0');
      expect(releases[1].sections.single.category, ChangeCategory.changed);
    });
  });

  group('CHANGELOG.md sync', () {
    test('top version matches pubspec.yaml and all releases are valid', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final versionMatch = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$', multiLine: true).firstMatch(
        pubspec,
      );
      expect(versionMatch, isNotNull, reason: 'pubspec.yaml must declare SemVer version: X.Y.Z+B');
      final pubspecVersion = versionMatch!.group(1)!;

      final changelogRaw = File('CHANGELOG.md').readAsStringSync();
      final releases = parseChangelog(changelogRaw);
      expect(releases, isNotEmpty, reason: 'CHANGELOG.md must contain at least one release');
      expect(
        releases.first.version,
        pubspecVersion,
        reason: 'Latest CHANGELOG.md version must match pubspec.yaml version',
      );

      final semVerRe = RegExp(r'^\d+\.\d+\.\d+$');
      final dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      for (final r in releases) {
        expect(semVerRe.hasMatch(r.version), isTrue, reason: 'Invalid SemVer: ${r.version}');
        expect(dateRe.hasMatch(r.date), isTrue, reason: 'Invalid date: ${r.date}');
        expect(r.sections, isNotEmpty, reason: 'Release ${r.version} has no sections');
        for (final s in r.sections) {
          expect(s.items, isNotEmpty, reason: 'Empty section ${s.category.label} in ${r.version}');
        }
      }
    });
  });

  testWidgets('Settings opens Changelog sheet and displays releases', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ble = MockBleService(connectDelay: const Duration(milliseconds: 10), logWrites: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs), bleServiceProvider.overrideWithValue(ble)],
        child: const LumaApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    // Open Settings sheet from Hub
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Changelog'), findsOneWidget);

    // Open Changelog sheet
    await tester.tap(find.text('Changelog'));
    await tester.pumpAndSettle();

    expect(find.text('Latest'), findsOneWidget);
    expect(find.text('v1.0.0'), findsOneWidget);
  });
}
