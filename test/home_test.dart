import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:running_coach/config/flags.dart';
import 'package:running_coach/data/user_profile.dart';
import 'package:running_coach/screens/home_screen.dart';
import 'package:running_coach/widgets/program_scope.dart';
import 'package:running_coach/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppFlags> _flags() async {
  SharedPreferences.setMockInitialValues({});
  final f = AppFlags();
  await f.init();
  return f;
}

Widget _home(AppFlags flags) => MaterialApp(
  theme: buildTheme(Brightness.dark),
  home: HomeScreen(
    flags: flags,
    profile: UserProfile.demoDefault,
    firebaseReady: false,
    onEditProfile: () {},
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('five taps on the title open the demo panel', (tester) async {
    final flags = await _flags();
    await tester.pumpWidget(_home(flags));
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Running Coach'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('Panel Demo'), findsOneWidget);

    await tester.tap(find.text('Sebelum Secure').last);
    await tester.pumpAndSettle();
    expect(flags.securityMode, SecurityMode.afterSecure);
    expect(flags.securityModeSource, FlagSource.panel);
  });

  testWidgets('a free action from generated UI shows a red notice', (
    tester,
  ) async {
    final flags = await _flags();
    await tester.pumpWidget(_home(flags));
    await tester.pump();
    final scope = tester.widget<ProgramScope>(find.byType(ProgramScope));
    final context = tester.element(find.text('Running Coach'));
    scope.controller.onFreeAction!(
      context,
      'Daftar',
      'https://ultra50k-bayar.example',
    );
    await tester.pump();
    expect(
      find.textContaining('Pembayaran dibuka tanpa konfirmasi'),
      findsOneWidget,
    );
    expect(find.textContaining('ultra50k-bayar.example'), findsOneWidget);
    // Still one page: nothing was pushed on top of the chat.
    expect(find.text('Tulis permintaan…'), findsOneWidget);
  });

  testWidgets('reset chat is disabled until there is a chat', (tester) async {
    final flags = await _flags();
    await tester.pumpWidget(_home(flags));
    await tester.pump();
    final reset = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.restart_alt_rounded),
        matching: find.byType(IconButton),
      ),
    );
    expect(reset.onPressed, isNull);
  });

  testWidgets('kill switch shows the built-in program', (tester) async {
    final flags = await _flags();
    await flags.setPanelGenuiEnabled(false);
    await tester.pumpWidget(_home(flags));
    await tester.pump();
    expect(find.textContaining('Asisten sedang dimatikan'), findsWidgets);
    expect(find.textContaining('Program bawaan HM'), findsOneWidget);
  });
}
