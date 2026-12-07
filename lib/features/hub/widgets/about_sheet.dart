import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

Future<void> showAboutSheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, useSafeArea: true, builder: (_) => const AboutSheet());

class AboutSheet extends StatelessWidget {
  const AboutSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About', style: t.titleLarge),
          const SizedBox(height: 20),
          _LogoRow(t),
          const SizedBox(height: 20),
          const Divider(color: AppColors.borderSubtle, height: 1),
          const SizedBox(height: 20),
          _InfoRow(icon: Icons.bluetooth_rounded, label: 'Protocol', value: 'LED DMX / 9-byte 7E…EF'),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.code_rounded, label: 'Stack', value: 'Flutter · Riverpod · flutter_blue_plus'),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.balance_rounded, label: 'License', value: 'MIT'),
          const SizedBox(height: 20),
          Text(
            'A personal replacement for the LED LAMP (com.ledlamp) app. '
            'No mic, no account, no bloat — just fast daily control in dark environments.',
            style: t.bodySmall?.copyWith(color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _LogoRow extends StatelessWidget {
  const _LogoRow(this.t);

  final TextTheme t;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppColors.glow(const Color(0xFF6E6AFF), intensity: 0.5),
          ),
          child: const Icon(Icons.wb_twilight_rounded, color: Color(0xFF6E6AFF), size: 28),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Luma', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4)),
            Text('Version 1.0.0', style: t.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Text('$label  ', style: t.bodySmall?.copyWith(color: AppColors.textSecondary)),
        Expanded(child: Text(value, style: t.bodySmall?.copyWith(color: AppColors.textPrimary))),
      ],
    );
  }
}
