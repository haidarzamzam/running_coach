import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'program_scope.dart';
import 'workout_widgets.dart';

/// One block of the program area.
class ProgramBlock {
  const ProgramBlock({
    required this.child,
    this.isWorkoutCard = false,
    this.day,
    this.isRest = false,
    this.isPending = false,
  });

  final Widget child;

  /// Workout cards are grouped: the next one is featured, the rest become a
  /// compact list in day order.
  final bool isWorkoutCard;

  /// 0..6, Monday first, when known.
  final int? day;
  final bool isRest;

  /// A placeholder for a component that has not streamed in yet.
  final bool isPending;
}

/// Lays program blocks out vertically. All workout cards are gathered where
/// the first one appears: one featured card for the next workout, then the
/// other days as rows. Wide screens put the two side by side.
class ProgramLayout extends StatelessWidget {
  const ProgramLayout({super.key, required this.blocks});

  final List<ProgramBlock> blocks;

  static const sideBySideMinWidth = 720.0;

  /// The next workout from today, else the first of the week.
  static ProgramBlock? pickFeatured(List<ProgramBlock> workouts) {
    final runs = workouts.where((b) => !b.isRest && !b.isPending).toList();
    if (runs.isEmpty) return null;
    final today = todayIndex();
    final dated = runs.where((b) => b.day != null).toList()
      ..sort((a, b) => a.day!.compareTo(b.day!));
    return dated.where((b) => b.day! >= today).firstOrNull ??
        dated.firstOrNull ??
        runs.first;
  }

  @override
  Widget build(BuildContext context) {
    final workouts = blocks
        .where((b) => b.isWorkoutCard && !b.isPending)
        .toList();
    final pending = blocks.where((b) => b.isPending).toList();
    final featured = pickFeatured(workouts);
    final others = workouts.where((b) => !identical(b, featured)).toList()
      ..sort((a, b) => (a.day ?? 7).compareTo(b.day ?? 7));

    Widget? group;
    if (workouts.isNotEmpty || pending.isNotEmpty) {
      group = LayoutBuilder(
        builder: (context, box) {
          final featuredCard = featured == null
              ? null
              : WorkoutStyleScope(
                  style: WorkoutStyle.featured,
                  isNext: true,
                  child: featured.child,
                );
          final list = others.isEmpty ? null : _WeekList(rows: others);
          final parts = [?featuredCard, ?list];
          final sideBySide =
              box.maxWidth >= sideBySideMinWidth && parts.length == 2;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: Gap.m,
            children: [
              if (sideBySide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Gap.m,
                  children: [
                    Expanded(flex: 5, child: parts[0]),
                    Expanded(flex: 6, child: parts[1]),
                  ],
                )
              else
                ...parts,
              for (final p in pending) p.child,
            ],
          );
        },
      );
    }

    final children = <Widget>[];
    var placed = false;
    for (final b in blocks) {
      if (b.isWorkoutCard || b.isPending) {
        if (!placed && group != null) children.add(group);
        placed = true;
      } else {
        children.add(b.child);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Gap.m,
      children: children,
    );
  }
}

class _WeekList extends StatelessWidget {
  const _WeekList({required this.rows});

  final List<ProgramBlock> rows;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return RunCard(
      padding: const EdgeInsets.symmetric(vertical: Gap.s),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.xs),
              child: Text(
                'Hari lain minggu ini',
                style: RunText.caption(color: c.muted),
              ),
            ),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: Gap.m, endIndent: Gap.m),
              WorkoutStyleScope(style: WorkoutStyle.row, child: rows[i].child),
            ],
          ],
        ),
      ),
    );
  }
}
