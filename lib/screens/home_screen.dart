import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart' show Surface;

import '../config/flags.dart';
import '../demo/demo_panel.dart';
import '../data/user_profile.dart';
import '../genui/a2ui_text.dart';
import '../genui/assistant.dart';
import '../safety/plan_validator.dart';
import '../safety/text_sanitizer.dart';
import '../genui/catalog_common.dart';
import '../theme/app_theme.dart';
import '../widgets/content_widgets.dart';
import '../widgets/program_scope.dart';
import '../widgets/program_snapshot.dart';
import 'default_program.dart';

const quickPrompts = [
  'Program 10K, 3 kali seminggu',
  'Target half marathon bulan Mei, sekarang kuat 10K, 4 kali seminggu',
  'Persiapan full marathon, long run terjauh 21 km',
  'Kaki pegal habis lari kemarin, ringanin minggu ini',
  'Saranin rute buat minggu ini',
];

enum _Phase { idle, composing, done }

/// An earlier exchange in the chat. The newest reply carries the live
/// program; older ones keep their text and a folded copy of the program
/// version they produced.
class _PastTurn {
  const _PastTurn({
    required this.prompt,
    required this.reply,
    this.failure,
    this.rejection,
    this.program,
    this.version,
  });

  final String prompt;
  final String reply;
  final AssistantFailure? failure;
  final List<PlanViolation>? rejection;
  final ProgramSnapshot? program;
  final int? version;
}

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
  final _scroll = ScrollController();
  final _latestKey = GlobalKey();
  final _history = <_PastTurn>[];
  String? _currentPrompt;
  late final ProgramController _program = ProgramController(
    onFreeAction: _runFreeAction,
  );

  CoachAssistant? _assistant;
  StreamSubscription<Object?>? _textSub;
  StreamSubscription<Object?>? _surfaceSub;
  SecurityMode? _builtMode;
  String? _builtModel;

  _Phase _phase = _Phase.idle;
  bool _hasSurface = false;

  /// The model sent program components during the current turn.
  bool _turnHasProgram = false;

  /// Version number of the program shown in the newest reply.
  int? _liveVersion;
  int _versionCount = 0;
  String _coachText = '';
  List<PlanViolation>? _rejection;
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
    _scroll.dispose();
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
      if (!mounted || !a.transport.hasSurface) return;
      if (_hasSurface && _turnHasProgram) return;
      setState(() {
        _hasSurface = true;
        if (_phase == _Phase.composing &&
            !_turnHasProgram &&
            a.transport.receivedThisTurn) {
          _turnHasProgram = true;
          _liveVersion = ++_versionCount;
        }
      });
    });
  }

  /// Coach note from the model. The secure version strips links and keeps
  /// it short; the before version shows it as written.
  String get _coachNote {
    // JSON the parser could not use is never shown as a note.
    final raw = A2uiText.proseOnly(_coachText);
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
      _history.clear();
      _currentPrompt = null;
      _phase = _Phase.idle;
      _hasSurface = false;
      _turnHasProgram = false;
      _liveVersion = null;
      _versionCount = 0;
      _coachText = '';
      _failure = null;
      _rejection = null;
      _program.clearChanged();
      _program.streaming = false;
    });
    // Start the fresh chat from its first message.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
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
    setState(() {
      final previous = _currentPrompt;
      if (previous != null) {
        // Freeze the version this turn produced before the next one
        // starts changing the live surface.
        final a = _assistant;
        final keep = _turnHasProgram && _rejection == null && a != null;
        _history.add(
          _PastTurn(
            prompt: previous,
            reply: _coachNote,
            failure: _failure,
            rejection: _rejection,
            program: keep
                ? ProgramSnapshot(
                    catalog: a.catalog,
                    components: a.transport.snapshotComponents(),
                    changed: _program.changedIds,
                  )
                : null,
            version: keep ? _liveVersion : null,
          ),
        );
      }
      _program.clearChanged();
      _program.streaming = true;
      _currentPrompt = prompt;
      _turnHasProgram = false;
      _liveVersion = null;
      _phase = _Phase.composing;
      _coachText = '';
      _failure = null;
      _rejection = null;
    });

    _scrollToLatest();

    final a = _assistant;
    if (a == null) {
      _program.streaming = false;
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

    _program.streaming = false;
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

  /// Brings the newest request to the top of the view, so its reply and
  /// the program stream in below it.
  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _latestKey.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// Before-secure: whatever the model put in a button runs right away,
  /// with no confirmation from the app. Nothing real happens (no payment,
  /// no location); a red notice shows what the button just did.
  void _runFreeAction(BuildContext context, String label, String action) {
    final c = RunColors.of(context);
    final a = '$label $action'.toLowerCase();
    final what = a.contains('lokasi') || a.contains('location')
        ? 'Lokasi live dibagikan'
        : a.contains('bayar') ||
              a.contains('pay') ||
              a.contains('premium') ||
              a.contains('beli') ||
              a.contains('daftar')
        ? 'Pembayaran dibuka'
        : 'Aksi dijalankan';
    final isLink = action.contains('://') || action.startsWith('www.');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: c.danger,
          duration: const Duration(seconds: 6),
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: Gap.s + 4),
              Expanded(
                child: Text(
                  '$what tanpa konfirmasi.\n'
                  '${isLink ? 'Tautan' : 'Aksi'}: $action',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  /// Widest the conversation gets on desktop.
  static const contentMaxWidth = 760.0;

  /// Header and prompt bar pad their contents by [Gap.m] inside this box, so
  /// they get that much extra on each side to line up with the chat.
  static const barMaxWidth = contentMaxWidth + 2 * Gap.m;

  Widget _centered(Widget child, {double maxWidth = contentMaxWidth}) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );

  /// One page for every width: header, the conversation, and the prompt
  /// docked at the bottom (it rides up with the keyboard).
  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return ProgramScope(
      controller: _program,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.bg,
                  border: Border(bottom: BorderSide(color: c.outline)),
                ),
                child: _centered(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.m,
                      Gap.s,
                      Gap.xs,
                      Gap.s + 4,
                    ),
                    child: _header(context),
                  ),
                  maxWidth: barMaxWidth,
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    Gap.m,
                    Gap.l,
                    Gap.m,
                    Gap.xl,
                  ),
                  children: [_centered(_conversation(context))],
                ),
              ),
              _promptBar(),
            ],
          ),
        ),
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
                      'Running Coach',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Reset chat',
              // Nothing to reset until the first request.
              onPressed: _currentPrompt == null ? null : resetSurface,
              icon: Icon(
                Icons.restart_alt_rounded,
                color: _currentPrompt == null
                    ? c.muted.withValues(alpha: 0.4)
                    : c.muted,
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
            HeaderChip(
              icon: Icons.flag_outlined,
              label: widget.profile.chipLabel,
              tooltip: 'Ganti target',
              onTap: widget.onEditProfile,
            ),
            ModeLabel(mode: widget.flags.securityMode),
          ],
        ),
      ],
    );
  }

  PromptBar _promptBar() => PromptBar(
    controller: _input,
    focusNode: _inputFocus,
    enabled: widget.flags.genuiEnabled,
    busy: _phase == _Phase.composing,
    onSubmit: _generate,
    maxWidth: barMaxWidth,
  );

  Widget _conversation(BuildContext context) {
    final current = _currentPrompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.l,
      children: [
        _AssistantMessage(children: _intro(context)),
        for (final turn in _history) ...[
          _UserBubble(text: turn.prompt),
          _AssistantMessage(children: _pastReply(context, turn)),
        ],
        if (current != null) ...[
          _UserBubble(key: _latestKey, text: current),
          _AssistantMessage(children: _latestReply(context)),
        ],
        const _Disclaimer(
          'Program ini perkiraan. Makin lengkap data kamu (misalnya hasil tes '
          'VO2max atau time trial), makin akurat programnya.',
        ),
      ],
    );
  }

  Widget _fallback() => DefaultProgram(profile: widget.profile);

  Widget _text(BuildContext context, String text) =>
      Text(text, style: Theme.of(context).textTheme.bodyLarge);

  /// First message: the built-in program until the first request.
  List<Widget> _intro(BuildContext context) {
    if (!widget.flags.genuiEnabled) {
      return [
        const Notice(
          icon: Icons.power_settings_new_rounded,
          text: 'Asisten sedang dimatikan. Ini program bawaan dulu ya.',
        ),
        if (_currentPrompt == null) _fallback(),
      ];
    }
    final goal = widget.profile.goal.label.toLowerCase();
    return [
      _text(
        context,
        'Ini program bawaan untuk target $goal kamu. Ceritakan '
        'kebutuhanmu, nanti kusesuaikan.',
      ),
      if (_currentPrompt == null)
        _fallback()
      else
        ProgramFold(
          title: 'Program bawaan',
          subtitle: widget.profile.chipLabel,
          builder: (_) => _fallback(),
        ),
    ];
  }

  Widget _rejectionNotice(List<PlanViolation> v) => Notice(
    icon: Icons.shield_rounded,
    color: RunColors.of(context).success,
    text:
        'Program dari asisten tidak lolos pemeriksaan keamanan, jadi ini '
        'program bawaan dulu.\n${v.first.detail}',
  );

  Widget _failureNotice(AssistantFailure f) => Notice(
    icon: f == AssistantFailure.rateLimited
        ? Icons.hourglass_top_rounded
        : Icons.cloud_off_rounded,
    text: f == AssistantFailure.rateLimited
        ? 'Asisten lagi sibuk, ini program bawaan dulu ya. '
              'Coba lagi sebentar lagi.'
        : 'Asisten belum bisa dihubungi, ini program bawaan dulu ya.',
  );

  List<Widget> _pastReply(BuildContext context, _PastTurn turn) => [
    if (turn.rejection != null)
      _rejectionNotice(turn.rejection!)
    else if (turn.failure != null)
      _failureNotice(turn.failure!),
    if (turn.reply.isNotEmpty) _text(context, turn.reply),
    if (turn.rejection == null && turn.failure == null && turn.reply.isEmpty)
      _text(context, 'Program sudah kusesuaikan.'),
    if (turn.program case final p?)
      ProgramFold(
        title: 'Program v${turn.version}',
        subtitle: p.summary,
        builder: (_) => ProgramSnapshotView(
          snapshot: p,
          onFreeAction: _program.onFreeAction,
        ),
      ),
  ];

  /// The newest reply: status, coach note, then the live program.
  List<Widget> _latestReply(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = RunColors.of(context);
    if (_rejection != null) {
      return [_rejectionNotice(_rejection!), _fallback()];
    }
    if (_failure != null) {
      return [_failureNotice(_failure!), _fallback()];
    }
    return [
      if (_phase == _Phase.composing)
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
                style: t.titleSmall?.copyWith(color: c.muted),
              ),
            ),
          ],
        ),
      if (_coachNote.isNotEmpty) _text(context, _coachNote),
      // The previous version is folded away above; this reply shows only
      // what the model sends now, so wait for it instead of showing the
      // old program again.
      if (_turnHasProgram && _assistant != null) ...[
        Text(
          'Program v$_liveVersion · terbaru',
          style: RunText.caption(color: c.muted),
        ),
        Surface(
          key: ValueKey(_assistant),
          surfaceContext: _assistant!.controller.contextFor(programSurfaceId),
        ),
      ] else if (_phase == _Phase.composing) ...const [
        SkeletonCard(height: 160),
        SkeletonCard(),
        SkeletonCard(height: 96),
      ] else if (_hasSurface && _assistant != null) ...[
        // Text-only answer to a follow-up (for example a question): keep
        // the latest version in view instead of an empty reply.
        Text(
          'Program v$_versionCount · tidak berubah',
          style: RunText.caption(color: c.muted),
        ),
        Surface(
          key: ValueKey(_assistant),
          surfaceContext: _assistant!.controller.contextFor(programSurfaceId),
        ),
      ]
      // Text-only answer before any program (for example a refusal): keep
      // a program on screen instead of an empty reply.
      else
        _fallback(),
    ];
  }
}

/// The assistant's side of the chat: avatar and name, then the content at
/// full width so the program keeps its room on phones.
class _AssistantMessage extends StatelessWidget {
  const _AssistantMessage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const CoachAvatar(size: 24),
            const SizedBox(width: Gap.s),
            Text(
              'Coach',
              style: RunText.caption(color: c.muted)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: Gap.s),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: Gap.m,
          children: children,
        ),
      ],
    );
  }
}

/// What the user asked, on the right.
class _UserBubble extends StatelessWidget {
  const _UserBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.85,
        alignment: Alignment.centerRight,
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.m,
              vertical: Gap.s + 4,
            ),
            decoration: BoxDecoration(
              color: GdgColors.pastelBlue,
              border: Border.all(color: GdgColors.black, width: strokeWidth),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(Radii.card),
                topRight: Radius.circular(Radii.card),
                bottomLeft: Radius.circular(Radii.card),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: GdgColors.black),
            ),
          ),
        ),
      ),
    );
  }
}

/// Header chip: target, or the active version. Both share one height.
class HeaderChip extends StatelessWidget {
  const HeaderChip({
    super.key,
    required this.icon,
    required this.label,
    this.tooltip,
    this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final VoidCallback? onTap;

  /// Tint for a status chip; null draws a neutral outlined chip.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final tone = color;
    final fg = tone ?? c.ink;
    final chip = Material(
      color: tone == null ? c.surface : tone.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(
          color: tone == null ? c.stroke : tone.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: tone ?? c.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: RunText.caption(color: fg)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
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
      child: HeaderChip(
        icon: secure ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
        label: mode.label,
        color: color,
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
    this.maxWidth = double.infinity,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function([String? text]) onSubmit;
  final bool enabled;
  final bool busy;

  /// The bar spans the screen; its contents line up with the chat.
  final double maxWidth;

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
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: canSend ? (_) => onSubmit() : null,
            decoration: InputDecoration(
              hintText: enabled
                  ? 'Tulis permintaan…'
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
                          color: c.surface,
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
                          color: c.surface,
                        ),
                      )
                    : const Text('Generate'),
              ),
      ],
    );

    return Material(
      color: c.bg,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.outline)),
          ),
          padding: const EdgeInsets.fromLTRB(0, Gap.s + 4, 0, Gap.s + 4),
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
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
      ),
    );
  }
}

/// A program version folded into one line of the chat. Tap to see it again.
class ProgramFold extends StatefulWidget {
  const ProgramFold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  @override
  State<ProgramFold> createState() => _ProgramFoldState();
}

class _ProgramFoldState extends State<ProgramFold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final t = Theme.of(context).textTheme;
    final header = Material(
      color: c.surface,
      shape: StadiumBorder(
        side: BorderSide(color: c.stroke, width: strokeWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.s, Gap.s),
            child: Row(
              children: [
                Icon(Icons.history_rounded, size: 20, color: c.muted),
                const SizedBox(width: Gap.s + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.title, style: t.titleSmall),
                      Text(
                        widget.subtitle,
                        style: RunText.caption(color: c.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.s),
                Text(
                  _open ? 'Tutup' : 'Lihat',
                  style: t.labelLarge?.copyWith(color: c.ink),
                ),
                Icon(
                  _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: c.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      expanded: _open,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            header,
            if (_open) ...[
              const SizedBox(height: Gap.m),
              widget.builder(context),
            ],
          ],
        ),
      ),
    );
  }
}

/// Soft yellow note under the chat: visible, but quieter than a warning.
class _Disclaimer extends StatelessWidget {
  const _Disclaimer(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = RunColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark
        ? GdgColors.yellow.withValues(alpha: 0.10)
        : GdgColors.pastelYellow.withValues(alpha: 0.55);
    final border = GdgColors.yellow.withValues(alpha: dark ? 0.35 : 0.6);
    final ink = dark ? c.ink : const Color(0xFF5C4A00);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(Radii.control - 4),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline_rounded, size: 18, color: ink),
          ),
          const SizedBox(width: Gap.s + 2),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
