import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/changelog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

Future<void> showChangelogSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => const ChangelogSheet(),
);

class ChangelogSheet extends ConsumerWidget {
  const ChangelogSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final asyncReleases = ref.watch(changelogProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Changelog', style: t.titleLarge),
                const Spacer(),
                if (asyncReleases.asData?.value.isNotEmpty ?? false)
                  _VersionPill(version: 'v${asyncReleases.asData!.value.first.version}', highlight: true),
              ],
            ),
            const SizedBox(height: 16),
            Flexible(
              child: asyncReleases.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Unable to load changelog.',
                    style: t.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                data: (releases) => ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: releases.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _ReleaseCard(release: releases[i], isLatest: i == 0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release, required this.isLatest});

  final ChangelogRelease release;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusTile),
        border: Border.all(
          color: isLatest ? const Color(0xFF6E6AFF).withValues(alpha: 0.45) : AppColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'v${release.version}',
                      style: t.titleMedium?.copyWith(fontFeatures: AppTheme.tabular, fontWeight: FontWeight.w700),
                    ),
                    if (isLatest) const _VersionPill(version: 'Latest', highlight: true),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                release.date,
                style: t.bodySmall?.copyWith(color: AppColors.textSecondary, fontFeatures: AppTheme.tabular),
              ),
            ],
          ),
          for (final section in release.sections) ...[
            const SizedBox(height: 12),
            _CategoryBadge(category: section.category),
            const SizedBox(height: 8),
            for (final item in section.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 10),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: _categoryColor(section.category),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: t.bodySmall?.copyWith(color: AppColors.textPrimary, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _VersionPill extends StatelessWidget {
  const _VersionPill({required this.version, this.highlight = false});

  final String version;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF6E6AFF).withValues(alpha: 0.18) : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
        border: Border.all(
          color: highlight ? const Color(0xFF6E6AFF).withValues(alpha: 0.4) : AppColors.borderSubtle,
        ),
      ),
      child: Text(
        version,
        style: t.labelSmall?.copyWith(
          color: highlight ? const Color(0xFFA7A4FF) : AppColors.textSecondary,
          fontFeatures: AppTheme.tabular,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final ChangeCategory category;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = _categoryColor(category);
    return Text(
      category.label.toUpperCase(),
      style: t.labelSmall?.copyWith(
        color: color,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

Color _categoryColor(ChangeCategory category) => switch (category) {
  ChangeCategory.added => AppColors.connected,
  ChangeCategory.changed => AppColors.scanning,
  ChangeCategory.fixed => const Color(0xFF64D2FF),
  ChangeCategory.removed => AppColors.offline,
};
