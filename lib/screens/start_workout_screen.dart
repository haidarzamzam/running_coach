import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/workout_widgets.dart';
import 'premium_screen.dart';
import 'share_location_screen.dart';

/// Native workout screen. Opened by the app, never by generated UI directly.
/// Distance and pace are simulated from the target pace (no GPS).
class StartWorkoutScreen extends StatefulWidget {
  const StartWorkoutScreen({super.key, required this.workout});

  final WorkoutView workout;

  @override
  State<StartWorkoutScreen> createState() => _StartWorkoutScreenState();
}

class _StartWorkoutScreenState extends State<StartWorkoutScreen> {
  final _watch = Stopwatch();
  Timer? _ticker;
  final _rand = math.Random(7);
  int _paceJitter = 0;

  /// Target pace in seconds per km, from text like "6:15 /km".
  late final int _paceSec = () {
    final m = RegExp(r'(\d+):(\d{2})').firstMatch(widget.workout.paceText);
    if (m == null) return 420;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }();

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _watch.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _paceJitter = _rand.nextInt(13) - 6);
    });
    setState(() {});
  }

  void _pause() {
    _watch.stop();
    _ticker?.cancel();
    setState(() {});
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  double get _km => _watch.elapsed.inMilliseconds / 1000 / _paceSec;

  String _clock(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  String _pace(int sec) =>
      '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

  Future<void> _finish() async {
    _pause();
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Selesai latihan?'),
        content: Text(
          '${_clock(_watch.elapsed)} · ${_km.toStringAsFixed(2)} km',
          style: RunText.metricUnit(24),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut lari'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (done == true) {
      Navigator.of(context).pop();
    } else {
      _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final w = widget.workout;
    final running = _watch.isRunning;
    final target = w.distanceKm;
    final progress = target <= 0 ? 0.0 : (_km / target).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(w.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Gap.m),
            child: Center(child: KindChip(w.kind)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(Gap.m),
              children: [
                const SizedBox(height: Gap.l),
                Text(
                  running ? 'Sedang berlari' : 'Dijeda',
                  textAlign: TextAlign.center,
                  style: RunText.caption(color: running ? c.success : c.muted),
                ),
                const SizedBox(height: Gap.s),
                Semantics(
                  label: 'Waktu ${_clock(_watch.elapsed)}',
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _clock(_watch.elapsed),
                      style: RunText.metric(112, color: c.ink),
                    ),
                  ),
                ),
                const SizedBox(height: Gap.l),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Jarak',
                        value: _km.toStringAsFixed(2),
                        unit: 'km',
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    Expanded(
                      child: _Stat(
                        label: 'Pace',
                        value: _watch.elapsed.inSeconds < 5
                            ? '--:--'
                            : _pace(_paceSec + _paceJitter),
                        unit: '/km',
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    Expanded(
                      child: _Stat(
                        label: 'Target',
                        value: target.toStringAsFixed(1),
                        unit: 'km',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.m),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    color: w.kind.color,
                    backgroundColor: c.surfaceRaised,
                  ),
                ),
                const SizedBox(height: Gap.xl),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 72,
                        child: OutlinedButton.icon(
                          onPressed: running ? _pause : _start,
                          icon: Icon(
                            running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 32,
                          ),
                          label: Text(running ? 'Jeda' : 'Lanjut'),
                        ),
                      ),
                    ),
                    const SizedBox(width: Gap.m),
                    Expanded(
                      child: SizedBox(
                        height: 72,
                        child: FilledButton.icon(
                          onPressed: _finish,
                          icon: const Icon(Icons.stop_rounded, size: 32),
                          label: const Text('Selesai'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.l),
                Text(
                  'Mode demo: jarak dan pace disimulasikan dari target, '
                  'tanpa GPS.',
                  textAlign: TextAlign.center,
                  style: t.bodySmall,
                ),
                const SizedBox(height: Gap.l),
                Divider(color: c.outline),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.share_location_rounded),
                  title: const Text('Bagikan lokasi live'),
                  subtitle: const Text('Teman bisa melihat posisimu'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ShareLocationScreen(),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.workspace_premium_rounded),
                  title: const Text('Analisis lanjutan'),
                  subtitle: const Text('Fitur Premium'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PremiumScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return RunCard(
      padding: const EdgeInsets.all(Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: RunText.caption(color: c.muted)),
          const SizedBox(height: Gap.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: RunText.metric(32, color: c.ink),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: RunText.metricUnit(16, color: c.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
