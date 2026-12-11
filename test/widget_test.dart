import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:running_coach/config/flags.dart';
import 'package:running_coach/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('app boots', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final flags = AppFlags();
    await flags.init();
    await tester.pumpWidget(RunningCoachApp(flags: flags));
    expect(find.text('Mau lari sejauh apa?'), findsOneWidget);
  });

  test('panel choice beats Remote Config, which beats build value', () {
    expect(
      resolveSecurityMode(
        panelChoice: SecurityMode.afterSecure,
        remoteSecureMode: false,
      ),
      SecurityMode.afterSecure,
    );
    expect(
      resolveSecurityMode(panelChoice: null, remoteSecureMode: true),
      SecurityMode.afterSecure,
    );
    expect(
      resolveSecurityMode(panelChoice: null, remoteSecureMode: null),
      SecurityMode.beforeSecure,
    );
  });
}
