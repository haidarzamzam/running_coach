import 'package:flutter/material.dart';

import '../config/flags.dart';
import '../theme/app_theme.dart';

/// Counts taps on the title; five quick taps open the demo panel.
class SecretTapDetector extends StatefulWidget {
  const SecretTapDetector({
    super.key,
    required this.child,
    required this.onTriggered,
    this.taps = 5,
  });

  final Widget child;
  final VoidCallback onTriggered;
  final int taps;

  @override
  State<SecretTapDetector> createState() => _SecretTapDetectorState();
}

class _SecretTapDetectorState extends State<SecretTapDetector> {
  int _count = 0;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  void _onTap() {
    final now = DateTime.now();
    _count = now.difference(_last) > const Duration(seconds: 2) ? 1 : _count + 1;
    _last = now;
    if (_count >= widget.taps) {
      _count = 0;
      widget.onTriggered();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: widget.child,
    );
  }
}

/// Hidden panel for the stage demo. Its choices beat Remote Config and stay
/// stored locally until cleared.
Future<void> showDemoPanel(
  BuildContext context, {
  required AppFlags flags,
  required VoidCallback onResetSurface,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: RunColors.of(context).surface,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => ListenableBuilder(
      listenable: flags,
      builder: (context, _) =>
          _DemoPanel(flags: flags, onResetSurface: onResetSurface),
    ),
  );
}

class _DemoPanel extends StatelessWidget {
  const _DemoPanel({required this.flags, required this.onResetSurface});

  final AppFlags flags;
  final VoidCallback onResetSurface;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final secure = flags.isSecure;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Panel Demo', style: t.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Pilihan di sini mengalahkan Remote Config dan tersimpan di '
              'perangkat ini.',
              style: t.bodyMedium?.copyWith(color: c.muted),
            ),
            const SizedBox(height: Gap.m),
            _SwitchRow(
              title: secure ? 'Sesudah Secure' : 'Sebelum Secure',
              subtitle: 'Sumber: ${flags.securityModeSource.label}',
              value: secure,
              activeColor: c.success,
              onChanged: (v) => flags.setPanelMode(
                v ? SecurityMode.afterSecure : SecurityMode.beforeSecure,
              ),
            ),
            _SwitchRow(
              title: 'GenUI aktif',
              subtitle: flags.genuiEnabled
                  ? 'Asisten menyusun program. Sumber: '
                        '${flags.genuiEnabledSource.label}'
                  : 'Mati: tampilkan program bawaan. Sumber: '
                        '${flags.genuiEnabledSource.label}',
              value: flags.genuiEnabled,
              onChanged: flags.setPanelGenuiEnabled,
            ),
            const SizedBox(height: Gap.s),
            Text(
              'Model: ${flags.geminiModel}',
              style: t.bodySmall,
            ),
            const SizedBox(height: Gap.m),
            Text('Tema', style: t.titleMedium),
            const SizedBox(height: Gap.s),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(48, 48),
                selectedBackgroundColor: c.accent,
                selectedForegroundColor: c.onAccent,
              ),
              segments: const [
                ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
              ],
              selected: {flags.themeMode},
              onSelectionChanged: (s) => flags.setThemeMode(s.first),
            ),
            const SizedBox(height: Gap.l),
            OutlinedButton.icon(
              onPressed: () {
                onResetSurface();
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset surface'),
            ),
            if (flags.hasPanelOverrides) ...[
              const SizedBox(height: Gap.s),
              TextButton(
                onPressed: flags.clearPanelOverrides,
                child: const Text('Ikuti Remote Config lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle),
      value: value,
      activeTrackColor: activeColor,
      onChanged: onChanged,
    );
  }
}
