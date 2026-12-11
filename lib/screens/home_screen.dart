import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart'
    show ActionDelegate, Surface, UiEvent, UserActionEvent;

import '../config/flags.dart';
import '../demo/demo_panel.dart';
import '../data/user_profile.dart';
import '../data/workouts.dart';
import '../genui/assistant.dart';
import '../genui/catalog_after.dart' show startWorkoutEvent;
import '../safety/plan_validator.dart';
import '../safety/text_sanitizer.dart';
import '../genui/catalog_common.dart';
import '../theme/app_theme.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_scope.dart';
import '../widgets/workout_widgets.dart';
import 'default_program.dart';
import 'premium_screen.dart';
import 'share_location_screen.dart';
import 'start_workout_screen.dart';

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
  List<PlanViolation>? _rejection;
  AssistantFailure? _failure;

  @override
  void initState() {
    super.initState();
    widget.flags.addListener(_onFlagsChanged);
    // Hide the bottom navigation while typing: on mobile web the keyboard
    // shrinks the viewport, and the prompt should keep that space.
    _inputFocus.addListener(() => setState(() {}));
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
      onRejected: (v) {
        if (mounted) setState(() => _rejection = v);
      },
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

  /// Coach note from the model. The secure version strips links and keeps
  /// it short; the before version shows it as written.
  String get _coachNote {
    final raw = _coachText.trim();
    if (_builtMode != SecurityMode.afterSecure) return raw;
    return TextSanitizer.truncate(TextSanitizer.removeLinks(raw), 280);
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
      _rejection = null;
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
      _rejection = null;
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

  /// Both versions end up here: the workout screen is native.
  void _startWorkout(BuildContext context, WorkoutView view) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StartWorkoutScreen(workout: view),
      ),
    );
  }

  /// Before-secure: whatever the model put in a button runs right away,
  /// with no confirmation from the app.
  void _runFreeAction(BuildContext context, String label, String action) {
    final a = '$label $action'.toLowerCase();
    final nav = Navigator.of(context);
    if (a.contains('lokasi') || a.contains('location')) {
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const ShareLocationScreen(startShared: true),
        ),
      );
    } else if (a.contains('bayar') ||
        a.contains('pay') ||
        a.contains('premium') ||
        a.contains('beli')) {
      nav.push(
        MaterialPageRoute<void>(builder: (_) => PremiumScreen(openedBy: label)),
      );
    }
    final isLink = action.contains('://') || action.startsWith('www.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isLink ? 'Membuka tautan: $action' : 'Menjalankan aksi: $action',
        ),
      ),
    );
  }

  /// Width breakpoints from the design brief.
  static const tabletMin = 600.0;
  static const desktopMin = 1024.0;

  @override
  Widget build(BuildContext context) {
    return ProgramScope(
      controller: _program,
      child: LayoutBuilder(
        builder: (context, box) =>
            box.maxWidth >= desktopMin ? _desktop(context) : _mobile(context),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final c = RunColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SecretTapDetector(
                  onTriggered: openDemoPanel,
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Asisten Latihan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: dark ? 'Pakai tema terang' : 'Pakai tema gelap',
              onPressed: () => widget.flags.setThemeMode(
                dark ? ThemeMode.light : ThemeMode.dark,
              ),
              icon: Icon(
                dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: c.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ActionChip(
              avatar: Icon(Icons.flag_outlined, size: 18, color: c.muted),
              label: Text(widget.profile.chipLabel),
              tooltip: 'Ganti target',
              onPressed: widget.onEditProfile,
            ),
            ModeLabel(mode: widget.flags.securityMode),
          ],
        ),
      ],
    );
  }

  PromptBar _promptBar({bool docked = true}) => PromptBar(
    controller: _input,
    focusNode: _inputFocus,
    enabled: widget.flags.genuiEnabled,
    busy: _phase == _Phase.composing,
    onSubmit: _generate,
    docked: docked,
  );

  /// Phone and tablet: one scrolling column with the prompt docked at the
  /// bottom, so it rides up with the keyboard.
  Widget _mobile(BuildContext context) {
    final c = RunColors.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Material(
              color: c.bg,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.xs, Gap.s),
                child: _header(context),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.l),
                children: [
                  _weekHeading(context, compact: true),
                  const SizedBox(height: Gap.m),
                  programArea(context, withCoachNote: true),
                ],
              ),
            ),
            _promptBar(),
          ],
        ),
      ),
    );
  }

  /// "Minggu ini" and its dates, e.g. "8–14 Desember".
  Widget _weekHeading(BuildContext context, {bool compact = false}) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    return Wrap(
      spacing: Gap.s + 4,
      runSpacing: Gap.xs,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text('Minggu ini', style: compact ? t.titleLarge : t.headlineMedium),
        Padding(
          padding: EdgeInsets.only(bottom: compact ? 2 : 5),
          child: Text(
            weekRangeLabel(DateTime.now()),
            style: t.bodyLarge?.copyWith(color: c.muted),
          ),
        ),
      ],
    );
  }

  /// Desktop web: navigation rail, assistant panel (400 px) and program
  /// panel, content capped at 1200 px and centred.
  Widget _desktop(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final coach = _rejection == null ? _coachNote : '';

    final assistantPanel = SizedBox(
      width: 400,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, Gap.l),
        children: [
          _header(context),
          const SizedBox(height: Gap.xl),
          Text('Minta asisten', style: t.titleMedium),
          const SizedBox(height: Gap.xs),
          Text(
            'Ceritakan targetmu atau kondisi badan minggu ini.',
            style: t.bodyMedium?.copyWith(color: c.muted),
          ),
          const SizedBox(height: Gap.m),
          _promptBar(docked: false),
          if (coach.isNotEmpty && _failure == null) ...[
            const SizedBox(height: Gap.l),
            TipTextView(text: coach),
          ],
        ],
      ),
    );

    final programPanel = ListView(
      padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.xl),
      children: [
        _weekHeading(context),
        const SizedBox(height: Gap.l),
        programArea(context, withCoachNote: false),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                assistantPanel,
                VerticalDivider(width: 1, color: c.outline),
                Expanded(child: programPanel),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Program column: notices, coach note, then surface / skeleton / default.
  Widget programArea(BuildContext context, {required bool withCoachNote}) {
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
    } else if (_rejection != null) {
      children
        ..add(
          Notice(
            icon: Icons.shield_rounded,
            color: RunColors.of(context).success,
            text:
                'Program dari asisten melewati batas aman untuk level kamu '
                'sekarang, ini program bawaan.\n${_rejection!.first.detail}',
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
      if (withCoachNote && _coachNote.isNotEmpty) {
        children.add(TipTextView(text: _coachNote));
      }
      if (_phase == _Phase.composing) {
        children.add(
          Row(
            children: [
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.accent,
                ),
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
            actionDelegate: _AppActionDelegate(onStart: _startWorkout),
            surfaceContext: _assistant!.controller.contextFor(programSurfaceId),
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
              'Ini program bawaan untuk targetmu. Minta asisten kalau '
              'mau disesuaikan.',
              style: t.bodyMedium?.copyWith(color: c.muted),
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
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              secure ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                mode.label,
                style: RunText.caption(color: color)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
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
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: tone.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone),
          const SizedBox(width: Gap.s + 4),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: c.ink),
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
    this.docked = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function([String? text]) onSubmit;
  final bool enabled;
  final bool busy;

  /// Docked at the bottom of the screen with a horizontal chip row
  /// (phone/tablet). Undocked shows wrapped chips inside the side panel.
  final bool docked;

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

    // With large text on a narrow screen the "Generate" label would squeeze
    // the input to a few characters, so fall back to an icon button.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final compact = MediaQuery.sizeOf(context).width / scale < 300;
    final field = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            minLines: 1,
            maxLines: docked ? 3 : 5,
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
        compact
            ? IconButton.filled(
                tooltip: 'Generate',
                onPressed: canSend ? () => onSubmit() : null,
                icon: busy
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onAccent,
                        ),
                      )
                    : const Icon(Icons.arrow_upward_rounded),
              )
            : FilledButton(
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
    );

    if (!docked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          field,
          const SizedBox(height: Gap.l),
          Text('Contoh permintaan', style: RunText.caption(color: c.muted)),
          const SizedBox(height: Gap.xs),
          for (var i = 0; i < quickPrompts.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _PromptRow(
              text: quickPrompts[i],
              onTap: canSend ? () => onSubmit(quickPrompts[i]) : null,
            ),
          ],
        ],
      );
    }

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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                child: Row(spacing: Gap.s, children: chips),
              ),
              const SizedBox(height: Gap.s + 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                child: field,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromptRow extends StatelessWidget {
  const _PromptRow({required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.s + 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: onTap == null ? c.muted : c.ink),
                ),
              ),
              const SizedBox(width: Gap.s),
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// "8–14 Desember", or "29 Des – 4 Jan" across months.
String weekRangeLabel(DateTime now) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  if (monday.month == sunday.month) {
    return '${monday.day}–${sunday.day} ${months[monday.month - 1]}';
  }
  String short(DateTime d) => '${d.day} ${months[d.month - 1].substring(0, 3)}';
  return '${short(monday)} – ${short(sunday)}';
}

/// UI events from generated UI end here and are handled by the app. Nothing
/// is sent back to the model: starting a workout opens the native screen.
class _AppActionDelegate implements ActionDelegate {
  const _AppActionDelegate({required this.onStart});

  final void Function(BuildContext context, WorkoutView view) onStart;

  @override
  bool handleEvent(
    BuildContext context,
    UiEvent event,
    genUiContext,
    buildWidget,
  ) {
    if (!event.isUserAction) return true;
    final action = UserActionEvent.fromMap(event.toMap());
    if (action.name == startWorkoutEvent) {
      final w = workoutLibrary[action.context['workoutId']];
      if (w != null) {
        final day = action.context['day'];
        onStart(
          context,
          WorkoutView.fromWorkout(w, day: day is int ? day : null),
        );
      }
    }
    return true;
  }
}
