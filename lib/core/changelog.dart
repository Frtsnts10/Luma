import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ChangeCategory {
  added('Added'),
  changed('Changed'),
  fixed('Fixed'),
  removed('Removed');

  const ChangeCategory(this.label);
  final String label;

  static ChangeCategory? fromHeading(String heading) {
    return switch (heading.trim().toLowerCase()) {
      'added' => ChangeCategory.added,
      'changed' => ChangeCategory.changed,
      'fixed' => ChangeCategory.fixed,
      'removed' => ChangeCategory.removed,
      _ => null,
    };
  }
}

class ChangelogSection {
  const ChangelogSection({required this.category, required this.items});

  final ChangeCategory category;
  final List<String> items;
}

class ChangelogRelease {
  const ChangelogRelease({required this.version, required this.date, required this.sections});

  final String version;
  final String date;
  final List<ChangelogSection> sections;
}

final _releaseHeaderRe = RegExp(r'^##\s+\[([^\]]+)\]\s*-\s*(\S+)\s*$');
final _sectionHeaderRe = RegExp(r'^###\s+(.+)$');

/// Parses a Keep-a-Changelog formatted markdown document into structured releases.
List<ChangelogRelease> parseChangelog(String markdown) {
  final releases = <ChangelogRelease>[];
  String? currentVersion;
  String? currentDate;
  List<ChangelogSection> currentSections = [];
  ChangeCategory? currentCategory;
  List<String> currentItems = [];

  void flushSection() {
    if (currentCategory != null && currentItems.isNotEmpty) {
      currentSections.add(ChangelogSection(category: currentCategory!, items: List.unmodifiable(currentItems)));
    }
    currentCategory = null;
    currentItems = [];
  }

  void flushRelease() {
    flushSection();
    if (currentVersion != null && currentDate != null) {
      releases.add(
        ChangelogRelease(
          version: currentVersion!,
          date: currentDate!,
          sections: List.unmodifiable(currentSections),
        ),
      );
    }
    currentVersion = null;
    currentDate = null;
    currentSections = [];
  }

  for (final rawLine in markdown.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    final releaseMatch = _releaseHeaderRe.firstMatch(line);
    if (releaseMatch != null) {
      flushRelease();
      currentVersion = releaseMatch.group(1)!;
      currentDate = releaseMatch.group(2)!;
      continue;
    }

    if (currentVersion == null) continue;

    final sectionMatch = _sectionHeaderRe.firstMatch(line);
    if (sectionMatch != null) {
      flushSection();
      currentCategory = ChangeCategory.fromHeading(sectionMatch.group(1)!);
      continue;
    }

    if (line.startsWith('- ') && currentCategory != null) {
      currentItems.add(line.substring(2).trim());
    }
  }

  flushRelease();
  return List.unmodifiable(releases);
}

final changelogProvider = FutureProvider<List<ChangelogRelease>>((ref) async {
  final raw = await rootBundle.loadString('CHANGELOG.md');
  return parseChangelog(raw);
});

final appVersionProvider = Provider<String>((ref) {
  final releases = ref.watch(changelogProvider).asData?.value;
  if (releases == null || releases.isEmpty) return '';
  return releases.first.version;
});
