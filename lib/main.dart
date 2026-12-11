import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';

import 'config/flags.dart';
import 'firebase_options.dart';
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

  runApp(RunningCoachApp(flags: flags, firebaseReady: firebaseReady));
}

class RunningCoachApp extends StatelessWidget {
  const RunningCoachApp({
    super.key,
    required this.flags,
    this.firebaseReady = true,
  });

  final AppFlags flags;
  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asisten Latihan',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      home: const Scaffold(body: Center(child: Text('Asisten Latihan'))),
    );
  }
}
