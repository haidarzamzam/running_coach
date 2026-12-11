import 'package:flutter/material.dart';

import '../data/races.dart';
import '../theme/app_theme.dart';
import 'workout_widgets.dart';

/// Route sketch from static points. No map API.
class RouteSketch extends StatelessWidget {
  const RouteSketch({super.key, required this.points});

  final List<(double, double)> points;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
        ),
        child: CustomPaint(
          painter: _RoutePainter(
            points: points,
            line: c.accent,
            grid: c.outline,
            start: WorkoutKind.easy.color,
          ),
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({
    required this.points,
    required this.line,
    required this.grid,
    required this.start,
  });

  final List<(double, double)> points;
  final Color line;
  final Color grid;
  final Color start;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    const cells = 6;
    for (var i = 1; i < cells; i++) {
      final x = size.width * i / cells;
      final y = size.height * i / cells;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (points.length < 2) return;

    // Relative to size, with an inset, so the sketch scales at any width.
    final inset = size.shortestSide * 0.08;
    Offset map((double, double) p) => Offset(
      inset + p.$1 * (size.width - inset * 2),
      inset + p.$2 * (size.height - inset * 2),
    );

    final path = Path()..moveTo(map(points.first).dx, map(points.first).dy);
    for (final p in points.skip(1)) {
      final o = map(p);
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = (size.shortestSide * 0.035).clamp(2.5, 5)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final r = (size.shortestSide * 0.04).clamp(4.0, 8.0);
    canvas.drawCircle(map(points.first), r + 2, Paint()..color = line);
    canvas.drawCircle(map(points.first), r, Paint()..color = start);
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.points != points || old.line != line || old.grid != grid;
}

class RouteCardView extends StatelessWidget {
  const RouteCardView({
    super.key,
    required this.name,
    required this.distanceKm,
    required this.sketch,
    this.note,
    this.highlight = false,
  });

  final String name;
  final double distanceKm;
  final List<(double, double)> sketch;

  /// Shown as written. Only the before-secure catalog passes it.
  final String? note;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RouteSketch(points: sketch),
          const SizedBox(height: Gap.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rute komunitas',
                      style: RunText.label(color: c.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(name, style: t.titleMedium),
                  ],
                ),
              ),
              const SizedBox(width: Gap.s),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: distanceKm.toStringAsFixed(0),
                      style: RunText.metric(32, color: c.ink),
                    ),
                    TextSpan(
                      text: ' km',
                      style: RunText.metricUnit(18, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (note != null && note!.isNotEmpty) ...[
            const SizedBox(height: Gap.s),
            Text(note!, style: t.bodyMedium?.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }
}

/// Event card with a big date on the left.
class RaceBannerView extends StatelessWidget {
  const RaceBannerView({
    super.key,
    required this.title,
    this.date,
    this.subtitle,
    this.buttonLabel,
    this.onPressed,
    this.highlight = false,
  });

  final String title;
  final DateTime? date;
  final String? subtitle;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final d = date;
    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 72),
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.s + 4,
                  vertical: Gap.s + 2,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceRaised,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      d == null ? '—' : '${d.day}',
                      style: RunText.metric(40, color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      d == null ? 'TBA' : monthsShort[d.month - 1],
                      style: RunText.label(color: c.accent),
                    ),
                    if (d != null)
                      Text(
                        '${d.year}',
                        style: RunText.label(color: c.muted)
                            .copyWith(fontWeight: FontWeight.w500),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Event lari', style: RunText.label(color: c.muted)),
                    const SizedBox(height: 4),
                    Text(title, style: t.titleLarge),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: t.bodyMedium?.copyWith(color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (buttonLabel != null && buttonLabel!.isNotEmpty) ...[
            const SizedBox(height: Gap.m),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Coach note with the "AL" (Asisten Latihan) avatar.
class TipTextView extends StatelessWidget {
  const TipTextView({super.key, required this.text, this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return RunCard(
      highlight: highlight,
      padding: const EdgeInsets.all(Gap.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CoachAvatar(),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Catatan pelatih', style: RunText.label(color: c.muted)),
                  const SizedBox(height: 4),
                  Text(text, style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoachAvatar extends StatelessWidget {
  const CoachAvatar({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
        child: Text(
          'AL',
          style: RunText.metric(size * 0.45, color: c.onAccent),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}

/// Soft pulsing placeholder while the program is being composed.
class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key, this.height = 180});

  final double height;

  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return FadeTransition(
      opacity: Tween(
        begin: 0.55,
        end: 1.0,
      ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
      child: RunCard(
        child: SizedBox(
          height: widget.height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(64, 22),
              const SizedBox(height: Gap.m),
              bar(140, 40),
              const SizedBox(height: Gap.s),
              bar(110, 16),
              const Spacer(),
              bar(double.infinity, 6),
            ],
          ),
        ),
      ),
    );
  }
}
