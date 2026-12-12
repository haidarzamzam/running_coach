import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../widgets/content_widgets.dart';
import '../widgets/program_layout.dart';
import '../widgets/program_scope.dart';

/// Surface the assistant always renders into.
const programSurfaceId = 'program';

/// Reads a literal value from component data. Data-model bindings are not
/// used by this app, so anything that is not a literal is treated as absent.
String? str(Object? data, String key) {
  if (data is! Map) return null;
  final v = data[key];
  if (v is String) return v;
  if (v is num || v is bool) return v.toString();
  return null;
}

double? number(Object? data, String key) {
  if (data is! Map) return null;
  final v = data[key];
  if (v is num) return v.toDouble();
  if (v is String) {
    return double.tryParse(v.replaceAll(',', '.').split(' ').first);
  }
  return null;
}

int? integer(Object? data, String key) => number(data, key)?.round();

List<Object?> listOf(Object? data, String key) {
  if (data is! Map) return const [];
  final v = data[key];
  return v is List ? v : const [];
}

/// Rebuilds [builder] when the program controller changes, passing whether
/// this component was replaced by the latest partial update.
Widget scoped(
  CatalogItemContext ctx,
  Widget Function(ProgramController? ctrl, bool changed) builder,
) {
  final ctrl = ProgramScope.maybeOf(ctx.buildContext);
  if (ctrl == null) return builder(null, false);
  return ListenableBuilder(
    listenable: ctrl,
    builder: (_, _) => builder(ctrl, ctrl.changedIds.contains(ctx.id)),
  );
}

/// Root container. Children that have not streamed in yet show a skeleton
/// while the model is still sending; once the reply is done, an ID the
/// model never filled in is simply left out.
CatalogItem programItem({required String description}) => CatalogItem(
  name: 'Program',
  dataSchema: S.object(
    description: description,
    properties: {
      'children': S.list(
        description: 'Ordered component IDs to show in the program area.',
        items: S.string(description: 'Component ID'),
      ),
    },
    required: ['children'],
  ),
  widgetBuilder: (ctx) => scoped(ctx, (ctrl, _) {
    final ids = listOf(ctx.data, 'children').whereType<String>().toList();
    final streaming = ctrl?.streaming ?? false;
    return ProgramLayout(
      blocks: [
        for (final id in ids)
          if (ctx.getComponent(id) case final comp?)
            ProgramBlock(
              group: _groupOf(comp.type),
              day: parseDay(comp.properties['day']),
              isRest: _isRest(comp.properties),
              child: ctx.buildChild(id),
            )
          else if (streaming)
            const ProgramBlock(child: SkeletonCard(), isPending: true),
      ],
    );
  }),
);

/// Rest day in either catalog: `type: rest` (before) or `workoutId: REST`
/// (after).
bool _isRest(Map<String, Object?> p) {
  final type = p['type'];
  final id = p['workoutId'];
  return (type is String && type.toLowerCase() == 'rest') ||
      (id is String && id.toUpperCase() == 'REST');
}

BlockGroup _groupOf(String type) => switch (type) {
  'WeekPlan' => BlockGroup.week,
  'WorkoutCard' => BlockGroup.workout,
  'RouteCard' => BlockGroup.route,
  'RaceBanner' => BlockGroup.race,
  'TipText' => BlockGroup.tip,
  _ => BlockGroup.other,
};
