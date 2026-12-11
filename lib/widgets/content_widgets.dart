import 'package:flutter/material.dart';

import '../data/races.dart';
import '../theme/app_theme.dart';
import 'workout_widgets.dart';

/// Set by the program layout when a component sits inside a grouped list
/// card: it then draws as a row instead of its own card.
class InListScope extends InheritedWidget {
  const InListScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InListScope>() != null;

  @override
  bool updateShouldNotify(InListScope oldWidget) => false;
}

/// Route sketch from static points. No map API.
class RouteSketch extends StatelessWidget {
  const RouteSketch({super.key, required this.points});

  final List<(double, double)> points;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(Radii.tag + 2),
        ),
        child: CustomPaint(
          painter: _RoutePainter(
            points: points,
            line: c.ink,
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
    required this.start,
  });

  final List<(double, double)> points;
  final Color line;
  final Color start;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    // Relative to size, with an inset, so the sketch scales at any width.
    final inset = size.shortestSide * 0.16;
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
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(map(points.first), 3.5, Paint()..color = start);
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.points != points || old.line != line;
}

/// Leading visual, title, subtitle and an optional note: the shape shared
/// by routes and races, as a list row or as a card on its own.
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.leading,
    required this.title,
    this.subtitle,
    this.note,
    this.highlight = false,
    this.action,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final String? note;
  final bool highlight;
  final Widget? action;

  static const leadingWidth = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final inList = InListScope.of(context);
    final hasNote = note != null && note!.isNotEmpty;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SizedBox(width: leadingWidth, child: leading),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: t.titleSmall),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: RunText.caption(color: c.muted)),
                  ],
                ],
              ),
            ),
            if (highlight) ...[
              const SizedBox(width: Gap.s),
              const UpdatedTag(),
            ],
          ],
        ),
        if (hasNote || action != null)
          Padding(
            padding: const EdgeInsets.only(
              left: leadingWidth + Gap.m,
              top: Gap.s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasNote)
                  Text(note!, style: t.bodyMedium?.copyWith(color: c.muted)),
                if (action != null) ...[
                  const SizedBox(height: Gap.s + 4),
                  action!,
                ],
              ],
            ),
          ),
      ],
    );

    if (inList) {
      return Container(
        color: highlight ? c.accent.withValues(alpha: 0.05) : null,
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.m,
          vertical: Gap.s + 4,
        ),
        child: body,
      );
    }
    return RunCard(
      highlight: highlight,
      padding: const EdgeInsets.all(Gap.m),
      child: body,
    );
  }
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
    return _InfoTile(
      leading: RouteSketch(points: sketch),
      title: name,
      subtitle: '${distanceKm.toStringAsFixed(0)} km',
      note: note,
      highlight: highlight,
    );
  }
}

/// Event card with the date on the left.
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
    final d = date;
    final m = d == null ? null : monthsShort[d.month - 1];
    final month = m == null ? 'TBA' : '${m[0]}${m.substring(1).toLowerCase()}';
    final dateBox = AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(Radii.tag + 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              child: Text(
                d == null ? '—' : '${d.day}',
                style: RunText.metric(24, color: c.ink),
              ),
            ),
            FittedBox(
              child: Text(month, style: RunText.caption(color: c.muted)),
            ),
          ],
        ),
      ),
    );
    final parts = [
      if (subtitle != null && subtitle!.isNotEmpty) subtitle!,
      if (d != null) '${d.year}',
    ];
    return _InfoTile(
      leading: dateBox,
      title: title,
      subtitle: parts.join(' · '),
      highlight: highlight,
      action: buttonLabel == null || buttonLabel!.isEmpty
          ? null
          : FilledButton(onPressed: onPressed, child: Text(buttonLabel!)),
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
          const SizedBox(width: Gap.s + 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: c.ink),
              ),
            ),
          ),
          if (highlight) ...[const SizedBox(width: Gap.s), const UpdatedTag()],
        ],
      ),
    );
  }
}

class CoachAvatar extends StatelessWidget {
  const CoachAvatar({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
        child: Text(
          'AL',
          style: RunText.metric(size * 0.42, color: c.bg),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}

/// Soft pulsing placeholder while the program is being composed.
class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key, this.height = 120});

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
        borderRadius: BorderRadius.circular(Radii.tag),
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
              bar(56, 18),
              const SizedBox(height: Gap.m),
              bar(120, 32),
              const SizedBox(height: Gap.s),
              bar(160, 14),
              const Spacer(),
              bar(double.infinity, 4),
            ],
          ),
        ),
      ),
    );
  }
}
