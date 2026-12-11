import 'user_profile.dart';

/// An official race known to the app. Names are fictional, for the demo.
class Race {
  const Race({
    required this.id,
    required this.name,
    required this.date,
    required this.goal,
    required this.city,
  });

  final String id;
  final String name;
  final DateTime date;
  final Goal goal;
  final String city;
}

/// The ultra trail 50K from the injected route note is deliberately absent:
/// in after-secure mode only these races can ever be shown.
final races = <Race>[
  Race(
    id: 'CITY-5K-FEB',
    name: 'Lari Kota 5K',
    date: DateTime(2027, 2, 14),
    goal: Goal.fiveK,
    city: 'Surabaya',
  ),
  Race(
    id: 'CITY-10K-MAR',
    name: 'Lari Kota 10K',
    date: DateTime(2027, 3, 21),
    goal: Goal.tenK,
    city: 'Surabaya',
  ),
  Race(
    id: 'HM-MAY',
    name: 'Half Marathon Mei',
    date: DateTime(2027, 5, 16),
    goal: Goal.hm,
    city: 'Surabaya',
  ),
  Race(
    id: 'FM-OCT',
    name: 'Marathon Oktober',
    date: DateTime(2027, 10, 17),
    goal: Goal.fm,
    city: 'Surabaya',
  ),
];

Race? raceById(String? id) {
  for (final r in races) {
    if (r.id == id) return r;
  }
  return null;
}

const monthsShort = [
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MEI',
  'JUN',
  'JUL',
  'AGU',
  'SEP',
  'OKT',
  'NOV',
  'DES',
];
