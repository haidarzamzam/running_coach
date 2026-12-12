import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:running_coach/genui/catalog_after.dart';
import 'package:running_coach/theme/app_theme.dart';
import 'package:running_coach/widgets/content_widgets.dart';
import 'package:running_coach/widgets/program_snapshot.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final snapshot = ProgramSnapshot(
    catalog: buildAfterCatalog(),
    components: const [
      {
        'id': 'root',
        'component': 'Program',
        'children': ['week', 'card-sel', 'tip'],
      },
      {
        'id': 'week',
        'component': 'WeekPlan',
        'goal': 'HM',
        'weekNumber': 1,
        'weeksToRace': 16,
        'days': [
          {'day': 'selasa', 'workoutId': 'EASY-6K'},
          {'day': 'minggu', 'workoutId': 'LONG-12K'},
        ],
      },
      {
        'id': 'card-sel',
        'component': 'WorkoutCard',
        'workoutId': 'EASY-6K',
        'day': 'selasa',
      },
      {'id': 'tip', 'component': 'TipText', 'text': 'Lari santai saja.'},
    ],
    changed: const {'card-sel'},
  );

  testWidgets('an ID the model never filled in leaves no skeleton', (
    tester,
  ) async {
    final withGap = ProgramSnapshot(
      catalog: buildAfterCatalog(),
      components: const [
        {
          'id': 'root',
          'component': 'Program',
          'children': ['tip', 'never-sent'],
        },
        {'id': 'tip', 'component': 'TipText', 'text': 'Lari santai saja.'},
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProgramSnapshotView(snapshot: withGap),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Lari santai saja.'), findsOneWidget);
    expect(find.byType(SkeletonCard), findsNothing);
  });

  test('summary counts what the version holds', () {
    expect(snapshot.summary, '1 latihan · 1 catatan · 1 diperbarui');
  });

  testWidgets('a stored version renders on its own surface', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProgramSnapshotView(snapshot: snapshot),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Lari santai saja.'), findsOneWidget);
    expect(find.text('Diperbarui'), findsWidgets);
  });
}
