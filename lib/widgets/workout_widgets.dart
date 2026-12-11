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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: kind.color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        kind.label,
        style: RunText.label(color: kind.onColor).copyWith(fontSize: 11),
      ),
    );
  }
}

/// Card surface with a hover outline on web/desktop.
class RunCard extends StatefulWidget {
  const RunCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.padding = const EdgeInsets.all(Gap.l),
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
            ? c.muted.withValues(alpha: 0.4)
            : c.outline);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: c.surface,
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
        color: c.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('Diperbarui', style: RunText.caption(color: c.accent)),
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

/// Short distance for tight spots: "6", "6.5".
String formatKmShort(double km) => km.toStringAsFixed(km % 1 == 0 ? 0 : 1);

String formatDuration(int min) {
  if (min < 60) return '$min mnt';
  final h = min ~/ 60;
  final m = min % 60;
  return m == 0 ? '$h jam' : '$h j $m mnt';
}

/// How a workout card is drawn. The program layout makes the next workout
/// [featured] and every other one a compact [row].
enum WorkoutStyle { featured, row }

class WorkoutStyleScope extends InheritedWidget {
  const WorkoutStyleScope({
    super.key,
    required this.style,
    this.isNext = false,
    required super.child,
  });

  final WorkoutStyle style;

  /// The featured card is the next workout from today.
  final bool isNext;

  static WorkoutStyleScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutStyleScope>();

  @override
  bool updateShouldNotify(WorkoutStyleScope old) =>
      old.style != style || old.isNext != isNext;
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
    final scope = WorkoutStyleScope.maybeOf(context);
    if (scope?.style == WorkoutStyle.row) {
      return _WorkoutRow(view: view, highlight: highlight, onStart: onStart);
    }
    return _FeaturedWorkout(
      view: view,
      highlight: highlight,
      onStart: onStart,
      isNext: scope?.isNext ?? false,
    );
  }
}

String _dayHeading(int? day, {required bool isNext}) {
  if (day == null) return isNext ? 'Latihan berikutnya' : '';
  final name = day == todayIndex() ? 'Hari ini' : dayLong[day];
  return isNext ? 'Latihan berikutnya · $name' : name;
}

/// The one big card on the screen: the next workout to run.
class _FeaturedWorkout extends StatelessWidget {
  const _FeaturedWorkout({
    required this.view,
    required this.highlight,
    required this.onStart,
    required this.isNext,
  });

  final WorkoutView view;
  final bool highlight;
  final VoidCallback? onStart;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final heading = _dayHeading(view.day, isNext: isNext);

    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              KindChip(view.kind),
              if (heading.isNotEmpty)
                Text(heading, style: RunText.caption(color: c.muted)),
              if (highlight) const UpdatedTag(),
            ],
          ),
          const SizedBox(height: Gap.m),
          if (view.isRest)
            Text('Istirahat', style: RunText.metric(44, color: c.ink))
          else
            Text.rich(
              TextSpan(
                children: [
                  if (view.approximate)
                    TextSpan(
                      text: '±',
                      style: RunText.metricUnit(32, color: c.muted),
                    ),
                  TextSpan(
                    text: formatKm(view.distanceKm),
                    style: RunText.metric(64, color: c.ink),
                  ),
                  TextSpan(
                    text: ' km',
                    style: RunText.metricUnit(28, color: c.muted),
                  ),
                ],
              ),
            ),
          if (!view.isRest) ...[
            const SizedBox(height: Gap.s),
            Text(view.title, style: t.titleMedium),
          ],
          if (view.detail != null && view.detail!.isNotEmpty) ...[
            const SizedBox(height: Gap.xs),
            Text(view.detail!, style: t.bodyMedium?.copyWith(color: c.muted)),
          ],
          if (!view.isRest) ...[
            const SizedBox(height: Gap.m),
            _Targets(view: view),
            const SizedBox(height: Gap.m),
            EffortBar(effort: view.effort, color: view.kind.color),
          ],
          if (onStart != null && !view.isRest) ...[
            const SizedBox(height: Gap.l),
            Align(
              alignment: Alignment.centerLeft,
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

/// Pace and estimated duration.
class _Targets extends StatelessWidget {
  const _Targets({required this.view});

  final WorkoutView view;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.l,
      runSpacing: Gap.s,
      children: [
        _Metric(label: 'Pace', text: view.paceText),
        if (view.durationMin != null && view.durationMin! > 0)
          _Metric(
            label: 'Durasi',
            text: '±${formatDuration(view.durationMin!)}',
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: RunText.caption(color: c.muted)),
        const SizedBox(height: 2),
        Text(text, style: RunText.metricUnit(22, color: c.ink)),
      ],
    );
  }
}

/// One line of the week list. Tap to see the details.
class _WorkoutRow extends StatefulWidget {
  const _WorkoutRow({
    required this.view,
    required this.highlight,
    required this.onStart,
  });

  final WorkoutView view;
  final bool highlight;
  final VoidCallback? onStart;

  @override
  State<_WorkoutRow> createState() => _WorkoutRowState();
}

class _WorkoutRowState extends State<_WorkoutRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final v = widget.view;
    final day = v.day;
    final isToday = day != null && day == todayIndex();

    final summary = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 40,
          decoration: BoxDecoration(
            color: v.kind.color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: Gap.m),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 40),
          child: Padding(
            padding: const EdgeInsets.only(right: Gap.s),
            child: Text(
              day == null ? '' : dayShort[day],
              style: t.labelLarge?.copyWith(
                color: isToday ? c.accent : c.muted,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                v.isRest ? 'Istirahat' : v.title,
                style: t.titleMedium,
                maxLines: _open ? null : 1,
                overflow: _open ? null : TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: Gap.s,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  KindChip(v.kind),
                  if (!v.isRest)
                    Text(
                      v.paceText,
                      style: RunText.metricUnit(16, color: c.muted),
                    ),
                  if (widget.highlight) const UpdatedTag(),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: Gap.s),
        if (!v.isRest)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatKmShort(v.distanceKm),
                      style: RunText.metric(28, color: c.ink),
                    ),
                    TextSpan(
                      text: ' km',
                      style: RunText.metricUnit(16, color: c.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(width: Gap.xs),
        Icon(
          _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          color: c.muted,
          size: 20,
        ),
      ],
    );

    return Material(
      color: widget.highlight
          ? c.accent.withValues(alpha: 0.06)
          : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.m,
            vertical: Gap.s + 4,
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                summary,
                if (_open && !v.isRest)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 4 + Gap.m + 40,
                      top: Gap.m,
                      bottom: Gap.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (v.detail != null && v.detail!.isNotEmpty) ...[
                          Text(
                            v.detail!,
                            style: t.bodyMedium?.copyWith(color: c.muted),
                          ),
                          const SizedBox(height: Gap.m),
                        ],
                        _Targets(view: v),
                        const SizedBox(height: Gap.m),
                        EffortBar(effort: v.effort, color: v.kind.color),
                        if (widget.onStart != null) ...[
                          const SizedBox(height: Gap.m),
                          OutlinedButton.icon(
                            onPressed: widget.onStart,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Mulai latihan'),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Effort  ',
                  style: RunText.caption(color: c.muted),
                ),
                TextSpan(
                  text: effortLabel(e),
                  style: RunText.caption(color: c.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < 5; i++) ...[
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i < e ? color : c.surfaceRaised,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (i < 4) const SizedBox(width: 4),
              ],
            ],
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

/// The week as a training-load chart: one bar per day, height by distance,
/// colour by kind. The hard days and the long run stand out at a glance.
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

  static const _barArea = 96.0;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final byDay = {for (final d in days) d.day: d};
    final total = days.fold<double>(0, (s, d) => s + d.distanceKm);
    final maxKm = days.fold<double>(
      0,
      (m, d) => d.distanceKm > m ? d.distanceKm : m,
    );
    final runs = days
        .where((d) => d.kind != WorkoutKind.rest && d.distanceKm > 0)
        .length;
    final today = todayIndex();

    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: Gap.m,
            runSpacing: Gap.s,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: Gap.s,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(title, style: t.titleMedium),
                      if (highlight) const UpdatedTag(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$runs kali lari',
                    style: RunText.caption(color: c.muted),
                  ),
                ],
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatKm(total),
                      style: RunText.metric(40, color: c.ink),
                    ),
                    TextSpan(
                      text: ' km',
                      style: RunText.metricUnit(20, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.l),
          LayoutBuilder(
            builder: (context, box) {
              const minCol = 40.0;
              final fits = box.maxWidth >= minCol * 7;
              final cols = [
                for (var i = 0; i < 7; i++)
                  _DayBar(
                    day: i,
                    entry: byDay[i],
                    maxKm: maxKm,
                    area: _barArea,
                    isToday: i == today,
                    onTap: onTapDay == null ? null : () => onTapDay!(i),
                  ),
              ];
              final row = Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    fits
                        ? Expanded(child: cols[i])
                        : SizedBox(width: minCol + 8, child: cols[i]),
                ],
              );
              if (fits) return row;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: row,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.entry,
    required this.maxKm,
    required this.area,
    required this.isToday,
    this.onTap,
  });

  final int day;
  final DayEntry? entry;
  final double maxKm;
  final double area;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final kind = entry?.kind ?? WorkoutKind.rest;
    final km = entry?.distanceKm ?? 0;
    final isRest = kind == WorkoutKind.rest || km == 0;
    final h = isRest || maxKm <= 0 ? 4.0 : 12 + (area - 12) * (km / maxKm);
    final kmLabel = isRest ? '–' : formatKmShort(km);

    return Semantics(
      button: onTap != null,
      label:
          '${dayLong[day]}, ${isRest ? 'istirahat' : '${kind.label}, $kmLabel km'}'
          '${isToday ? ', hari ini' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        mouseCursor: onTap == null ? null : SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  kmLabel,
                  style: RunText.metricUnit(
                    18,
                    color: isRest ? c.muted : c.ink,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: area,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: h,
                    constraints: const BoxConstraints(maxWidth: 36),
                    decoration: BoxDecoration(
                      color: isRest ? c.outline : kind.color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Gap.s),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  dayShort[day],
                  style: t.labelLarge?.copyWith(
                    color: isToday ? c.accent : c.muted,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: isToday ? c.accent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
