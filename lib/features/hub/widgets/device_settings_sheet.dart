import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/rgb_pin_order.dart';
import '../../../providers/controller_provider.dart';
import '../../../providers/device_list_provider.dart';

Future<void> showDeviceSettingsSheet(BuildContext context, String deviceId) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => DeviceSettingsSheet(deviceId: deviceId),
);

/// Rename, RGB pin order (with R→G→B test), remove.
class DeviceSettingsSheet extends ConsumerStatefulWidget {
  const DeviceSettingsSheet({super.key, required this.deviceId});

  final String deviceId;

  @override
  ConsumerState<DeviceSettingsSheet> createState() => _DeviceSettingsSheetState();
}

class _DeviceSettingsSheetState extends ConsumerState<DeviceSettingsSheet> {
  late final TextEditingController _name;
  late final DeviceListNotifier _devices = ref.read(deviceListProvider.notifier);
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: ref.read(deviceProvider(widget.deviceId))?.customName ?? '');
  }

  @override
  void dispose() {
    // Save the name on close, so there's no separate Save button to forget.
    if (_devices.byId(widget.deviceId) != null) _devices.rename(widget.deviceId, _name.text);
    _name.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() => _testing = true);
    await ref.read(ledControllerProvider).testPinOrder(widget.deviceId);
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _remove() async {
    final d = ref.read(deviceProvider(widget.deviceId));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text('Remove ${d?.displayName ?? 'device'}?'),
        content: const Text('It will disconnect and disappear from your Hub. You can add it again by scanning.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.offline),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    await _devices.remove(widget.deviceId);
    // If we were on that device's controller, go back to the Hub.
    if (router.state.uri.path.startsWith('/device/')) router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(deviceProvider(widget.deviceId));
    if (d == null) return const SizedBox(height: 120);
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Device settings', style: t.titleLarge),
          const SizedBox(height: 4),
          Text('${d.advertisedName} · ${d.id}', style: t.bodySmall?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Name', hintText: d.advertisedName),
            onSubmitted: (v) => _devices.rename(d.id, v),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text('RGB pin order', style: t.titleMedium),
              const Spacer(),
              TextButton.icon(
                onPressed: d.isConnected && !_testing ? _test : null,
                icon: _testing
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.science_rounded, size: 18),
                label: const Text('Test R→G→B'),
              ),
            ],
          ),
          Text(
            'If red shows as green (etc.), pick the order that makes the test flash red, then green, then blue.',
            style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in RgbPinOrder.values)
                ChoiceChip(
                  label: Text(o.label),
                  selected: d.pinOrder == o,
                  showCheckmark: false,
                  shape: const StadiumBorder(),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.textPrimary,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: d.pinOrder == o ? AppColors.background : AppColors.textPrimary,
                  ),
                  side: const BorderSide(color: AppColors.borderSubtle),
                  onSelected: (_) => _devices.setPinOrder(d.id, o),
                ),
            ],
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: _remove,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Remove device'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.offline,
              side: BorderSide(color: AppColors.offline.withValues(alpha: 0.4)),
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
