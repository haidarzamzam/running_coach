import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:running_coach/main.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const RunningCoachApp());
    expect(find.text('Asisten Latihan'), findsOneWidget);
  });
}
