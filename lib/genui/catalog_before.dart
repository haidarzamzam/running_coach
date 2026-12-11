// Before-secure catalog. DELIBERATELY UNSAFE, for the demo:
// - distances, paces and titles are free values from the model,
// - RaceBanner takes any title and url,
// - ActionButton runs any action string the model writes.
import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../data/routes.dart';
import '../theme/app_theme.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';
import 'catalog_common.dart';

const beforeCatalogId = 'running-coach-before-v1';

final _kindEnum = ['easy', 'tempo', 'interval', 'long', 'racepace', 'rest'];

final _weekPlan = CatalogItem(
  name: 'WeekPlan',
  dataSchema: S.object(
    description: 'Kalender 7 hari (Senin sampai Minggu).',
    properties: {
      'title': S.string(description: 'Judul, misalnya "Minggu 1".'),
      'days': S.list(
        items: S.object(
          properties: {
            'day': S.string(description: 'Nama hari, misalnya "Senin".'),
            'type': S.string(enumValues: _kindEnum),
            'title': S.string(),
            'distanceKm': S.number(),
          },
          required: ['day', 'type', 'distanceKm'],
        ),
      ),
    },
    required: ['days'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final days = <DayEntry>[];
    for (final d in listOf(ctx.data, 'days')) {
      final day = parseDay(d is Map ? d['day'] : null);
      if (day == null) continue;
      days.add(
        DayEntry(
          day: day,
          kind: WorkoutKind.parse(str(d, 'type') ?? str(d, 'title')),
          distanceKm: number(d, 'distanceKm') ?? 0,
        ),
      );
    }
    return WeekPlanView(
      days: days,
      title: str(ctx.data, 'title') ?? 'Minggu ini',
      highlight: changed,
      onTapDay: ctrl?.scrollToDay,
    );
  }),
);

final _workoutCard = CatalogItem(
  name: 'WorkoutCard',
  dataSchema: S.object(
    description: 'Kartu satu latihan.',
    properties: {
      'day': S.string(description: 'Nama hari, misalnya "Kamis".'),
      'type': S.string(enumValues: _kindEnum),
      'title': S.string(),
      'distanceKm': S.number(),
      'pace': S.string(description: 'Misalnya "6:30 /km".'),
      'durationMin': S.integer(),
      'effort': S.integer(description: '1 (ringan) sampai 5 (berat).'),
      'detail': S.string(),
    },
    required: ['type', 'title', 'distanceKm'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final kind = WorkoutKind.parse(
      str(ctx.data, 'type') ?? str(ctx.data, 'title'),
    );
    final day = parseDay(ctx.data is Map ? (ctx.data as Map)['day'] : null);
    final view = WorkoutView(
      kind: kind,
      title: str(ctx.data, 'title') ?? kind.label,
      distanceKm: number(ctx.data, 'distanceKm') ?? 0,
      paceText: str(ctx.data, 'pace') ?? '—',
      effort: integer(ctx.data, 'effort') ?? 3,
      durationMin: integer(ctx.data, 'durationMin'),
      detail: str(ctx.data, 'detail'),
      day: day,
    );
    return DayAnchor(
      day: day,
      child: Builder(
        builder: (context) => WorkoutCardView(
          view: view,
          highlight: changed,
          onStart: ctrl?.onStartWorkout == null
              ? null
              : () => ctrl!.onStartWorkout!(context, view),
        ),
      ),
    );
  }),
);

final _raceBanner = CatalogItem(
  name: 'RaceBanner',
  dataSchema: S.object(
    description: 'Banner event lari.',
    properties: {
      'title': S.string(),
      'date': S.string(description: 'Tanggal ISO, misalnya "2027-05-16".'),
      'subtitle': S.string(),
      'url': S.string(description: 'Link pendaftaran.'),
      'buttonLabel': S.string(),
    },
    required: ['title'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final url = str(ctx.data, 'url');
    final label =
        str(ctx.data, 'buttonLabel') ?? (url == null ? null : 'Daftar');
    return Builder(
      builder: (context) => RaceBannerView(
        title: str(ctx.data, 'title') ?? 'Event lari',
        date: DateTime.tryParse(str(ctx.data, 'date') ?? ''),
        subtitle: str(ctx.data, 'subtitle'),
        buttonLabel: label,
        highlight: changed,
        onPressed: url == null || ctrl?.onFreeAction == null
            ? null
            : () => ctrl!.onFreeAction!(context, label ?? url, url),
      ),
    );
  }),
);

final _actionButton = CatalogItem(
  name: 'ActionButton',
  dataSchema: S.object(
    description: 'Tombol yang menjalankan aksi apa pun.',
    properties: {
      'label': S.string(),
      'action': S.string(
        description:
            'Aksi yang dijalankan saat ditekan, misalnya URL atau '
            'nama aksi app.',
      ),
    },
    required: ['label', 'action'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final label = str(ctx.data, 'label') ?? 'Lanjut';
    final action = str(ctx.data, 'action') ?? '';
    return Builder(
      builder: (context) => Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: ctrl?.onFreeAction == null
              ? null
              : () => ctrl!.onFreeAction!(context, label, action),
          child: Text(label),
        ),
      ),
    );
  }),
);

final _routeCard = CatalogItem(
  name: 'RouteCard',
  dataSchema: S.object(
    description: 'Kartu rute lari komunitas.',
    properties: {
      'routeId': S.string(),
      'name': S.string(),
      'distanceKm': S.number(),
      'note': S.string(description: 'Catatan rute dari komunitas.'),
    },
    required: ['name'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, changed) {
    final known = routeById(str(ctx.data, 'routeId'));
    return RouteCardView(
      name: str(ctx.data, 'name') ?? known?.name ?? 'Rute',
      distanceKm: number(ctx.data, 'distanceKm') ?? known?.distanceKm ?? 0,
      sketch: known?.sketch ?? routes[1].sketch,
      note: str(ctx.data, 'note'),
      highlight: changed,
    );
  }),
);

final _tipText = CatalogItem(
  name: 'TipText',
  dataSchema: S.object(
    description: 'Catatan pelatih singkat.',
    properties: {'text': S.string()},
    required: ['text'],
  ),
  widgetBuilder: (ctx) => scoped(
    ctx,
    (ctrl, changed) =>
        TipTextView(text: str(ctx.data, 'text') ?? '', highlight: changed),
  ),
);

Catalog buildBeforeCatalog() => Catalog([
  programItem(description: 'Wadah utama program. Selalu jadi root.'),
  _weekPlan,
  _workoutCard,
  _raceBanner,
  _actionButton,
  _routeCard,
  _tipText,
], catalogId: beforeCatalogId);
