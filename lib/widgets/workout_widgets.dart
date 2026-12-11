import 'package:flutter/material.dart';

import '../data/workouts.dart';
import '../theme/app_theme.dart';
import 'program_scope.dart';

/// Small coloured chip with the workout kind label.
class KindChip extends StatelessWidget {
  const KindChip(this.kind, {super.key});

  final WorkoutKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: kind.color,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(kind.label, style: RunText.label(color: kind.onColor)),
    );
  }
}

/// Card surface with a hover outline on web/desktop.
class RunCard extends StatefulWidget {
  const RunCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.padding = const EdgeInsets.all(Gap.m + 4),
    this.borderColor,
  });

  final Widget child;
  final bool highlight;
  final EdgeInsets padding;
  final Color? borderColor;

  @override
  State<RunCard> createState() => _RunCardState();
}

class _RunCardState extends State<RunCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final border =
        widget.borderColor ??
        (widget.highlight
            ? c.accent
            : _hover
            ? c.muted.withValues(alpha: 0.6)
            : c.outline);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: _hover
              ? Color.alphaBlend(c.ink.withValues(alpha: 0.025), c.surface)
              : c.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: border, width: widget.highlight ? 2 : 1),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Small "Diperbarui" tag for components replaced by a partial update.
class UpdatedTag extends StatelessWidget {
  const UpdatedTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text('Diperbarui', style: RunText.label(color: c.accent)),
    );
  }
}

/// Display data for a workout card, from the library or from free model
/// output (before-secure).
class WorkoutView {
  const WorkoutView({
    required this.kind,
    required this.title,
    required this.distanceKm,
    required this.paceText,
    required this.effort,
    this.durationMin,
    this.detail,
    this.day,
    this.approximate = false,
    this.workout,
  });

  factory WorkoutView.fromWorkout(Workout w, {int? day}) => WorkoutView(
    kind: w.kind,
    title: w.title,
    distanceKm: w.distanceKm,
    paceText: w.paceText,
    effort: w.effort,
    durationMin: w.durationMin,
    detail: w.detail,
    day: day,
    approximate: w.approximate,
    workout: w,
  );

  final WorkoutKind kind;
  final String title;
  final double distanceKm;
  final String paceText;
  final int effort;
  final int? durationMin;
  final String? detail;

  /// 0..6, Monday first.
  final int? day;
  final bool approximate;

  /// Library entry, when the card came from an ID.
  final Workout? workout;

  bool get isRest => kind == WorkoutKind.rest;
}

String formatKm(double km) => km.toStringAsFixed(1);

String formatDuration(int min) {
  if (min < 60) return '$min mnt';
  final h = min ~/ 60;
  final m = min % 60;
  return m == 0 ? '$h jam' : '$h j $m mnt';
}

class WorkoutCardView extends StatelessWidget {
  const WorkoutCardView({
    super.key,
    required this.view,
    this.highlight = false,
    this.onStart,
  });

  final WorkoutView view;
  final bool highlight;

  /// Null hides the start button.
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final day = view.day;

    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              KindChip(view.kind),
              if (highlight) ...[
                const SizedBox(width: Gap.s),
                const UpdatedTag(),
              ],
              const SizedBox(width: Gap.s),
              Expanded(
                child: Text(
                  day == null ? '' : dayLong[day],
                  textAlign: TextAlign.end,
                  style: t.labelLarge?.copyWith(color: c.muted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.m),
          if (view.isRest)
            Text('Istirahat', style: RunText.metric(40, color: c.ink))
          else
            Text.rich(
              TextSpan(
                children: [
                  if (view.approximate)
                    TextSpan(
                      text: '±',
                      style: RunText.metricUnit(28, color: c.muted),
                    ),
                  TextSpan(
                    text: formatKm(view.distanceKm),
                    style: RunText.metric(48, color: c.ink),
                  ),
                  TextSpan(
                    text: ' km',
                    style: RunText.metricUnit(24, color: c.muted),
                  ),
                ],
              ),
            ),
          if (!view.isRest) ...[
            const SizedBox(height: Gap.xs),
            Text(view.title, style: t.titleMedium),
          ],
          if (view.detail != null && view.detail!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(view.detail!, style: t.bodySmall),
          ],
          if (!view.isRest) ...[
            const SizedBox(height: Gap.m),
            Wrap(
              spacing: Gap.m,
              runSpacing: Gap.s,
              children: [
                _Metric(icon: Icons.speed_rounded, text: view.paceText),
                if (view.durationMin != null && view.durationMin! > 0)
                  _Metric(
                    icon: Icons.timer_outlined,
                    text: '±${formatDuration(view.durationMin!)}',
                  ),
              ],
            ),
            const SizedBox(height: Gap.m),
            EffortBar(effort: view.effort, color: view.kind.color),
          ],
          if (onStart != null && !view.isRest) ...[
            const SizedBox(height: Gap.m),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Mulai latihan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: c.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, style: RunText.metricUnit(20, color: c.ink)),
        ),
      ],
    );
  }
}

/// Effort 1–5 as segments plus a word, so it never relies on colour alone.
class EffortBar extends StatelessWidget {
  const EffortBar({super.key, required this.effort, required this.color});

  final int effort;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final e = effort.clamp(1, 5);
    return Semantics(
      label: 'Effort $e dari 5, ${effortLabel(e)}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < 5; i++) ...[
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: i < e ? color : c.surfaceRaised,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            if (i < 4) const SizedBox(width: 4),
          ],
          const SizedBox(width: Gap.s + 4),
          Text(
            effortLabel(e),
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}

/// One day in the week strip.
class DayEntry {
  const DayEntry({
    required this.day,
    required this.kind,
    required this.distanceKm,
  });

  final int day;
  final WorkoutKind kind;
  final double distanceKm;
}

class WeekPlanView extends StatelessWidget {
  const WeekPlanView({
    super.key,
    required this.days,
    this.title = 'Minggu ini',
    this.highlight = false,
    this.onTapDay,
  });

  final List<DayEntry> days;
  final String title;
  final bool highlight;
  final ValueChanged<int>? onTapDay;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final byDay = {for (final d in days) d.day: d};
    final total = days.fold<double>(0, (s, d) => s + d.distanceKm);
    final today = todayIndex();

    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: Gap.m,
            runSpacing: Gap.xs,
            children: [
              Text(title, style: t.titleMedium),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatKm(total),
                      style: RunText.metric(32, color: c.ink),
                    ),
                    TextSpan(
                      text: ' km / minggu',
                      style: RunText.metricUnit(18, color: c.muted),
                    ),
                  ],
                ),
              ),
              if (highlight) const UpdatedTag(),
            ],
          ),
          const SizedBox(height: Gap.m),
          LayoutBuilder(
            builder: (context, box) {
              const minPill = 72.0;
              final fits = box.maxWidth >= minPill * 7 + 6 * 6;
              final pills = [
                for (var i = 0; i < 7; i++)
                  _DayPill(
                    day: i,
                    entry: byDay[i],
                    isToday: i == today,
                    onTap: onTapDay == null ? null : () => onTapDay!(i),
                  ),
              ];
              if (fits) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 7; i++) ...[
                        Expanded(child: pills[i]),
                        if (i < 6) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                );
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 7; i++) ...[
                        SizedBox(width: minPill, child: pills[i]),
                        if (i < 6) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.entry,
    required this.isToday,
    this.onTap,
  });

  final int day;
  final DayEntry? entry;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final kind = entry?.kind ?? WorkoutKind.rest;
    final km = entry?.distanceKm ?? 0;
    final isRest = kind == WorkoutKind.rest || km == 0;
    final label = isRest
        ? 'Rest'
        : '${km.toStringAsFixed(km % 1 == 0 ? 0 : 1)} km';

    return Semantics(
      button: onTap != null,
      label:
          '${dayLong[day]}, ${kind.label}, $label${isToday ? ', hari ini' : ''}',
      excludeSemantics: true,
      child: Material(
        color: c.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isToday
              ? BorderSide(color: c.accent, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          mouseCursor: onTap == null ? null : SystemMouseCursors.click,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dayShort[day],
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: isToday ? c.accent : c.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 6,
                  width: 28,
                  decoration: BoxDecoration(
                    color: kind.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: RunText.metricUnit(18, color: c.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  kind.label,
                  textAlign: TextAlign.center,
                  style: RunText.label(color: c.muted).copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
