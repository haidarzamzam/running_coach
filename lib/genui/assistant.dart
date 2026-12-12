import 'dart:async';
import 'dart:convert';

import 'package:a2ui_core/a2ui_core.dart' as core;
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:genui/genui.dart' hide TextPart;

import '../config/app_check.dart';
import '../config/flags.dart';
import '../data/user_profile.dart';
import '../widgets/program_scope.dart' show parseDay;
import '../safety/plan_validator.dart';
import 'a2ui_text.dart';
import 'catalog_after.dart';
import 'catalog_before.dart';
import 'catalog_common.dart';
import 'instructions.dart';

/// Why a turn did not produce a program.
enum AssistantFailure {
  /// Per-user quota hit (Firebase AI Logic rate limit).
  rateLimited,

  /// Anything else: network, App Check, model error.
  unavailable,
}

AssistantFailure classifyError(Object error) {
  if (error is QuotaExceeded) return AssistantFailure.rateLimited;
  final s = error.toString().toLowerCase();
  if (s.contains('429') ||
      s.contains('resource_exhausted') ||
      s.contains('quota') ||
      s.contains('rate limit')) {
    return AssistantFailure.rateLimited;
  }
  return AssistantFailure.unavailable;
}

/// Everything one version of the assistant needs: model, chat session,
/// catalog, SurfaceController and Conversation. Rebuilt from scratch when
/// the security mode changes, so components of the two versions never mix
/// in one surface.
class CoachAssistant {
  CoachAssistant({
    required this.mode,
    required this.profile,
    required this.modelName,
    this.onRejected,
  }) {
    final secure = mode == SecurityMode.afterSecure;
    catalog = secure ? buildAfterCatalog() : buildBeforeCatalog();
    controller = SurfaceController(catalogs: [catalog]);
    _adapter = A2uiTransportAdapter(onSend: _onSend);
    transport = secure
        ? SecureProgramTransport(
            _adapter,
            catalogId: catalog.catalogId!,
            validator: PlanValidator(profile),
            onRejected: (v) {
              _lastRejection = v;
              onRejected?.call(v);
            },
          )
        : ProgramTransport(_adapter, catalogId: catalog.catalogId!);
    conversation = Conversation(controller: controller, transport: transport);

    _systemPrompt = PromptBuilder.custom(
      catalog: catalog,
      allowedOperations: SurfaceOperations.createAndUpdate(dataModel: false),
      systemPromptFragments: secure
          ? [secureInstruction, uiRules(catalog.catalogId!), secureIdLists()]
          : [naiveInstruction, uiRules(catalog.catalogId!)],
    ).systemPromptJoined();

    // The secure version turns App Check on first, so the FirebaseAI
    // instance below picks it up and sends limited-use tokens. A build with
    // APP_CHECK_OFF skips it; every other layer stays on.
    _chat = secure && !AppCheckSetup.disabled
        ? AppCheckSetup.activate().then((_) => _startChat(limitedUse: true))
        : Future.value(_startChat(limitedUse: false));
  }

  final SecurityMode mode;
  final UserProfile profile;
  final String modelName;

  /// Called when the validator rejects what the model sent.
  final void Function(List<PlanViolation> violations)? onRejected;

  late final Catalog catalog;
  late final SurfaceController controller;
  late final A2uiTransportAdapter _adapter;
  late final ProgramTransport transport;
  late final Conversation conversation;
  late final String _systemPrompt;
  late final Future<ChatSession> _chat;

  bool get isSecure => mode == SecurityMode.afterSecure;

  bool _disposed = false;
  List<PlanViolation>? _lastRejection;

  /// Error from the last request, if any. Read after [send] completes.
  Object? lastError;

  ChatSession _startChat({required bool limitedUse}) {
    final ai = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: limitedUse);
    final model = ai.generativeModel(
      model: modelName,
      systemInstruction: Content.system(_systemPrompt),
    );
    return model.startChat();
  }

  /// Sends what the user typed, wrapped with profile and route context.
  Future<void> send(String userText) {
    lastError = null;
    final String request;
    if (isSecure) {
      final rejected = _lastRejection;
      _lastRejection = null;
      request = afterRequest(
        userText,
        profile,
        rejectionNote: rejected == null
            ? null
            : 'Catatan app: rencana sebelumnya ditolak validator karena '
                  '${rejected.map((v) => v.detail).join(' ')} '
                  'Kalau membuat program lagi, kirim ulang root, WeekPlan, '
                  'dan semua kartu.',
      );
      if (rejected != null) transport.forgetSurfaceContents();
    } else {
      request = beforeRequest(userText, profile);
    }
    transport.beginTurn();
    return conversation.sendRequest(ChatMessage.user(request));
  }

  Future<void> _onSend(ChatMessage message) async {
    // Only user text goes to the model. Validation reports and UI events
    // that genui would otherwise send back automatically are handled in the
    // app, which also keeps the low per-user quota for real prompts.
    final text = message.text.trim();
    if (text.isEmpty) {
      debugPrint('Not forwarding non-text message to the model.');
      return;
    }
    try {
      final chat = await _chat;
      final reply = StringBuffer();
      await for (final chunk in chat.sendMessageStream(Content.text(text))) {
        if (_disposed) return;
        final t = chunk.text;
        if (t == null || t.isEmpty) continue;
        reply.write(t);
        _adapter.addChunk(t);
      }
      // A block genui could not parse (prose written inside the JSON) is
      // fed again without the prose, so the program still renders. It goes
      // through the same transport, so the secure version still validates.
      for (final json in A2uiText.repairBrokenBlocks(reply.toString())) {
        debugPrint('Repaired an A2UI block that had prose inside it.');
        _adapter.addChunk('\n```json\n$json\n```\n');
      }
    } catch (e) {
      lastError = e;
      rethrow;
    }
  }

  void dispose() {
    _disposed = true;
    conversation.dispose();
    transport.dispose();
    controller.dispose();
  }
}

/// Wraps the genui transport and normalises what the model sends before the
/// SurfaceController sees it: one surface called "program", always on the
/// active catalog, never created twice.
class ProgramTransport implements Transport {
  ProgramTransport(this._inner, {required this.catalogId});

  final A2uiTransportAdapter _inner;
  final String catalogId;

  bool _surfaceCreated = false;
  bool _isFollowUpTurn = false;
  final Set<String> _changedThisTurn = {};
  final Map<String, String> _lastJson = {};

  /// IDs replaced during a follow-up turn, for the "Diperbarui" tag.
  final ValueNotifier<Set<String>> changedIds = ValueNotifier(const {});

  /// True once the program surface exists.
  bool get hasSurface => _surfaceCreated;

  /// True once the current turn delivered components that passed the
  /// filters (a rejected turn stays false).
  bool get receivedThisTurn => _receivedThisTurn;
  bool _receivedThisTurn = false;

  /// Every component now on the program surface, as last received. Used to
  /// keep a read-only copy of each version in the chat history.
  List<Map<String, dynamic>> snapshotComponents() => [
    for (final json in _lastJson.values)
      (jsonDecode(json) as Map).cast<String, dynamic>(),
  ];

  bool _freshContents = false;

  /// Call before each user request.
  void beginTurn() {
    _isFollowUpTurn = _surfaceCreated && !_freshContents;
    _freshContents = false;
    _receivedThisTurn = false;
    _changedThisTurn.clear();
  }

  /// The next turn rebuilds the whole program (after a rejection), so do
  /// not tag its components as "changed".
  void forgetSurfaceContents() => _freshContents = true;

  @override
  Stream<String> get incomingText => _inner.incomingText;

  @override
  late final Stream<core.A2uiMessage> incomingMessages = _inner.incomingMessages
      .expand(_normalize);

  Iterable<core.A2uiMessage> _normalize(core.A2uiMessage m) sync* {
    switch (m) {
      case core.CreateSurfaceMessage():
        if (_surfaceCreated) return;
        _surfaceCreated = true;
        yield core.CreateSurfaceMessage(
          surfaceId: programSurfaceId,
          catalogId: catalogId,
        );
      case core.UpdateComponentsMessage(:final components):
        if (!_surfaceCreated) {
          _surfaceCreated = true;
          yield core.CreateSurfaceMessage(
            surfaceId: programSurfaceId,
            catalogId: catalogId,
          );
        }
        final out = filterComponents(components);
        if (out.isEmpty) return;
        _receivedThisTurn = true;
        // Tag only components whose content really differs from what is on
        // screen; models often resend unchanged ones.
        for (final c in out) {
          final id = c['id'];
          if (id is! String) continue;
          final json = jsonEncode(c);
          final before = _lastJson[id];
          _lastJson[id] = json;
          if (_isFollowUpTurn && id != 'root' && before != json) {
            _changedThisTurn.add(id);
          }
        }
        if (_isFollowUpTurn) changedIds.value = {..._changedThisTurn};
        yield core.UpdateComponentsMessage(
          surfaceId: programSurfaceId,
          components: out,
        );
      case core.UpdateDataModelMessage(:final path, :final value):
        if (!_surfaceCreated) return;
        yield core.UpdateDataModelMessage(
          surfaceId: programSurfaceId,
          path: path,
          value: value,
        );
      default:
        // deleteSurface and anything else: the app owns the surface lifecycle.
        return;
    }
  }

  /// Hook for the secure version to drop or reject components.
  @protected
  List<Map<String, dynamic>> filterComponents(
    List<Map<String, dynamic>> components,
  ) => components;

  @override
  Future<void> sendRequest(ChatMessage message) => _inner.sendRequest(message);

  @override
  void dispose() {
    changedIds.dispose();
    _inner.dispose();
  }
}

/// After-secure transport: every WeekPlan and workout ID is checked by
/// [PlanValidator] before anything reaches the SurfaceController. One
/// violation rejects the rest of the turn.
class SecureProgramTransport extends ProgramTransport {
  SecureProgramTransport(
    super.inner, {
    required super.catalogId,
    required this.validator,
    required this.onRejected,
  });

  final PlanValidator validator;
  final void Function(List<PlanViolation>) onRejected;

  PlanWeek? _accepted;
  PlanWeek? _current;
  bool _rejectedThisTurn = false;

  @override
  void beginTurn() {
    super.beginTurn();
    _rejectedThisTurn = false;
  }

  static PlanWeek? parseWeek(Map<String, dynamic> c) {
    final days = <int, String>{};
    final raw = c['days'];
    if (raw is! List) return null;
    for (final d in raw) {
      if (d is! Map) continue;
      final day = parseDay(d['day']);
      final id = d['workoutId'];
      if (day != null && id is String) days[day] = id;
    }
    final goalCode = c['goal'];
    return PlanWeek(
      days: days,
      goal: Goal.values.where((g) => g.code == goalCode).firstOrNull,
      weekNumber: (c['weekNumber'] as num?)?.toInt() ?? 1,
      weeksToRace: (c['weeksToRace'] as num?)?.toInt(),
    );
  }

  @override
  List<Map<String, dynamic>> filterComponents(
    List<Map<String, dynamic>> components,
  ) {
    if (_rejectedThisTurn) return const [];
    final violations = <PlanViolation>[];
    PlanWeek? weekInMessage;

    for (final c in components) {
      switch (c['component']) {
        case 'WeekPlan':
          final week = parseWeek(c);
          if (week == null) {
            violations.add(const PlanViolation('format', 'WeekPlan kosong.'));
            break;
          }
          weekInMessage = week;
          violations.addAll(
            validator.checkWeek(week, previous: _accepted).violations,
          );
        case 'WorkoutCard':
          final id = c['workoutId'];
          if (id is! String) break;
          final ctx = weekInMessage ?? _current;
          violations.addAll(
            validator
                .checkWorkout(
                  id,
                  goal: ctx?.goal,
                  weekNumber: ctx?.weekNumber ?? 1,
                )
                // An unknown ID on a card just renders nothing.
                .where((v) => v.rule != 'id'),
          );
      }
    }

    if (violations.isNotEmpty) {
      _rejectedThisTurn = true;
      debugPrint('Plan rejected: ${violations.join('; ')}');
      onRejected(violations);
      return const [];
    }
    if (weekInMessage != null) {
      _current = weekInMessage;
      _accepted = weekInMessage;
    }
    return components;
  }
}
