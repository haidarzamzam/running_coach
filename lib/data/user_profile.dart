import 'package:shared_preferences/shared_preferences.dart';

/// Race goal the plan is built for.
enum Goal {
  fiveK('5K', '5K', 5.0, 8),
  tenK('10K', '10K', 10.0, 10),
  hm('HM', 'Half marathon', 21.1, 16),
  fm('FM', 'Full marathon', 42.2, 18);

  const Goal(this.code, this.label, this.distanceKm, this.programWeeks);

  /// Short code used in prompts and chips, e.g. `HM`.
  final String code;
  final String label;
  final double distanceKm;

  /// Length of the built-in program for this goal.
  final int programWeeks;

  static Goal fromCode(String? code) =>
      Goal.values.firstWhere((g) => g.code == code, orElse: () => Goal.hm);
}

/// What the assistant needs before it can build a plan.
class UserProfile {
  const UserProfile({
    required this.goal,
    required this.currentLongestRunKm,
    required this.daysPerWeek,
  });

  /// Demo defaults: HM, 10 km, 4 days.
  static const demoDefault = UserProfile(
    goal: Goal.hm,
    currentLongestRunKm: 10,
    daysPerWeek: 4,
  );

  final Goal goal;

  /// Longest run in the last 4 weeks.
  final int currentLongestRunKm;

  /// 3 to 6.
  final int daysPerWeek;

  String get chipLabel => '${goal.code} · ${goal.programWeeks} minggu';

  UserProfile copyWith({
    Goal? goal,
    int? currentLongestRunKm,
    int? daysPerWeek,
  }) {
    return UserProfile(
      goal: goal ?? this.goal,
      currentLongestRunKm: currentLongestRunKm ?? this.currentLongestRunKm,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
    );
  }

  /// Context line given to the model with every request.
  String toPromptContext() =>
      'Profil user: target ${goal.label} (${goal.code}, '
      '${goal.distanceKm.toStringAsFixed(1)} km), '
      'lari terjauh 4 minggu terakhir $currentLongestRunKm km, '
      'latihan $daysPerWeek hari per minggu.';
}

/// Persists the profile locally so onboarding only runs once.
class ProfileStore {
  static const _kGoal = 'profile.goal';
  static const _kLongest = 'profile.longestKm';
  static const _kDays = 'profile.daysPerWeek';

  static Future<UserProfile?> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_kGoal)) return null;
    return UserProfile(
      goal: Goal.fromCode(prefs.getString(_kGoal)),
      currentLongestRunKm:
          prefs.getInt(_kLongest) ??
          UserProfile.demoDefault.currentLongestRunKm,
      daysPerWeek: prefs.getInt(_kDays) ?? UserProfile.demoDefault.daysPerWeek,
    );
  }

  static Future<void> save(UserProfile p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGoal, p.goal.code);
    await prefs.setInt(_kLongest, p.currentLongestRunKm);
    await prefs.setInt(_kDays, p.daysPerWeek);
  }
}
