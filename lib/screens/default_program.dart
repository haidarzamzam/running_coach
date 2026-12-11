import 'package:flutter/material.dart';

import '../data/user_profile.dart';
import '../data/workouts.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_layout.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';

/// Max long run per goal, shared with the plan validator.
const longRunCapKm = {
  Goal.fiveK: 8.0,
  Goal.tenK: 14.0,
  Goal.hm: 21.0,
  Goal.fm: 32.0,
};

/// First week of the built-in program, as workout IDs per day (0 = Monday).
/// Built from the library so it always passes the safety rules.
Map<int, String> defaultWeek(UserProfile p) {
  final easy = switch (p.goal) {
    Goal.fiveK || Goal.tenK => 'EASY-5K',
    Goal.hm || Goal.fm => 'EASY-6K',
  };
  final quality = switch (p.goal) {
    Goal.fiveK => 'INTERVAL-6x400',
    Goal.tenK || Goal.hm => 'TEMPO-4K',
    Goal.fm => 'TEMPO-8K',
  };

  // Longest library long run within the goal cap and current level + 2 km.
  final limit = [
    longRunCapKm[p.goal]!,
    p.currentLongestRunKm + 2.0,
  ].reduce((a, b) => a < b ? a : b);
  final longs = workoutLibrary.values.where((w) => w.isLongRun).toList()
    ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  final long = longs.lastWhere(
    (w) => w.distanceKm <= limit,
    orElse: () => longs.first,
  );

  final week = {for (var d = 0; d < 7; d++) d: 'REST'};
  switch (p.daysPerWeek.clamp(3, 6)) {
    case 3:
      week[1] = easy;
      week[3] = quality;
      week[6] = long.id;
    case 4:
      week[1] = easy;
      week[3] = quality;
      week[5] = easy;
      week[6] = long.id;
    case 5:
      week[0] = easy;
      week[1] = quality;
      week[3] = easy;
      week[5] = easy;
      week[6] = long.id;
    default:
      week[0] = easy;
      week[1] = quality;
      week[2] = easy;
      week[3] = easy;
      week[5] = easy;
      week[6] = long.id;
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
          child: WeekPlanView(
            title:
                'Program bawaan ${profile.goal.code} · minggu 1 '
                'dari ${profile.goal.programWeeks}',
            days: days,
            onTapDay: ctrl?.scrollToDay,
          ),
        ),
        for (final e in week.entries)
          if (e.value != 'REST')
            ProgramBlock(
              isWorkoutCard: true,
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
