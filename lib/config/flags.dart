import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SecurityMode {
  beforeSecure('Sebelum Secure'),
  afterSecure('Sesudah Secure');

  const SecurityMode(this.label);
  final String label;
}

/// Where the active value of a flag came from, shown in the demo panel.
enum FlagSource {
  panel('Panel Demo'),
  remoteConfig('Remote Config'),
  build('Nilai build');

  const FlagSource(this.label);
  final String label;
}

/// Default Gemini model when Remote Config `gemini_model` is empty.
/// Same default model the firebase_ai 5.2.0 package uses in its example app.
const defaultGeminiModel = 'gemini-3.5-flash-lite';

SecurityMode buildSecurityMode() {
  const fromBuild = String.fromEnvironment('MODE', defaultValue: 'before');
  return fromBuild == 'after'
      ? SecurityMode.afterSecure
      : SecurityMode.beforeSecure;
}

/// Priority: Demo panel > Remote Config > build value.
SecurityMode resolveSecurityMode({
  required SecurityMode? panelChoice,
  required bool? remoteSecureMode,
}) {
  if (panelChoice != null) return panelChoice;
  if (remoteSecureMode != null) {
    return remoteSecureMode
        ? SecurityMode.afterSecure
        : SecurityMode.beforeSecure;
  }
  return buildSecurityMode();
}

/// Reads `genui_enabled`, `secure_mode` and `gemini_model` from Remote Config
/// (with real-time updates) and lets the demo panel override them locally.
class AppFlags extends ChangeNotifier {
  AppFlags({FirebaseRemoteConfig? remoteConfig}) : _rc = remoteConfig;

  static const _kPanelMode = 'panel.securityMode';
  static const _kPanelGenui = 'panel.genuiEnabled';
  static const _kTheme = 'panel.themeMode';

  final FirebaseRemoteConfig? _rc;
  StreamSubscription<RemoteConfigUpdate>? _rcSub;

  SecurityMode? _panelMode;
  bool? _panelGenuiEnabled;
  bool? _remoteSecureMode;
  bool? _remoteGenuiEnabled;
  String? _remoteModel;
  ThemeMode _themeMode = ThemeMode.light;

  /// Light by default; the header toggle and the demo panel switch it.
  ThemeMode get themeMode => _themeMode;

  SecurityMode get securityMode => resolveSecurityMode(
    panelChoice: _panelMode,
    remoteSecureMode: _remoteSecureMode,
  );

  FlagSource get securityModeSource => _panelMode != null
      ? FlagSource.panel
      : _remoteSecureMode != null
      ? FlagSource.remoteConfig
      : FlagSource.build;

  bool get isSecure => securityMode == SecurityMode.afterSecure;

  bool get genuiEnabled => _panelGenuiEnabled ?? _remoteGenuiEnabled ?? true;

  FlagSource get genuiEnabledSource => _panelGenuiEnabled != null
      ? FlagSource.panel
      : _remoteGenuiEnabled != null
      ? FlagSource.remoteConfig
      : FlagSource.build;

  String get geminiModel {
    final m = _remoteModel?.trim();
    return (m == null || m.isEmpty) ? defaultGeminiModel : m;
  }

  bool get hasPanelOverrides =>
      _panelMode != null || _panelGenuiEnabled != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(_kPanelMode);
    _panelMode = mode == null
        ? null
        : SecurityMode.values.firstWhere(
            (m) => m.name == mode,
            orElse: () => SecurityMode.beforeSecure,
          );
    _panelGenuiEnabled = prefs.getBool(_kPanelGenui);
    _themeMode = prefs.getString(_kTheme) == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;

    final rc = _rc;
    if (rc == null) return;
    try {
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 8),
          // Short on purpose so console changes show up quickly on stage.
          minimumFetchInterval: const Duration(seconds: 10),
        ),
      );
      await rc.setDefaults(const {
        'genui_enabled': true,
        'secure_mode': false,
        'gemini_model': '',
      });
      // Do not block app start on a slow venue network.
      await rc.fetchAndActivate().timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('Remote Config fetch failed, using defaults: $e');
    }
    _readRemote();
    _rcSub = rc.onConfigUpdated.listen((_) async {
      await rc.activate();
      _readRemote();
      notifyListeners();
    }, onError: (Object e) => debugPrint('Remote Config listener error: $e'));
  }

  void _readRemote() {
    final rc = _rc;
    if (rc == null) return;
    bool isRemote(String key) =>
        rc.getValue(key).source == ValueSource.valueRemote;
    _remoteSecureMode = isRemote('secure_mode')
        ? rc.getBool('secure_mode')
        : null;
    _remoteGenuiEnabled = isRemote('genui_enabled')
        ? rc.getBool('genui_enabled')
        : null;
    _remoteModel = isRemote('gemini_model')
        ? rc.getString('gemini_model')
        : null;
  }

  Future<void> setPanelMode(SecurityMode mode) async {
    _panelMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPanelMode, mode.name);
  }

  Future<void> setPanelGenuiEnabled(bool enabled) async {
    _panelGenuiEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPanelGenui, enabled);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, mode == ThemeMode.light ? 'light' : 'dark');
  }

  /// Drops the panel's choices so Remote Config / build values apply again.
  Future<void> clearPanelOverrides() async {
    _panelMode = null;
    _panelGenuiEnabled = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPanelMode);
    await prefs.remove(_kPanelGenui);
  }

  @override
  void dispose() {
    _rcSub?.cancel();
    super.dispose();
  }
}
