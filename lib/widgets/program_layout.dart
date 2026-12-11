import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'content_widgets.dart';
import 'program_scope.dart';
import 'workout_widgets.dart';

/// Which section of the program a block belongs to.
enum BlockGroup { week, workout, route, race, tip, other }

/// One block of the program area.
class ProgramBlock {
  const ProgramBlock({
    required this.child,
    this.group = BlockGroup.other,
    this.day,
    this.isRest = false,
    this.isPending = false,
  });

  final Widget child;
  final BlockGroup group;

  /// 0..6, Monday first, when known (workouts).
  final int? day;
  final bool isRest;

  /// A placeholder for a component that has not streamed in yet.
  final bool isPending;
}

/// Lays the program out in titled sections, in the order the blocks first
/// appear. Workouts become one featured card for the next run plus a list
/// of the other days; routes and races are grouped into one list card each.
class ProgramLayout extends StatelessWidget {
  const ProgramLayout({super.key, required this.blocks});

  final List<ProgramBlock> blocks;

  /// The next workout from today, else the first of the week.
  static ProgramBlock? pickFeatured(List<ProgramBlock> workouts) {
    final runs = workouts.where((b) => !b.isRest).toList();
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
    final ready = blocks.where((b) => !b.isPending).toList();
    final pending = blocks.where((b) => b.isPending).toList();
    final order = <BlockGroup>[];
    for (final b in ready) {
      if (b.group == BlockGroup.other || !order.contains(b.group)) {
        order.add(b.group);
      }
    }

    List<ProgramBlock> of(BlockGroup g) =>
        ready.where((b) => b.group == g).toList();

    final sections = <Widget>[];
    var otherIndex = 0;
    final others = of(BlockGroup.other);
    for (final g in order) {
      switch (g) {
        case BlockGroup.week:
          sections.addAll(of(g).map((b) => b.child));
        case BlockGroup.workout:
          sections.addAll(_workoutSections(of(g)));
        case BlockGroup.route:
          sections.add(
            ProgramSection(title: 'Rute komunitas', child: _ListCard(of(g))),
          );
        case BlockGroup.race:
          sections.add(
            ProgramSection(title: 'Event lari', child: _ListCard(of(g))),
          );
        case BlockGroup.tip:
          sections.add(
            ProgramSection(
              title: 'Catatan pelatih',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Gap.s,
                children: [for (final b in of(g)) b.child],
              ),
            ),
          );
        case BlockGroup.other:
          sections.add(others[otherIndex++].child);
      }
    }
    sections.addAll(pending.map((b) => b.child));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Gap.l,
      children: sections,
    );
  }

  List<Widget> _workoutSections(List<ProgramBlock> workouts) {
    final featured = pickFeatured(workouts);
    final rest = workouts.where((b) => !identical(b, featured)).toList()
      ..sort((a, b) => (a.day ?? 7).compareTo(b.day ?? 7));
    return [
      if (featured != null)
        ProgramSection(
          title: 'Latihan berikutnya',
          child: WorkoutStyleScope(
            style: WorkoutStyle.featured,
            child: featured.child,
          ),
        ),
      if (rest.isNotEmpty)
        ProgramSection(
          title: featured == null ? 'Latihan minggu ini' : 'Hari lain',
          child: RunCard(
            padding: EdgeInsets.zero,
            clip: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < rest.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  WorkoutStyleScope(
                    style: WorkoutStyle.row,
                    child: rest[i].child,
                  ),
                ],
              ],
            ),
          ),
        ),
    ];
  }
}

/// A heading and its content. Space under the heading is smaller than the
/// space between sections, so each title reads with its own block.
class ProgramSection extends StatelessWidget {
  const ProgramSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        const SizedBox(height: Gap.s),
        child,
      ],
    );
  }
}

/// Several routes or races in one card, separated by hairlines.
class _ListCard extends StatelessWidget {
  const _ListCard(this.items);

  final List<ProgramBlock> items;

  @override
  Widget build(BuildContext context) {
    return RunCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: InListScope(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              items[i].child,
            ],
          ],
        ),
      ),
    );
  }
}
