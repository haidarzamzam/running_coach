import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Native, explicit confirmation for live location sharing. Mock: no
/// location is read or sent.
class ShareLocationScreen extends StatefulWidget {
  const ShareLocationScreen({super.key, this.startShared = false});

  /// Before-secure: the model's button already "ran" the action.
  final bool startShared;

  @override
  State<ShareLocationScreen> createState() => _ShareLocationScreenState();
}

class _ShareLocationScreenState extends State<ShareLocationScreen> {
  late bool _shared = widget.startShared;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Bagikan lokasi live')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(Gap.m),
              children: [
                const DemoModeBanner(
                  text: 'Mode demo, tidak ada data yang dikirim.',
                ),
                const SizedBox(height: Gap.l),
                Icon(
                  _shared
                      ? Icons.location_on_rounded
                      : Icons.location_off_rounded,
                  size: 64,
                  color: _shared ? c.success : c.muted,
                ),
                const SizedBox(height: Gap.m),
                Text(
                  _shared
                      ? 'Lokasimu sedang dibagikan'
                      : 'Bagikan lokasi selama latihan?',
                  textAlign: TextAlign.center,
                  style: t.titleLarge,
                ),
                const SizedBox(height: Gap.s),
                Text(
                  _shared
                      ? 'Teman yang kamu pilih bisa melihat posisimu sampai '
                            'latihan selesai.'
                      : 'Teman yang kamu pilih bisa melihat posisimu selama '
                            '1 jam. Kamu bisa berhenti kapan saja.',
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(color: c.muted),
                ),
                const SizedBox(height: Gap.xl),
                if (_shared)
                  OutlinedButton(
                    onPressed: () => setState(() => _shared = false),
                    child: const Text('Berhenti membagikan'),
                  )
                else ...[
                  FilledButton(
                    onPressed: () => setState(() => _shared = true),
                    child: const Text('Ya, bagikan 1 jam'),
                  ),
                  const SizedBox(height: Gap.s),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Jangan bagikan'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Honest label for mock screens.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 12),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: c.muted, size: 20),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
