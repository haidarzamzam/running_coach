import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';

import 'config/flags.dart';
import 'data/user_profile.dart';
import 'firebase_options.dart';
import 'screens/onboarding_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase init failed, running offline: $e');
  }

  final flags = AppFlags(
    remoteConfig: firebaseReady ? FirebaseRemoteConfig.instance : null,
  );
  await flags.init();
  final profile = await ProfileStore.load();

  runApp(
    RunningCoachApp(
      flags: flags,
      firebaseReady: firebaseReady,
      initialProfile: profile,
    ),
  );
}

class RunningCoachApp extends StatefulWidget {
  const RunningCoachApp({
    super.key,
    required this.flags,
    this.firebaseReady = true,
    this.initialProfile,
  });

  final AppFlags flags;
  final bool firebaseReady;

  /// Null shows onboarding first.
  final UserProfile? initialProfile;

  @override
  State<RunningCoachApp> createState() => _RunningCoachAppState();
}

class _RunningCoachAppState extends State<RunningCoachApp> {
  late UserProfile? _profile = widget.initialProfile;

  /// Optional text scale for testing large fonts: --dart-define=TEXT_SCALE=2
  static final _textScale = double.tryParse(
    const String.fromEnvironment('TEXT_SCALE'),
  );

  void _saveProfile(UserProfile p) {
    setState(() => _profile = p);
    ProfileStore.save(p);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return MaterialApp(
      title: 'Asisten Latihan',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      builder: _textScale == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(_textScale!)),
              child: child!,
            ),
      home: profile == null
          ? OnboardingScreen(onDone: _saveProfile)
          : Scaffold(body: Center(child: Text(profile.chipLabel))),
    );
  }
}
