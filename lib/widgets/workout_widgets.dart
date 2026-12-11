import 'package:flutter/material.dart';

import '../data/workouts.dart';
import '../theme/app_theme.dart';
import 'program_scope.dart';

/// Small coloured tag with the workout kind label.
class KindChip extends StatelessWidget {
  const KindChip(this.kind, {super.key});

  final WorkoutKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: kind.pastel,
        borderRadius: BorderRadius.circular(Radii.tag),
        border: Border.all(color: GdgColors.black),
      ),
      child: Text(
        kind.label,
        style: RunText.label(color: kind.onColor).copyWith(fontSize: 11),
      ),
    );
  }
}

/// Card surface: white on the off-white page, a black outline, no shadow.
class RunCard extends StatefulWidget {
  const RunCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.padding = const EdgeInsets.all(Gap.l - 4),
    this.clip = false,
  });

  final Widget child;
  final bool highlight;
  final EdgeInsets padding;

  /// Clip children to the rounded corners (lists with row highlights).
  final bool clip;

  @override
  State<RunCard> createState() => _RunCardState();
}

class _RunCardState extends State<RunCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final border = widget.highlight
        ? c.accent
        : _hover
        ? c.accent.withValues(alpha: 0.6)
        : c.stroke;
    final radius = BorderRadius.circular(Radii.card);
    Widget child = Padding(padding: widget.padding, child: widget.child);
    if (widget.clip) {
      child = ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card - strokeWidth),
        child: child,
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: radius,
          border: Border.all(color: border, width: strokeWidth),
        ),
        child: child,
      ),
    );
  }
}

/// Small "Diperbarui" tag for components replaced by a partial update.
class UpdatedTag extends StatelessWidget {
  const UpdatedTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: GdgColors.pastelBlue,
        borderRadius: BorderRadius.circular(Radii.tag),
        border: Border.all(color: GdgColors.black),
      ),
      child: Text(
        'Diperbarui',
        style: RunText.caption(color: GdgColors.black).copyWith(fontSize: 11.5),
      ),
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

/// Big number with a smaller unit: "12.0 km".
class MetricValue extends StatelessWidget {
  const MetricValue(
    this.value, {
    super.key,
    this.unit = 'km',
    this.size = 32,
    this.prefix,
  });

  final String value;
  final String unit;
  final double size;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Text.rich(
      TextSpan(
        children: [
          if (prefix != null)
            TextSpan(
              text: prefix,
              style: RunText.metricUnit(size * 0.5, color: c.muted),
            ),
          TextSpan(
            text: value,
            style: RunText.metric(size, color: c.ink),
          ),
          TextSpan(
            text: ' $unit',
            style: RunText.metricUnit(size * 0.45, color: c.muted),
          ),
        ],
      ),
    );
  }
}

/// How a workout card is drawn. The program layout makes the next workout
/// [featured] and every other one a [row] in the week list.
enum WorkoutStyle { featured, row }

class WorkoutStyleScope extends InheritedWidget {
  const WorkoutStyleScope({
    super.key,
    required this.style,
    required super.child,
  });

  final WorkoutStyle style;

  static WorkoutStyle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutStyleScope>()?.style;

  @override
  bool updateShouldNotify(WorkoutStyleScope old) => old.style != style;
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
    if (WorkoutStyleScope.maybeOf(context) == WorkoutStyle.row) {
      return _WorkoutRow(view: view, highlight: highlight, onStart: onStart);
    }
    return _FeaturedWorkout(view: view, highlight: highlight, onStart: onStart);
  }
}

String _dayName(int? day) {
  if (day == null) return '';
  return day == todayIndex() ? 'Hari ini' : dayLong[day];
}

/// The one big card on the screen: the next workout to run.
class _FeaturedWorkout extends StatelessWidget {
  const _FeaturedWorkout({
    required this.view,
    required this.highlight,
    required this.onStart,
  });

  final WorkoutView view;
  final bool highlight;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final v = view;

    final head = Row(
      children: [
        KindChip(v.kind),
        if (highlight) ...[const SizedBox(width: Gap.s), const UpdatedTag()],
        const Spacer(),
        Text(_dayName(v.day), style: t.labelLarge?.copyWith(color: c.muted)),
      ],
    );

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (v.isRest)
          Text('Istirahat', style: RunText.metric(44, color: c.ink))
        else
          MetricValue(
            formatKm(v.distanceKm),
            size: 56,
            prefix: v.approximate ? '±' : null,
          ),
        if (!v.isRest) ...[
          const SizedBox(height: Gap.s),
          Text(v.title, style: t.titleMedium),
        ],
        if (v.detail != null && v.detail!.isNotEmpty) ...[
          const SizedBox(height: Gap.xs),
          Text(v.detail!, style: t.bodyMedium?.copyWith(color: c.muted)),
        ],
      ],
    );

    final side = v.isRest
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Targets(view: v),
              const SizedBox(height: Gap.m),
              EffortBar(effort: v.effort, color: v.kind.color),
              if (onStart != null) ...[
                const SizedBox(height: Gap.l - 4),
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Mulai latihan'),
                ),
              ],
            ],
          );

    return RunCard(
      highlight: highlight,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final wide = side != null && box.maxWidth / scale >= 520;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              head,
              const SizedBox(height: Gap.m),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: main),
                    const SizedBox(width: Gap.l),
                    SizedBox(width: 240, child: side),
                  ],
                )
              else ...[
                main,
                if (side != null) ...[const SizedBox(height: Gap.l - 4), side],
              ],
            ],
          );
        },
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
    final hasDuration = view.durationMin != null && view.durationMin! > 0;
    return Wrap(
      spacing: Gap.l,
      runSpacing: Gap.s,
      children: [
        _Metric(label: 'Pace', text: view.paceText),
        if (hasDuration)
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
    // One fixed column for "Sen".."Min" so every title starts on one line.
    final dayWidth = MediaQuery.textScalerOf(context).scale(44);

    final subtitle = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: v.kind.label,
            style: RunText.label(color: c.muted).copyWith(fontSize: 11),
          ),
          if (!v.isRest)
            TextSpan(
              text: '  ·  ${v.paceText}',
              style: RunText.caption(color: c.muted),
            ),
        ],
      ),
    );

    final summary = Row(
      children: [
        Container(
          width: 3,
          height: 36,
          decoration: BoxDecoration(
            color: v.kind.color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: Gap.s + 4),
        SizedBox(
          width: dayWidth,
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
              Row(
                children: [
                  Flexible(
                    child: Text(
                      v.isRest ? 'Istirahat' : v.title,
                      style: t.titleSmall,
                      maxLines: _open ? null : 1,
                      overflow: _open ? null : TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.highlight) ...[
                    const SizedBox(width: Gap.s),
                    const UpdatedTag(),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              subtitle,
            ],
          ),
        ),
        const SizedBox(width: Gap.s),
        Expanded(
          child: v.isRest
              ? const SizedBox.shrink()
              : Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: MetricValue(formatKmShort(v.distanceKm), size: 24),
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

    final details = Padding(
      padding: EdgeInsets.only(
        left: 3 + Gap.s + 4 + dayWidth,
        top: Gap.m,
        bottom: Gap.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (v.detail != null && v.detail!.isNotEmpty) ...[
            Text(v.detail!, style: t.bodyMedium?.copyWith(color: c.muted)),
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
    );

    return Material(
      color: widget.highlight
          ? c.accent.withValues(alpha: 0.05)
          : Colors.transparent,
      child: InkWell(
        onTap: v.isRest ? null : () => setState(() => _open = !_open),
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
              children: [summary, if (_open && !v.isRest) details],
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
/// colour by kind, the distance sitting right on top of its bar.
class WeekPlanView extends StatelessWidget {
  const WeekPlanView({
    super.key,
    required this.days,
    this.title = 'Minggu ini',
    this.highlight = false,
    this.onTapDay,
  });

  final List<DayEntry> days;

  /// Plan name from the model or the built-in program.
  final String title;
  final bool highlight;
  final ValueChanged<int>? onTapDay;

  static const _barArea = 88.0;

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

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: t.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${weekRangeLabel(DateTime.now())} · $runs kali lari',
                style: RunText.caption(color: c.muted),
              ),
              if (highlight) ...[
                const SizedBox(height: Gap.xs),
                const UpdatedTag(),
              ],
            ],
          ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: Align(
            alignment: Alignment.topRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topRight,
              child: MetricValue(formatKm(total), size: 32),
            ),
          ),
        ),
      ],
    );

    return RunCard(
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: Gap.l),
          LayoutBuilder(
            builder: (context, box) {
              const minCol = 40.0;
              final fits = box.maxWidth >= minCol * 7;
              final row = Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    if (fits)
                      Expanded(child: _bar(i, byDay, maxKm, today))
                    else
                      SizedBox(
                        width: minCol + 8,
                        child: _bar(i, byDay, maxKm, today),
                      ),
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

  Widget _bar(int i, Map<int, DayEntry> byDay, double maxKm, int today) =>
      _DayBar(
        day: i,
        entry: byDay[i],
        maxKm: maxKm,
        area: _barArea,
        isToday: i == today,
        onTap: onTapDay == null ? null : () => onTapDay!(i),
      );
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
    final h = isRest || maxKm <= 0 ? 4.0 : 10 + (area - 10) * (km / maxKm);
    final kmLabel = formatKmShort(km);

    return Semantics(
      button: onTap != null,
      label:
          '${dayLong[day]}, '
          '${isRest ? 'istirahat' : '${kind.label}, $kmLabel km'}'
          '${isToday ? ', hari ini' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.tag + 2),
        mouseCursor: onTap == null ? null : SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The label rides on top of its bar.
              SizedBox(
                height: area + 6 + MediaQuery.textScalerOf(context).scale(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isRest)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          kmLabel,
                          style: RunText.metricUnit(16, color: c.ink),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Container(
                      height: h,
                      constraints: const BoxConstraints(maxWidth: 32),
                      decoration: BoxDecoration(
                        color: isRest ? c.outline : kind.color,
                        borderRadius: BorderRadius.circular(Radii.tag),
                      ),
                    ),
                  ],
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
