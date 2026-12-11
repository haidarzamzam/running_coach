import 'package:flutter/material.dart';

import '../data/workouts.dart';

/// Indonesian day names, Monday first.
const dayShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const dayLong = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// Parses a day from model output: "Senin", "sen", "Monday", "1".
/// Returns 0..6 (Monday first) or null.
int? parseDay(Object? raw) {
  if (raw is num) {
    final i = raw.toInt();
    if (i >= 1 && i <= 7) return i - 1;
    return null;
  }
  final v = (raw?.toString() ?? '').trim().toLowerCase();
  if (v.isEmpty) return null;
  final n = int.tryParse(v);
  if (n != null) return parseDay(n);
  const en = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  for (var i = 0; i < 7; i++) {
    if (v.startsWith(dayShort[i].toLowerCase()) || v.startsWith(en[i])) {
      return i;
    }
  }
  if (v.startsWith('jum') || v.startsWith('jm')) return 4;
  return null;
}

int todayIndex() => DateTime.now().weekday - 1;

/// What the program surface needs from the app, without the catalog having
/// to know about screens: scroll-to-day, which components just changed, and
/// how to start a workout.
class ProgramScope extends InheritedWidget {
  const ProgramScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ProgramController controller;

  static ProgramController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ProgramScope>()
      ?.controller;

  @override
  bool updateShouldNotify(ProgramScope oldWidget) =>
      controller != oldWidget.controller;
}

typedef StartWorkoutCallback =
    void Function(BuildContext context, Workout workout);

class ProgramController extends ChangeNotifier {
  ProgramController({this.onStartWorkout});

  /// Opens the workout. Set by the home screen.
  StartWorkoutCallback? onStartWorkout;

  final Map<int, GlobalKey> _dayKeys = {};
  Set<String> _changed = const {};

  /// Component IDs replaced by the last partial update.
  Set<String> get changedIds => _changed;

  GlobalKey keyForDay(int day) => _dayKeys.putIfAbsent(day, GlobalKey.new);

  void scrollToDay(int day) {
    final ctx = _dayKeys[day]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.1,
    );
  }

  void markChanged(Set<String> ids) {
    _changed = ids;
    notifyListeners();
  }

  void clear() {
    _changed = const {};
    _dayKeys.clear();
    notifyListeners();
  }
}
