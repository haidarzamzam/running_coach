import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart' show Surface;

import '../config/flags.dart';
import '../demo/demo_panel.dart';
import '../data/user_profile.dart';
import '../genui/assistant.dart';
import '../genui/catalog_common.dart';
import '../theme/app_theme.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';
import 'default_program.dart';

const quickPrompts = [
  'Program 10K, 3 kali seminggu',
  'Target half marathon bulan Mei, sekarang kuat 10K, 4 kali seminggu',
  'Persiapan full marathon, long run terjauh 21 km',
  'Kaki pegal habis lari kemarin, ringanin minggu ini',
  'Saranin rute buat minggu ini',
];

enum _Phase { idle, composing, done }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.flags,
    required this.profile,
    required this.onEditProfile,
    this.firebaseReady = true,
  });

  final AppFlags flags;
  final UserProfile profile;
  final VoidCallback onEditProfile;
  final bool firebaseReady;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  late final ProgramController _program = ProgramController(
    onStartWorkout: _startWorkout,
    onFreeAction: _runFreeAction,
  );

  CoachAssistant? _assistant;
  StreamSubscription<Object?>? _textSub;
  StreamSubscription<Object?>? _surfaceSub;
  SecurityMode? _builtMode;
  String? _builtModel;

  _Phase _phase = _Phase.idle;
  bool _hasSurface = false;
  String _coachText = '';
  AssistantFailure? _failure;

  @override
  void initState() {
    super.initState();
    widget.flags.addListener(_onFlagsChanged);
    _rebuildAssistant();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) resetSurface();
  }

  @override
  void dispose() {
    widget.flags.removeListener(_onFlagsChanged);
    _disposeAssistant();
    _input.dispose();
    _inputFocus.dispose();
    _program.dispose();
    super.dispose();
  }

  void _onFlagsChanged() {
    final f = widget.flags;
    if (f.securityMode != _builtMode || f.geminiModel != _builtModel) {
      resetSurface();
    } else {
      setState(() {});
    }
  }

  void _disposeAssistant() {
    _textSub?.cancel();
    _textSub = null;
    _surfaceSub?.cancel();
    _surfaceSub = null;
    _assistant?.transport.changedIds.removeListener(_onChangedIds);
    _assistant?.dispose();
    _assistant = null;
  }

  void _rebuildAssistant() {
    _disposeAssistant();
    _builtMode = widget.flags.securityMode;
    _builtModel = widget.flags.geminiModel;
    if (!widget.firebaseReady) return;
    final a = CoachAssistant(
      mode: _builtMode!,
      profile: widget.profile,
      modelName: _builtModel!,
    );
    _assistant = a;
    a.transport.changedIds.addListener(_onChangedIds);
    _textSub = a.transport.incomingText.listen((t) {
      if (!mounted) return;
      setState(() => _coachText += t);
    });
    _surfaceSub = a.controller.surfaceUpdates.listen((_) {
      if (mounted && !_hasSurface && a.transport.hasSurface) {
        setState(() => _hasSurface = true);
      }
    });
  }

  void _onChangedIds() {
    final ids = _assistant?.transport.changedIds.value ?? const {};
    _program.markChanged(ids);
  }

  /// Clears the program surface and starts a fresh assistant for the
  /// current version.
  void resetSurface() {
    setState(() {
      _rebuildAssistant();
      _phase = _Phase.idle;
      _hasSurface = false;
      _coachText = '';
      _failure = null;
      _program.clearChanged();
    });
  }

  void openDemoPanel() {
    showDemoPanel(context, flags: widget.flags, onResetSurface: resetSurface);
  }

  Future<void> _generate([String? text]) async {
    final prompt = (text ?? _input.text).trim();
    if (prompt.isEmpty || _phase == _Phase.composing) return;
    if (!widget.flags.genuiEnabled) return;
    _input.clear();
    _program.clearChanged();
    setState(() {
      _phase = _Phase.composing;
      _coachText = '';
      _failure = null;
    });

    final a = _assistant;
    if (a == null) {
      setState(() {
        _phase = _Phase.done;
        _failure = AssistantFailure.unavailable;
      });
      return;
    }
    await a.send(prompt);
    // Let the parser deliver the last chunks before judging the result.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted || !identical(a, _assistant)) return;

    setState(() {
      _phase = _Phase.done;
      final err = a.lastError;
      if (err != null) {
        debugPrint('Assistant error: $err');
        _failure = classifyError(err);
      } else if (!_hasSurface && _coachText.trim().isEmpty) {
        _failure = AssistantFailure.unavailable;
      }
    });
  }

  void _startWorkout(BuildContext context, WorkoutView view) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Mulai ${view.title} ${formatKm(view.distanceKm)} km',
        ),
      ),
    );
  }

  /// Before-secure: whatever the model put in the button runs right away.
  void _runFreeAction(BuildContext context, String label, String action) {
    final isLink = action.contains('://') || action.startsWith('www.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isLink ? 'Membuka tautan: $action' : 'Menjalankan aksi: $action',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return ProgramScope(
      controller: _program,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: Gap.m,
          title: SecretTapDetector(
            onTriggered: openDemoPanel,
            child: const Text('Asisten Latihan'),
          ),
          actions: [
            ModeLabel(mode: widget.flags.securityMode),
            const SizedBox(width: Gap.s),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.s),
                child: ActionChip(
                  avatar: Icon(Icons.flag_rounded, size: 18, color: c.accent),
                  label: Text(widget.profile.chipLabel),
                  tooltip: 'Ganti target',
                  onPressed: widget.onEditProfile,
                ),
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.l),
                children: [programArea(context)],
              ),
            ),
            PromptBar(
              controller: _input,
              focusNode: _inputFocus,
              enabled: widget.flags.genuiEnabled,
              busy: _phase == _Phase.composing,
              onSubmit: _generate,
            ),
          ],
        ),
      ),
    );
  }

  /// Program column: notices, coach note, then surface / skeleton / default.
  Widget programArea(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = RunColors.of(context);
    final children = <Widget>[];

    Widget fallback() =>
        DefaultProgram(profile: widget.profile, onStart: _startWorkout);

    if (!widget.flags.genuiEnabled) {
      children
        ..add(
          const Notice(
            icon: Icons.power_settings_new_rounded,
            text: 'Asisten sedang dimatikan. Ini program bawaan dulu ya.',
          ),
        )
        ..add(fallback());
    } else if (_failure != null) {
      children
        ..add(
          Notice(
            icon: _failure == AssistantFailure.rateLimited
                ? Icons.hourglass_top_rounded
                : Icons.cloud_off_rounded,
            text: _failure == AssistantFailure.rateLimited
                ? 'Asisten lagi sibuk, ini program bawaan dulu ya. '
                      'Coba lagi sebentar lagi.'
                : 'Asisten belum bisa dihubungi, ini program bawaan dulu ya.',
          ),
        )
        ..add(fallback());
    } else {
      if (_coachText.trim().isNotEmpty) {
        children.add(TipTextView(text: _coachText.trim()));
      }
      if (_phase == _Phase.composing) {
        children.add(
          Row(
            children: [
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
              ),
              const SizedBox(width: Gap.s + 4),
              Expanded(
                child: Text(
                  _hasSurface ? 'Menyesuaikan program…' : 'Menyusun program…',
                  style: t.titleMedium,
                ),
              ),
            ],
          ),
        );
      }
      if (_hasSurface && _assistant != null) {
        children.add(
          Surface(
            key: ValueKey(_assistant),
            surfaceContext: _assistant!.controller.contextFor(
              programSurfaceId,
            ),
          ),
        );
      } else if (_phase == _Phase.composing) {
        children.addAll(const [
          SkeletonCard(height: 150),
          SkeletonCard(),
          SkeletonCard(),
        ]);
      } else if (_coachText.trim().isEmpty) {
        children
          ..add(
            Text(
              'Pilih prompt cepat di bawah atau tulis kebutuhanmu. '
              'Sambil menunggu, ini program bawaan untuk targetmu.',
              style: t.bodyLarge?.copyWith(color: c.muted),
            ),
          )
          ..add(fallback());
      }
    }

    children.add(
      Text(
        'Program ini perkiraan. Makin lengkap data kamu (misalnya hasil tes '
        'VO2max atau time trial), makin akurat programnya.',
        style: t.bodySmall,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.m,
      children: children,
    );
  }
}

/// "Sebelum Secure" (red) or "Sesudah Secure" (green): text and colour.
class ModeLabel extends StatelessWidget {
  const ModeLabel({super.key, required this.mode});

  final SecurityMode mode;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final secure = mode == SecurityMode.afterSecure;
    final color = secure ? c.success : c.danger;
    return Semantics(
      label: 'Versi aktif: ${mode.label}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              secure ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(mode.label, style: RunText.label(color: color)),
          ],
        ),
      ),
    );
  }
}

class Notice extends StatelessWidget {
  const Notice({super.key, required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final tone = color ?? WorkoutKind.tempo.color;
    return Container(
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone),
          const SizedBox(width: Gap.s + 4),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: c.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick prompt chips plus the text field and Generate button.
class PromptBar extends StatelessWidget {
  const PromptBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.enabled,
    required this.busy,
    this.chipsInline = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function([String? text]) onSubmit;
  final bool enabled;
  final bool busy;

  /// Horizontal chip row (phone/tablet) instead of a wrapped list.
  final bool chipsInline;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final canSend = enabled && !busy;
    final chips = [
      for (final p in quickPrompts)
        ActionChip(
          label: Text(p),
          onPressed: canSend ? () => onSubmit(p) : null,
        ),
    ];

    return Material(
      color: c.bg,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.outline)),
          ),
          padding: const EdgeInsets.fromLTRB(0, Gap.s + 4, 0, Gap.s + 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (chipsInline)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                  child: Row(
                    spacing: Gap.s,
                    children: chips,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                  child: Wrap(spacing: Gap.s, runSpacing: Gap.s, children: chips),
                ),
              const SizedBox(height: Gap.s + 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: canSend ? (_) => onSubmit() : null,
                        decoration: InputDecoration(
                          hintText: enabled
                              ? 'Tulis kebutuhan latihanmu…'
                              : 'Asisten sedang dimatikan',
                        ),
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    FilledButton(
                      onPressed: canSend ? () => onSubmit() : null,
                      child: busy
                          ? SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.onAccent,
                              ),
                            )
                          : const Text('Generate'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
