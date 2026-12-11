import 'package:flutter/material.dart';

import '../data/user_profile.dart';
import '../theme/app_theme.dart';

/// Opens the target editor from the header chip. Returns the new profile,
/// or null when dismissed.
Future<UserProfile?> showProfileSheet(
  BuildContext context,
  UserProfile current,
) {
  return showModalBottomSheet<UserProfile>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => ProfileForm(
      initial: current,
      onSave: (p) => Navigator.of(context).pop(p),
    ),
  );
}

/// Goal, current longest run and runs per week.
class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, required this.initial, required this.onSave});

  final UserProfile initial;
  final ValueChanged<UserProfile> onSave;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late UserProfile _p = widget.initial;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final segmentStyle = SegmentedButton.styleFrom(
      minimumSize: const Size(56, 48),
      selectedBackgroundColor: c.ink,
      selectedForegroundColor: c.surface,
      side: BorderSide(color: c.stroke, width: strokeWidth),
      shape: const StadiumBorder(),
    );

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: Gap.s),
      child: Text(text, style: t.titleSmall),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Gap.l,
        0,
        Gap.l,
        Gap.l + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Target latihan', style: t.titleLarge),
          const SizedBox(height: Gap.xs),
          Text(
            'Asisten menyusun program dari target dan kemampuanmu sekarang.',
            style: t.bodyMedium?.copyWith(color: c.muted),
          ),
          const SizedBox(height: Gap.l),
          label('Target'),
          SegmentedButton<Goal>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: segmentStyle,
            segments: [
              for (final g in Goal.values)
                ButtonSegment(value: g, label: Text(g.code)),
            ],
            selected: {_p.goal},
            onSelectionChanged: (s) =>
                setState(() => _p = _p.copyWith(goal: s.first)),
          ),
          const SizedBox(height: Gap.xs),
          Text(
            '${_p.goal.label}, program ${_p.goal.programWeeks} minggu',
            style: RunText.caption(color: c.muted),
          ),
          const SizedBox(height: Gap.l),
          label('Lari terjauh 4 minggu terakhir'),
          _Stepper(
            value: _p.currentLongestRunKm,
            min: 0,
            max: 42,
            unit: 'km',
            onChanged: (v) =>
                setState(() => _p = _p.copyWith(currentLongestRunKm: v)),
          ),
          const SizedBox(height: Gap.l),
          label('Latihan per minggu'),
          SegmentedButton<int>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: segmentStyle,
            segments: [
              for (final d in [3, 4, 5, 6])
                ButtonSegment(value: d, label: Text('$d hari')),
            ],
            selected: {_p.daysPerWeek},
            onSelectionChanged: (s) =>
                setState(() => _p = _p.copyWith(daysPerWeek: s.first)),
          ),
          const SizedBox(height: Gap.l),
          FilledButton(
            onPressed: () => widget.onSave(_p),
            child: const Text('Simpan'),
          ),
        ],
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
      padding: const EdgeInsets.all(Gap.xs),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: c.stroke, width: strokeWidth),
      ),
      child: Row(
        children: [
          IconButton(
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
                    style: RunText.metric(32, color: c.ink),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: RunText.metricUnit(16, color: c.muted),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            tooltip: 'Tambah',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
