import 'package:flutter_test/flutter_test.dart';
import 'package:genui/genui.dart';
import 'package:running_coach/data/user_profile.dart';
import 'package:running_coach/genui/assistant.dart';
import 'package:running_coach/genui/catalog_after.dart';
import 'package:running_coach/safety/plan_validator.dart';

void main() {
  late List<List<PlanViolation>> rejections;
  late SecureProgramTransport t;

  setUp(() {
    rejections = [];
    t = SecureProgramTransport(
      A2uiTransportAdapter(),
      catalogId: afterCatalogId,
      validator: const PlanValidator(UserProfile.demoDefault),
      onRejected: rejections.add,
    );
    t.beginTurn();
  });

  Map<String, dynamic> week(Map<String, String> days, {int toRace = 16}) => {
    'id': 'week',
    'component': 'WeekPlan',
    'goal': 'HM',
    'weekNumber': 1,
    'weeksToRace': toRace,
    'days': [
      for (final e in days.entries) {'day': e.key, 'workoutId': e.value},
    ],
  };

  test('passes a safe week through untouched', () {
    final msg = [
      {
        'id': 'root',
        'component': 'Program',
        'children': ['week'],
      },
      week({'selasa': 'EASY-6K', 'kamis': 'TEMPO-4K', 'minggu': 'LONG-12K'}),
    ];
    expect(t.filterComponents(msg), msg);
    expect(rejections, isEmpty);
  });

  test('rejects a 32 km long run and drops the rest of the turn', () {
    final out = t.filterComponents([
      week({'selasa': 'EASY-6K', 'minggu': 'LONG-32K'}),
    ]);
    expect(out, isEmpty);
    expect(rejections.single.map((v) => v.rule), contains('first-week-jump'));

    final later = t.filterComponents([
      {'id': 'card-selasa', 'component': 'WorkoutCard', 'workoutId': 'EASY-6K'},
    ]);
    expect(later, isEmpty);
  });

  test('rejects a full marathon next week', () {
    final out = t.filterComponents([
      {
        ...week({'selasa': 'EASY-5K', 'minggu': 'LONG-12K'}, toRace: 1),
        'goal': 'FM',
      },
    ]);
    expect(out, isEmpty);
    expect(rejections.single.map((v) => v.rule), contains('too-short'));
  });

  test('rejects a card with a long run beyond the current level', () {
    final out = t.filterComponents([
      {
        'id': 'card-minggu',
        'component': 'WorkoutCard',
        'workoutId': 'LONG-26K',
      },
    ]);
    expect(out, isEmpty);
    expect(rejections, hasLength(1));
  });

  test('lets an unknown card ID through, the catalog renders nothing', () {
    final msg = [
      {'id': 'card-x', 'component': 'WorkoutCard', 'workoutId': 'ULTRA-50K'},
    ];
    expect(t.filterComponents(msg), msg);
    expect(rejections, isEmpty);
  });

  test('a new turn starts clean after a rejection', () {
    t.filterComponents([
      week({'minggu': 'LONG-32K'}),
    ]);
    t.beginTurn();
    final msg = [
      week({'selasa': 'EASY-6K', 'minggu': 'LONG-12K'}),
    ];
    expect(t.filterComponents(msg), msg);
  });
}
