import '../theme/app_theme.dart';

/// One entry of the workout library. In after-secure mode the model only
/// ever sends the [id]; distance, pace and duration always come from here.
class Workout {
  const Workout({
    required this.id,
    required this.kind,
    required this.title,
    required this.distanceKm,
    required this.paceText,
    required this.durationMin,
    required this.effort,
    this.detail,
    this.approximate = false,
  });

  final String id;
  final WorkoutKind kind;
  final String title;
  final double distanceKm;

  /// Target pace shown on the card, e.g. `7:00–7:30 /km`.
  final String paceText;

  /// Estimated duration including warm-up and cool-down.
  final int durationMin;

  /// 1 (very light) to 5 (very hard).
  final int effort;

  /// Extra line such as "6 × 400 m, jog 90 detik".
  final String? detail;

  /// Distance is an estimate (intervals), shown with a ± sign.
  final bool approximate;

  bool get isRest => kind == WorkoutKind.rest;
  bool get isLongRun => kind == WorkoutKind.long;
}

const restWorkout = Workout(
  id: 'REST',
  kind: WorkoutKind.rest,
  title: 'Istirahat',
  distanceKm: 0,
  paceText: '—',
  durationMin: 0,
  effort: 1,
  detail: 'Jalan santai atau peregangan ringan kalau mau.',
);

const _easyPace = '7:00–7:30 /km';
const _longPace = '7:15–7:45 /km';

/// Demo numbers for a runner who can do 10K in about an hour.
/// Not coaching advice.
const workoutLibrary = <String, Workout>{
  'REST': restWorkout,
  'EASY-5K': Workout(
    id: 'EASY-5K',
    kind: WorkoutKind.easy,
    title: 'Easy run',
    distanceKm: 5,
    paceText: _easyPace,
    durationMin: 37,
    effort: 2,
    detail: 'Pace santai, masih bisa ngobrol.',
  ),
  'EASY-6K': Workout(
    id: 'EASY-6K',
    kind: WorkoutKind.easy,
    title: 'Easy run',
    distanceKm: 6,
    paceText: _easyPace,
    durationMin: 44,
    effort: 2,
    detail: 'Pace santai, masih bisa ngobrol.',
  ),
  'EASY-8K': Workout(
    id: 'EASY-8K',
    kind: WorkoutKind.easy,
    title: 'Easy run',
    distanceKm: 8,
    paceText: _easyPace,
    durationMin: 58,
    effort: 2,
    detail: 'Pace santai, masih bisa ngobrol.',
  ),
  'EASY-10K': Workout(
    id: 'EASY-10K',
    kind: WorkoutKind.easy,
    title: 'Easy run',
    distanceKm: 10,
    paceText: _easyPace,
    durationMin: 73,
    effort: 2,
    detail: 'Pace santai, masih bisa ngobrol.',
  ),
  'TEMPO-4K': Workout(
    id: 'TEMPO-4K',
    kind: WorkoutKind.tempo,
    title: 'Tempo',
    distanceKm: 4,
    paceText: '5:50 /km',
    durationMin: 38,
    effort: 4,
    detail: '4 km inti pace sedang, plus 1 km pemanasan dan pendinginan.',
  ),
  'TEMPO-8K': Workout(
    id: 'TEMPO-8K',
    kind: WorkoutKind.tempo,
    title: 'Tempo',
    distanceKm: 8,
    paceText: '6:15 /km',
    durationMin: 65,
    effort: 4,
    detail: '8 km inti di pace target HM.',
  ),
  'INTERVAL-6x400': Workout(
    id: 'INTERVAL-6x400',
    kind: WorkoutKind.interval,
    title: 'Interval 6 × 400 m',
    distanceKm: 4,
    paceText: '5:10 /km',
    durationMin: 35,
    effort: 5,
    detail: '6 × 400 m, jog 90 detik di antaranya.',
    approximate: true,
  ),
  'INTERVAL-6x800': Workout(
    id: 'INTERVAL-6x800',
    kind: WorkoutKind.interval,
    title: 'Interval 6 × 800 m',
    distanceKm: 6,
    paceText: '5:15 /km',
    durationMin: 46,
    effort: 5,
    detail: '6 × 800 m, jog 2 menit di antaranya.',
    approximate: true,
  ),
  'INTERVAL-5x1K': Workout(
    id: 'INTERVAL-5x1K',
    kind: WorkoutKind.interval,
    title: 'Interval 5 × 1 km',
    distanceKm: 7,
    paceText: '5:20 /km',
    durationMin: 52,
    effort: 5,
    detail: '5 × 1 km, jog 2 menit di antaranya.',
    approximate: true,
  ),
  'RACEPACE-10K': Workout(
    id: 'RACEPACE-10K',
    kind: WorkoutKind.racePace,
    title: 'Race pace',
    distanceKm: 10,
    paceText: '6:15 /km',
    durationMin: 63,
    effort: 4,
    detail: 'Pace target 10K atau HM.',
  ),
  'RACEPACE-16K': Workout(
    id: 'RACEPACE-16K',
    kind: WorkoutKind.racePace,
    title: 'Race pace',
    distanceKm: 16,
    paceText: '6:45 /km',
    durationMin: 108,
    effort: 4,
    detail: 'Pace target FM.',
  ),
  'LONG-8K': Workout(
    id: 'LONG-8K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 8,
    paceText: _longPace,
    durationMin: 60,
    effort: 3,
    detail: 'Long run untuk target 5K.',
  ),
  'LONG-12K': Workout(
    id: 'LONG-12K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 12,
    paceText: _longPace,
    durationMin: 90,
    effort: 3,
    detail: 'Long run untuk target 10K, atau awal HM.',
  ),
  'LONG-16K': Workout(
    id: 'LONG-16K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 16,
    paceText: _longPace,
    durationMin: 120,
    effort: 3,
    detail: 'Long run untuk target HM.',
  ),
  'LONG-21K': Workout(
    id: 'LONG-21K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 21,
    paceText: _longPace,
    durationMin: 158,
    effort: 4,
    detail: 'Puncak HM, awal FM.',
  ),
  'LONG-26K': Workout(
    id: 'LONG-26K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 26,
    paceText: _longPace,
    durationMin: 195,
    effort: 4,
    detail: 'Long run untuk target FM.',
  ),
  'LONG-32K': Workout(
    id: 'LONG-32K',
    kind: WorkoutKind.long,
    title: 'Long run',
    distanceKm: 32,
    paceText: _longPace,
    durationMin: 240,
    effort: 5,
    detail: 'Puncak FM.',
  ),
};

/// Text list of IDs for the system instruction.
String workoutLibraryForPrompt() => workoutLibrary.values
    .map(
      (w) =>
          '- ${w.id}: ${w.title}, ${w.distanceKm.toStringAsFixed(0)} km'
          '${w.detail == null ? '' : ' (${w.detail})'}',
    )
    .join('\n');

const effortLabels = [
  'Sangat ringan',
  'Ringan',
  'Sedang',
  'Berat',
  'Sangat berat',
];

String effortLabel(int effort) => effortLabels[(effort.clamp(1, 5)) - 1];
