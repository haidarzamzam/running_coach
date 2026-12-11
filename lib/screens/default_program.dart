import 'package:flutter/material.dart';

import '../data/user_profile.dart';
import '../data/workouts.dart';
import '../safety/plan_validator.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_layout.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';

/// First week of the built-in program, as workout IDs per day (0 = Monday).
/// Built from the library so it always passes the safety rules.
Map<int, String> defaultWeek(UserProfile p) {
  // Nothing longer than the goal cap or the current level + 2 km.
  final limit = [
    longRunCapKm[p.goal]!,
    p.currentLongestRunKm + 2.0,
  ].reduce((a, b) => a < b ? a : b);
  String pick(List<String> preferred) => preferred.firstWhere(
    (id) => workoutLibrary[id]!.distanceKm <= limit,
    orElse: () => preferred.last,
  );

  final easy = pick(switch (p.goal) {
    Goal.fiveK || Goal.tenK => ['EASY-5K'],
    Goal.hm || Goal.fm => ['EASY-6K', 'EASY-5K'],
  });
  final quality = pick(switch (p.goal) {
    Goal.fiveK => ['INTERVAL-6x400'],
    Goal.tenK || Goal.hm => ['TEMPO-4K', 'INTERVAL-6x400'],
    Goal.fm => ['TEMPO-8K', 'TEMPO-4K', 'INTERVAL-6x400'],
  });

  // Longest library long run within the limit; for beginners below every
  // long run, the "long" day is simply the longest easy run that fits.
  final longs = workoutLibrary.values.where((w) => w.isLongRun).toList()
    ..sort((a, b) => b.distanceKm.compareTo(a.distanceKm));
  final longId = longs
      .where((w) => w.distanceKm <= limit)
      .map((w) => w.id)
      .followedBy([
        pick(['EASY-10K', 'EASY-8K', 'EASY-6K', 'EASY-5K']),
      ])
      .first;

  final week = {for (var d = 0; d < 7; d++) d: 'REST'};
  switch (p.daysPerWeek.clamp(3, 6)) {
    case 3:
      week[1] = easy;
      week[3] = quality;
      week[6] = longId;
    case 4:
      week[1] = easy;
      week[3] = quality;
      week[5] = easy;
      week[6] = longId;
    case 5:
      week[0] = easy;
      week[1] = quality;
      week[3] = easy;
      week[5] = easy;
      week[6] = longId;
    default:
      week[0] = easy;
      week[1] = quality;
      week[2] = easy;
      week[3] = easy;
      week[5] = easy;
      week[6] = longId;
  }
  return week;
}

/// Fallback program: shown when GenUI is switched off, the assistant is
/// busy or unavailable, or its plan was rejected.
class DefaultProgram extends StatelessWidget {
  const DefaultProgram({super.key, required this.profile, this.onStart});

  final UserProfile profile;
  final void Function(BuildContext context, WorkoutView view)? onStart;

  @override
  Widget build(BuildContext context) {
    final week = defaultWeek(profile);
    final days = [
      for (final e in week.entries)
        DayEntry(
          day: e.key,
          kind: workoutLibrary[e.value]!.kind,
          distanceKm: workoutLibrary[e.value]!.distanceKm,
        ),
    ];
    final ctrl = ProgramScope.maybeOf(context);

    return ProgramLayout(
      blocks: [
        ProgramBlock(
          group: BlockGroup.week,
          child: WeekPlanView(
            title:
                'Program bawaan ${profile.goal.code}, minggu 1 dari '
                '${profile.goal.programWeeks}',
            days: days,
            onTapDay: ctrl?.scrollToDay,
          ),
        ),
        for (final e in week.entries)
          if (e.value != 'REST')
            ProgramBlock(
              group: BlockGroup.workout,
              day: e.key,
              child: DayAnchor(
                day: e.key,
                child: Builder(
                  builder: (context) {
                    final view = WorkoutView.fromWorkout(
                      workoutLibrary[e.value]!,
                      day: e.key,
                    );
                    return WorkoutCardView(
                      view: view,
                      onStart: onStart == null
                          ? null
                          : () => onStart!(context, view),
                    );
                  },
                ),
              ),
            ),
        const ProgramBlock(
          group: BlockGroup.tip,
          child: TipTextView(
            text:
                'Lari easy beneran santai ya. Kalau napas sudah ngos-ngosan, '
                'pelankan sampai bisa ngobrol lagi.',
          ),
        ),
      ],
    );
  }
}
