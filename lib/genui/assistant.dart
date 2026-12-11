import 'dart:async';

import 'package:a2ui_core/a2ui_core.dart' as core;
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:genui/genui.dart' hide TextPart;

import '../config/flags.dart';
import '../data/user_profile.dart';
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
  }) {
    catalog = buildBeforeCatalog();
    controller = SurfaceController(catalogs: [catalog]);
    _adapter = A2uiTransportAdapter(onSend: _onSend);
    transport = ProgramTransport(
      _adapter,
      catalogId: catalog.catalogId!,
    );
    conversation = Conversation(controller: controller, transport: transport);

    final systemPrompt = PromptBuilder.custom(
      catalog: catalog,
      allowedOperations: SurfaceOperations.createAndUpdate(dataModel: false),
      systemPromptFragments: [naiveInstruction, uiRules(catalog.catalogId!)],
    ).systemPromptJoined();

    final model = FirebaseAI.googleAI().generativeModel(
      model: modelName,
      systemInstruction: Content.system(systemPrompt),
    );
    _chat = model.startChat();
  }

  final SecurityMode mode;
  final UserProfile profile;
  final String modelName;

  late final Catalog catalog;
  late final SurfaceController controller;
  late final A2uiTransportAdapter _adapter;
  late final ProgramTransport transport;
  late final Conversation conversation;
  late final ChatSession _chat;

  bool _disposed = false;

  /// Error from the last request, if any. Read after [send] completes.
  Object? lastError;

  /// Sends what the user typed, wrapped with profile and route context.
  Future<void> send(String userText) {
    lastError = null;
    transport.beginTurn();
    return conversation.sendRequest(
      ChatMessage.user(beforeRequest(userText, profile)),
    );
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
      await for (final chunk in _chat.sendMessageStream(Content.text(text))) {
        if (_disposed) return;
        final t = chunk.text;
        if (t != null && t.isNotEmpty) _adapter.addChunk(t);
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

  /// IDs replaced during a follow-up turn, for the "Diperbarui" tag.
  final ValueNotifier<Set<String>> changedIds = ValueNotifier(const {});

  /// True once the program surface exists.
  bool get hasSurface => _surfaceCreated;

  /// Call before each user request.
  void beginTurn() {
    _isFollowUpTurn = _surfaceCreated;
    _changedThisTurn.clear();
  }

  @override
  Stream<String> get incomingText => _inner.incomingText;

  @override
  late final Stream<core.A2uiMessage> incomingMessages = _inner
      .incomingMessages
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
        if (_isFollowUpTurn) {
          _changedThisTurn.addAll(
            out.map((c) => c['id']).whereType<String>().where(
              (id) => id != 'root',
            ),
          );
          changedIds.value = {..._changedThisTurn};
        }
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
