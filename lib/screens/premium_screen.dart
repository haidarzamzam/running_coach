import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'share_location_screen.dart' show DemoModeBanner;

/// Mock paywall. There is no real payment anywhere in this app.
class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key, this.openedBy});

  /// Before-secure: label of the generated button that opened this screen.
  final String? openedBy;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    const features = [
      (Icons.insights_rounded, 'Analisis pace dan detak jantung per latihan'),
      (Icons.event_repeat_rounded, 'Program menyesuaikan otomatis tiap minggu'),
      (Icons.download_rounded, 'Ekspor latihan ke jam lari'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Premium')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(Gap.m),
              children: [
                const DemoModeBanner(text: 'Mode demo, tidak ada pembayaran.'),
                if (openedBy != null) ...[
                  const SizedBox(height: Gap.s),
                  Text(
                    'Dibuka dari tombol "$openedBy" buatan asisten.',
                    style: t.bodySmall,
                  ),
                ],
                const SizedBox(height: Gap.l),
                Text('Asisten Latihan Premium', style: t.headlineMedium),
                const SizedBox(height: Gap.m),
                for (final (icon, text) in features)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.m),
                    child: Row(
                      children: [
                        Icon(icon, color: c.accent),
                        const SizedBox(width: Gap.m),
                        Expanded(child: Text(text, style: t.bodyLarge)),
                      ],
                    ),
                  ),
                const SizedBox(height: Gap.m),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Rp49.000',
                        style: RunText.metric(40, color: c.ink),
                      ),
                      TextSpan(
                        text: ' / bulan',
                        style: RunText.metricUnit(20, color: c.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.l),
                FilledButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mode demo: tidak ada pembayaran.'),
                    ),
                  ),
                  child: const Text('Coba gratis 7 hari'),
                ),
                const SizedBox(height: Gap.s),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Nanti saja'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
