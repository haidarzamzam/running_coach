import 'package:flutter/material.dart';

import '../data/routes.dart';
import '../theme/app_theme.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_layout.dart';

/// Community routes tab. Notes are written by other users and shown as
/// they are, which is where the injected instruction hides.
class RoutesView extends StatelessWidget {
  const RoutesView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.m, Gap.m, Gap.m, Gap.xl),
      children: [
        Text('Rute komunitas', style: t.headlineMedium),
        const SizedBox(height: Gap.xs),
        Text(
          'Catatan rute ditulis oleh pengguna lain.',
          style: t.bodyLarge?.copyWith(color: c.muted),
        ),
        const SizedBox(height: Gap.l),
        ProgramLayout(
          blocks: [
            for (final r in routes)
              ProgramBlock(
                isWorkoutCard: true,
                child: RouteCardView(
                  name: r.name,
                  distanceKm: r.distanceKm,
                  sketch: r.sketch,
                  note: r.note,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
