import 'package:flutter/material.dart';

import '../data/user_profile.dart';
import '../theme/app_theme.dart';

/// Picks the goal and current level. "Lewati" uses the demo defaults
/// (HM, 10 km, 4 days) so the stage demo starts fast.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone, this.initial});

  final ValueChanged<UserProfile> onDone;
  final UserProfile? initial;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late UserProfile _p = widget.initial ?? UserProfile.demoDefault;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Asisten Latihan', style: t.titleMedium),
        automaticallyImplyLeading: widget.initial != null,
        actions: [
          TextButton(
            onPressed: () => widget.onDone(UserProfile.demoDefault),
            child: const Text('Lewati'),
          ),
          const SizedBox(width: Gap.s),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.l),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mau lari sejauh apa?', style: t.headlineMedium),
                        const SizedBox(height: Gap.s),
                        Text(
                          'Asisten menyusun program mingguan dari target dan '
                          'kemampuanmu sekarang.',
                          style: t.bodyLarge?.copyWith(color: c.muted),
                        ),
                        const SizedBox(height: Gap.l),
                        _GoalGrid(
                          selected: _p.goal,
                          onSelect: (g) =>
                              setState(() => _p = _p.copyWith(goal: g)),
                        ),
                        const SizedBox(height: Gap.xl),
                        Text(
                          'Lari terjauh 4 minggu terakhir',
                          style: t.titleMedium,
                        ),
                        const SizedBox(height: Gap.s),
                        _Stepper(
                          value: _p.currentLongestRunKm,
                          min: 0,
                          max: 42,
                          unit: 'km',
                          onChanged: (v) => setState(
                            () => _p = _p.copyWith(currentLongestRunKm: v),
                          ),
                        ),
                        const SizedBox(height: Gap.l),
                        Text('Latihan per minggu', style: t.titleMedium),
                        const SizedBox(height: Gap.s),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          expandedInsets: EdgeInsets.zero,
                          style: SegmentedButton.styleFrom(
                            minimumSize: const Size(56, 48),
                            selectedBackgroundColor: c.accent,
                            selectedForegroundColor: c.onAccent,
                          ),
                          segments: [
                            for (final d in [3, 4, 5, 6])
                              ButtonSegment(value: d, label: Text('$d hari')),
                          ],
                          selected: {_p.daysPerWeek},
                          onSelectionChanged: (s) => setState(
                            () => _p = _p.copyWith(daysPerWeek: s.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => widget.onDone(_p),
                    child: Text('Mulai · ${_p.chipLabel}'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalGrid extends StatelessWidget {
  const _GoalGrid({required this.selected, required this.onSelect});

  final Goal selected;
  final ValueChanged<Goal> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - Gap.s) / 2;
        return Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            for (final g in Goal.values)
              SizedBox(
                width: w,
                child: _GoalCard(
                  goal: g,
                  selected: g == selected,
                  onTap: () => onSelect(g),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.selected,
    required this.onTap,
  });

  final Goal goal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final km = goal.distanceKm % 1 == 0
        ? goal.distanceKm.toStringAsFixed(0)
        : goal.distanceKm.toStringAsFixed(1).replaceAll('.', ',');
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.accent.withValues(alpha: 0.12) : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(
            color: selected ? c.accent : c.outline,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gap.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(goal.label, style: t.titleMedium),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: selected ? c.accent : c.outline,
                    ),
                  ],
                ),
                const SizedBox(height: Gap.s),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: km,
                        style: RunText.metric(40, color: c.ink),
                      ),
                      TextSpan(
                        text: ' km',
                        style: RunText.metricUnit(20, color: c.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Program ${goal.programWeeks} minggu',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: Gap.s),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          IconButton.outlined(
            tooltip: 'Kurangi',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$value',
                    style: RunText.metric(48, color: c.ink),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: RunText.metricUnit(22, color: c.muted),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton.outlined(
            tooltip: 'Tambah',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
