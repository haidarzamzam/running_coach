import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

void main() {
  runApp(const RunningCoachApp());
}

class RunningCoachApp extends StatelessWidget {
  const RunningCoachApp({super.key});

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
