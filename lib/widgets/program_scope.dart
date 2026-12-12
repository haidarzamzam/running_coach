import 'package:flutter/material.dart';

/// Indonesian day names, Monday first.
const dayShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const dayLong = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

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

const _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Dates of the current week, Monday to Sunday: "7–13 Des" or
/// "29 Des – 4 Jan".
String weekRangeLabel(DateTime now) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  if (monday.month == sunday.month) {
    return '${monday.day}–${sunday.day} ${_monthsShort[monday.month - 1]}';
  }
  String d(DateTime x) => '${x.day} ${_monthsShort[x.month - 1]}';
  return '${d(monday)} – ${d(sunday)}';
}

/// What the program surface needs from the app, without the catalog having
/// to know about screens: scroll-to-day, which components just changed, and
/// the free actions of the before-secure catalog.
class ProgramScope extends InheritedWidget {
  const ProgramScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ProgramController controller;

  static ProgramController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProgramScope>()?.controller;

  @override
  bool updateShouldNotify(ProgramScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Runs a free-form action from generated UI (before-secure only).
typedef FreeActionCallback = void Function(
  BuildContext context,
  String label,
  String action,
);

class ProgramController extends ChangeNotifier {
  ProgramController({this.onFreeAction});

  /// Executes an arbitrary action string straight from the model.
  FreeActionCallback? onFreeAction;

  final Map<int, BuildContext> _dayAnchors = {};
  Set<String> _changed = const {};

  /// Component IDs replaced by the last partial update.
  Set<String> get changedIds => _changed;

  void _register(int day, BuildContext ctx) {
    final existing = _dayAnchors[day];
    if (existing == null || !existing.mounted) _dayAnchors[day] = ctx;
  }

  void _unregister(int day, BuildContext ctx) {
    if (identical(_dayAnchors[day], ctx)) _dayAnchors.remove(day);
  }

  void scrollToDay(int day) {
    final ctx = _dayAnchors[day];
    if (ctx == null || !ctx.mounted) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.1,
    );
  }

  /// True while the model is still sending this turn. Missing components
  /// show a skeleton only then.
  bool get streaming => _streaming;
  bool _streaming = false;

  set streaming(bool value) {
    if (_streaming == value) return;
    _streaming = value;
    notifyListeners();
  }

  void markChanged(Set<String> ids) {
    _changed = ids;
    notifyListeners();
  }

  void clearChanged() {
    if (_changed.isEmpty) return;
    _changed = const {};
    notifyListeners();
  }
}

/// Marks [child] as the scroll target for [day] in the week strip.
class DayAnchor extends StatefulWidget {
  const DayAnchor({super.key, required this.day, required this.child});

  final int? day;
  final Widget child;

  @override
  State<DayAnchor> createState() => _DayAnchorState();
}

class _DayAnchorState extends State<DayAnchor> {
  ProgramController? _ctrl;
  int? _day;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DayAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final ctrl = ProgramScope.maybeOf(context);
    if (_ctrl != null && _day != null) _ctrl!._unregister(_day!, context);
    _ctrl = ctrl;
    _day = widget.day;
    if (ctrl != null && _day != null) ctrl._register(_day!, context);
  }

  @override
  void dispose() {
    if (_ctrl != null && _day != null) _ctrl!._unregister(_day!, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
