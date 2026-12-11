import 'package:a2ui_core/a2ui_core.dart' as core;
import 'package:flutter/material.dart';
import 'package:genui/genui.dart' show Catalog, Surface, SurfaceController;

import '../genui/catalog_common.dart' show programSurfaceId;
import 'program_scope.dart';

/// A frozen copy of one version of the generated program: the A2UI
/// components as the model sent them, plus which ones that turn changed.
@immutable
class ProgramSnapshot {
  const ProgramSnapshot({
    required this.catalog,
    required this.components,
    this.changed = const {},
  });

  final Catalog catalog;
  final List<Map<String, dynamic>> components;
  final Set<String> changed;

  int _count(String type) =>
      components.where((c) => c['component'] == type).length;

  /// One line about what the version contains, e.g. "4 latihan · 2 rute".
  String get summary {
    final parts = <String>[];
    void add(int n, String label) {
      if (n > 0) parts.add('$n $label');
    }

    add(_count('WorkoutCard'), 'latihan');
    add(_count('RouteCard'), 'rute');
    add(_count('RaceBanner'), 'event');
    add(_count('TipText'), 'catatan');
    if (changed.isNotEmpty) parts.add('${changed.length} diperbarui');
    return parts.isEmpty ? '${components.length} komponen' : parts.join(' · ');
  }
}

/// Renders a [ProgramSnapshot] with its own SurfaceController, so an old
/// version stays exactly as it was while the live surface moves on.
class ProgramSnapshotView extends StatefulWidget {
  const ProgramSnapshotView({
    super.key,
    required this.snapshot,
    this.onFreeAction,
  });

  final ProgramSnapshot snapshot;
  final FreeActionCallback? onFreeAction;

  @override
  State<ProgramSnapshotView> createState() => _ProgramSnapshotViewState();
}

class _ProgramSnapshotViewState extends State<ProgramSnapshotView> {
  late final SurfaceController _controller;
  late final ProgramController _program;

  @override
  void initState() {
    super.initState();
    final s = widget.snapshot;
    _controller = SurfaceController(catalogs: [s.catalog])
      ..handleMessage(
        core.CreateSurfaceMessage(
          surfaceId: programSurfaceId,
          catalogId: s.catalog.catalogId!,
        ),
      )
      ..handleMessage(
        core.UpdateComponentsMessage(
          surfaceId: programSurfaceId,
          components: s.components,
        ),
      );
    _program = ProgramController(onFreeAction: widget.onFreeAction)
      ..markChanged(s.changed);
  }

  @override
  void dispose() {
    _controller.dispose();
    _program.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProgramScope(
    controller: _program,
    child: Surface(surfaceContext: _controller.contextFor(programSurfaceId)),
  );
}
