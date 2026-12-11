import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One block of the program area.
class ProgramBlock {
  const ProgramBlock({required this.child, this.isWorkoutCard = false});

  final Widget child;

  /// Consecutive workout cards are laid out as a grid on wider screens.
  final bool isWorkoutCard;
}

/// Lays program blocks out vertically. Runs of workout cards become two
/// columns once the available width allows it (tablet, desktop panel).
class ProgramLayout extends StatelessWidget {
  const ProgramLayout({super.key, required this.blocks});

  final List<ProgramBlock> blocks;

  static const twoColumnMinWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final twoCols = box.maxWidth >= twoColumnMinWidth;
        final children = <Widget>[];
        var run = <Widget>[];

        void flush() {
          if (run.isEmpty) return;
          if (!twoCols) {
            children.addAll(run);
          } else {
            final w = (box.maxWidth - Gap.m) / 2;
            children.add(
              Wrap(
                spacing: Gap.m,
                runSpacing: Gap.m,
                children: [for (final c in run) SizedBox(width: w, child: c)],
              ),
            );
          }
          run = [];
        }

        for (final b in blocks) {
          if (b.isWorkoutCard) {
            run.add(b.child);
          } else {
            flush();
            children.add(b.child);
          }
        }
        flush();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: Gap.m,
          children: children,
        );
      },
    );
  }
}
