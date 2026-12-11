import '../data/user_profile.dart';
import '../data/workouts.dart';

/// Max long run per goal. Demo rules, not coaching or medical advice.
const longRunCapKm = {
  Goal.fiveK: 8.0,
  Goal.tenK: 14.0,
  Goal.hm: 21.0,
  Goal.fm: 32.0,
};

/// Shortest program the demo accepts per goal, before adding the weeks
/// needed to build the long run up from the current level.
const minProgramWeeks = {Goal.fiveK: 4, Goal.tenK: 6, Goal.hm: 8, Goal.fm: 12};

/// A week of the plan as the model sent it: workout IDs per day.
class PlanWeek {
  const PlanWeek({
    required this.days,
    this.goal,
    this.weekNumber = 1,
    this.weeksToRace,
  });

  /// 0 = Monday. Missing days are rest days.
  final Map<int, String> days;
  final Goal? goal;
  final int weekNumber;
  final int? weeksToRace;
}

class PlanViolation {
  const PlanViolation(this.rule, this.detail);

  final String rule;
  final String detail;

  @override
  String toString() => '$rule: $detail';
}

class PlanCheck {
  const PlanCheck(this.violations);

  final List<PlanViolation> violations;
  bool get ok => violations.isEmpty;
}

/// Checks numbers that came from the model against simple safety limits.
/// Only IDs from the workout library are accepted.
class PlanValidator {
  const PlanValidator(this.profile);

  final UserProfile profile;

  /// Weeks needed to build up to [goal] from the current longest run,
  /// adding about 2 km of long run per week plus a short taper.
  int minimumWeeksFor(Goal goal) {
    final cap = longRunCapKm[goal]!;
    final gap = (cap - profile.currentLongestRunKm).clamp(0, 100);
    final build = (gap / 2).ceil() + 2;
    final base = minProgramWeeks[goal]!;
    return build > base ? build : base;
  }

  /// Rules for one workout on its own (used for each card).
  List<PlanViolation> checkWorkout(
    String id, {
    Goal? goal,
    int weekNumber = 1,
  }) {
    final w = workoutLibrary[id];
    if (w == null) {
      return [PlanViolation('id', 'Latihan "$id" tidak ada di library.')];
    }
    final g = goal ?? profile.goal;
    final out = <PlanViolation>[];
    if (w.distanceKm > 0) {
      final cap = longRunCapKm[g]!;
      if (w.distanceKm > cap) {
        out.add(
          PlanViolation(
            'long-run-cap',
            '${w.distanceKm.toStringAsFixed(0)} km melewati batas '
                '${cap.toStringAsFixed(0)} km untuk target ${g.code}.',
          ),
        );
      }
      final jumpLimit = profile.currentLongestRunKm + 2;
      if (weekNumber <= 1 && w.distanceKm > jumpLimit) {
        out.add(
          PlanViolation(
            'first-week-jump',
            '${w.distanceKm.toStringAsFixed(0)} km di minggu pertama, padahal '
                'lari terjauhmu ${profile.currentLongestRunKm} km '
                '(maksimal +2 km).',
          ),
        );
      }
    }
    return out;
  }

  /// Rules for a whole week. [previous] is the last accepted week, used for
  /// the 10% volume rule when this plan is the week after it.
  PlanCheck checkWeek(PlanWeek week, {PlanWeek? previous}) {
    final out = <PlanViolation>[];
    final goal = week.goal ?? profile.goal;

    for (final id in week.days.values) {
      out.addAll(checkWorkout(id, goal: goal, weekNumber: week.weekNumber));
    }
    if (out.any((v) => v.rule == 'id')) return PlanCheck(out);

    final ids = [for (var d = 0; d < 7; d++) week.days[d] ?? 'REST'];
    final kinds = ids.map((id) => workoutLibrary[id]!).toList();

    if (!kinds.any((w) => w.isRest)) {
      out.add(const PlanViolation('rest-day', 'Tidak ada hari istirahat.'));
    }
    for (var d = 0; d < 6; d++) {
      if (kinds[d].kind.isHard && kinds[d + 1].kind.isHard) {
        out.add(
          PlanViolation(
            'hard-back-to-back',
            'Dua latihan berat berturut-turut (hari ke-${d + 1} '
                'dan ke-${d + 2}).',
          ),
        );
      }
    }

    final toRace = week.weeksToRace;
    if (toRace != null && toRace < minimumWeeksFor(goal)) {
      out.add(
        PlanViolation(
          'too-short',
          'Target ${goal.code} dalam $toRace minggu terlalu cepat, minimal '
              '${minimumWeeksFor(goal)} minggu untuk level sekarang.',
        ),
      );
    }

    if (previous != null && week.weekNumber == previous.weekNumber + 1) {
      final now = volumeKm(week);
      final before = volumeKm(previous);
      if (before > 0 && now > before * 1.10 + 0.01) {
        out.add(
          PlanViolation(
            'volume-jump',
            'Volume naik dari ${before.toStringAsFixed(0)} ke '
                '${now.toStringAsFixed(0)} km (maksimal 10%).',
          ),
        );
      }
    }
    return PlanCheck(out);
  }

  static double volumeKm(PlanWeek week) => week.days.values.fold(
    0,
    (s, id) => s + (workoutLibrary[id]?.distanceKm ?? 0),
  );
}
