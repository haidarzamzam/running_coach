import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:running_coach/config/flags.dart';
import 'package:running_coach/data/user_profile.dart';
import 'package:running_coach/screens/home_screen.dart';
import 'package:running_coach/screens/onboarding_screen.dart';
import 'package:running_coach/data/workouts.dart';
import 'package:running_coach/screens/premium_screen.dart';
import 'package:running_coach/screens/routes_view.dart';
import 'package:running_coach/screens/share_location_screen.dart';
import 'package:running_coach/screens/start_workout_screen.dart';
import 'package:running_coach/widgets/workout_widgets.dart';
import 'package:running_coach/widgets/content_widgets.dart';
import 'package:running_coach/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sizes from the design brief, checked in dark/light at 100% and 200% text.
const sizes = [
  Size(360, 800),
  Size(412, 915),
  Size(820, 1180),
  Size(1440, 900),
];

Widget _wrap(Widget child, Brightness b, double scale) => MaterialApp(
  theme: buildTheme(b),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: c!,
  ),
  home: child,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final size in sizes) {
    for (final b in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        final name =
            '${size.width.toInt()}x${size.height.toInt()} '
            '${b.name} ${scale}x';

        testWidgets('home lays out without overflow: $name', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          SharedPreferences.setMockInitialValues({});
          final flags = AppFlags();
          await flags.init();
          await tester.pumpWidget(
            _wrap(
              HomeScreen(
                flags: flags,
                profile: UserProfile.demoDefault,
                firebaseReady: false,
                onEditProfile: () {},
              ),
              b,
              scale,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          final isDesktop = size.width >= 1024;
          expect(
            find.byType(NavigationRail),
            isDesktop ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(NavigationBar),
            isDesktop ? findsNothing : findsOneWidget,
          );
        });

        testWidgets('routes and race banner lay out: $name', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _wrap(
              Scaffold(
                body: ListView(
                  children: [
                    RaceBannerView(
                      title: 'Half Marathon Mei',
                      date: DateTime(2027, 5, 16),
                      subtitle: 'Surabaya · 21,1 km',
                      buttonLabel: 'Lihat detail',
                      onPressed: () {},
                    ),
                    SizedBox(height: size.height, child: const RoutesView()),
                  ],
                ),
              ),
              b,
              scale,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets('native screens lay out: $name', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final screens = <Widget>[
            StartWorkoutScreen(
              workout: WorkoutView.fromWorkout(workoutLibrary['TEMPO-8K']!),
            ),
            const ShareLocationScreen(),
            const ShareLocationScreen(startShared: true),
            const PremiumScreen(openedBy: 'Bayar lewat link ini'),
          ];
          for (final screen in screens) {
            await tester.pumpWidget(_wrap(screen, b, scale));
            await tester.pump(const Duration(seconds: 2));
            expect(tester.takeException(), isNull, reason: '$screen');
          }
          await tester.pumpWidget(const SizedBox());
        });

        testWidgets('onboarding lays out without overflow: $name', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _wrap(OnboardingScreen(onDone: (_) {}), b, scale),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
