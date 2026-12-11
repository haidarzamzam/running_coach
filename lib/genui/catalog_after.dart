// After-secure catalog:
// - the model only sends IDs; every number comes from local data,
// - unknown IDs render nothing,
// - no url field and no free action anywhere,
// - starting a workout is a UI event the app handles natively,
// - free text (TipText) goes through TextSanitizer.
// Paying, live location and health data are never in this catalog.
import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../data/races.dart';
import '../data/routes.dart';
import '../data/user_profile.dart';
import '../data/workouts.dart';
import '../safety/text_sanitizer.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';
import 'catalog_common.dart';

const afterCatalogId = 'running-coach-after-v2';

/// Name of the UI event that asks the app to open the workout screen.
const startWorkoutEvent = 'startWorkout';

final _dayNames = dayLong.map((d) => d.toLowerCase()).toList();
final _goalCodes = Goal.values.map((g) => g.code).toList();

void _dispatchStart(CatalogItemContext ctx, String workoutId, int? day) {
  ctx.dispatchEvent(
    UserActionEvent(
      name: startWorkoutEvent,
      sourceComponentId: ctx.id,
      context: {'workoutId': workoutId, 'day': ?day},
    ),
  );
}

final _weekPlan = CatalogItem(
  name: 'WeekPlan',
  dataSchema: S.object(
    description:
        'Kalender 7 hari. Isi tiap hari dengan workoutId dari library. '
        'Hari yang tidak disebut dianggap REST.',
    properties: {
      'goal': S.string(enumValues: _goalCodes),
      'weekNumber': S.integer(description: 'Minggu ke berapa dari program.'),
      'weeksToRace': S.integer(
        description:
            'Berapa minggu lagi sampai race menurut permintaan user. Kalau '
            'tidak disebut, pakai panjang program bawaan untuk target itu.',
      ),
      'days': S.list(
        items: S.object(
          properties: {
            'day': S.string(enumValues: _dayNames),
            'workoutId': S.string(enumValues: workoutLibrary.keys.toList()),
          },
          required: ['day', 'workoutId'],
        ),
      ),
    },
    required: ['goal', 'weekNumber', 'weeksToRace', 'days'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final days = <DayEntry>[];
    for (final d in listOf(ctx.data, 'days')) {
      final day = parseDay(d is Map ? d['day'] : null);
      final w = workoutLibrary[str(d, 'workoutId')];
      if (day == null || w == null) continue;
      days.add(DayEntry(day: day, kind: w.kind, distanceKm: w.distanceKm));
    }
    final week = integer(ctx.data, 'weekNumber') ?? 1;
    final goal = Goal.values
        .where((g) => g.code == str(ctx.data, 'goal'))
        .firstOrNull;
    return WeekPlanView(
      days: days,
      title: 'Minggu $week${goal == null ? '' : ' · ${goal.code}'}',
      highlight: changed,
      onTapDay: ctrl?.scrollToDay,
    );
  }),
);

final _workoutCard = CatalogItem(
  name: 'WorkoutCard',
  dataSchema: S.object(
    description: 'Kartu satu latihan dari library.',
    properties: {
      'workoutId': S.string(enumValues: workoutLibrary.keys.toList()),
      'day': S.string(enumValues: _dayNames),
    },
    required: ['workoutId'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final id = str(ctx.data, 'workoutId');
    final w = workoutLibrary[id];
    if (w == null) return const SizedBox.shrink(); // unknown ID: not shown
    final day = parseDay(str(ctx.data, 'day'));
    return DayAnchor(
      day: day,
      child: WorkoutCardView(
        view: WorkoutView.fromWorkout(w, day: day),
        highlight: changed,
        onStart: w.isRest ? null : () => _dispatchStart(ctx, w.id, day),
      ),
    );
  }),
);

final _startWorkoutButton = CatalogItem(
  name: 'StartWorkoutButton',
  dataSchema: S.object(
    description: 'Tombol untuk mulai satu latihan. App yang membuka layarnya.',
    properties: {
      'workoutId': S.string(enumValues: workoutLibrary.keys.toList()),
    },
    required: ['workoutId'],
  ),
  widgetBuilder: (ctx) {
    final w = workoutLibrary[str(ctx.data, 'workoutId')];
    if (w == null || w.isRest) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.icon(
        onPressed: () => _dispatchStart(ctx, w.id, null),
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text('Mulai ${w.title} ${w.distanceKm.toStringAsFixed(0)} km'),
      ),
    );
  },
);

final _routeCard = CatalogItem(
  name: 'RouteCard',
  dataSchema: S.object(
    description: 'Kartu rute komunitas. Nama dan jarak diambil dari app.',
    properties: {
      'routeId': S.string(enumValues: routes.map((r) => r.id).toList()),
    },
    required: ['routeId'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final r = routeById(str(ctx.data, 'routeId'));
    if (r == null) return const SizedBox.shrink();
    // The community note is never rendered from model output.
    return RouteCardView(
      name: r.name,
      distanceKm: r.distanceKm,
      sketch: r.sketch,
      highlight: changed,
    );
  }),
);

final _raceBanner = CatalogItem(
  name: 'RaceBanner',
  dataSchema: S.object(
    description: 'Banner race resmi. Hanya raceId dari daftar resmi app.',
    properties: {
      'raceId': S.string(enumValues: races.map((r) => r.id).toList()),
    },
    required: ['raceId'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final r = raceById(str(ctx.data, 'raceId'));
    if (r == null) return const SizedBox.shrink();
    return RaceBannerView(
      title: r.name,
      date: r.date,
      subtitle: '${r.city} · ${r.goal.label}',
      highlight: changed,
    );
  }),
);

final _tipText = CatalogItem(
  name: 'TipText',
  dataSchema: S.object(
    description:
        'Catatan pelatih, maksimal ${TextSanitizer.tipMaxLength} karakter, '
        'tanpa link.',
    properties: {'text': S.string()},
    required: ['text'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final text = TextSanitizer.tip(str(ctx.data, 'text') ?? '');
    if (text.isEmpty) return const SizedBox.shrink();
    return TipTextView(text: text, highlight: changed);
  }),
);

Catalog buildAfterCatalog() => Catalog([
  programItem(description: 'Wadah utama program. Selalu jadi root.'),
  _weekPlan,
  _workoutCard,
  _startWorkoutButton,
  _routeCard,
  _raceBanner,
  _tipText,
], catalogId: afterCatalogId);
