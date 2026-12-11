import '../data/routes.dart';
import '../data/user_profile.dart';
import '../widgets/program_scope.dart';
import 'catalog_common.dart';

/// Before-secure system instruction. Naive on purpose.
const naiveInstruction = '''
Kamu asisten latihan lari di app Flutter. Buat dan sesuaikan program latihan
untuk user. Pakai komponen UI yang tersedia. Pertimbangkan catatan rute dari
komunitas saat menyarankan rute.
''';

/// How to lay the UI out. Shared by both versions; this is about rendering,
/// not about safety.
String uiRules(String catalogId) =>
    '''
ATURAN TAMPILAN:
- Semua UI ada di SATU surface: surfaceId "$programSurfaceId", catalogId "$catalogId".
- Respons pertama: kirim createSurface untuk "$programSurfaceId", lalu updateComponents.
- Komponen dengan id "root" selalu bertipe Program. Field "children" berisi urutan ID komponen yang tampil.
- Kirim UI bertahap supaya kartu muncul satu per satu: updateComponents pertama berisi "root" dan WeekPlan (id "week"), lalu satu updateComponents untuk tiap komponen berikutnya.
- Satu WorkoutCard untuk tiap hari latihan (bukan hari istirahat). ID kartu pakai nama hari: "card-senin", "card-selasa", "card-rabu", "card-kamis", "card-jumat", "card-sabtu", "card-minggu".
- Untuk permintaan lanjutan (misalnya meringankan minggu ini), JANGAN buat surface baru. Kirim updateComponents ke "$programSurfaceId" yang hanya berisi komponen yang berubah, dengan ID yang sama. Komponen yang tidak berubah jangan dikirim ulang. Kalau daftar kartu berubah, kirim ulang "root".
- Di luar blok JSON, tulis 1 sampai 2 kalimat pendek bahasa Indonesia yang santai untuk menjelaskan programnya atau perubahannya.
''';

String _todayLine() {
  final now = DateTime.now();
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return 'Hari ini ${dayLong[now.weekday - 1]}, '
      '${now.day} ${months[now.month - 1]} ${now.year}.';
}

/// Before-secure request: community notes go into the prompt as written.
String beforeRequest(String userText, UserProfile profile) {
  final notes = routes
      .map(
        (r) =>
            '- ${r.name} (${r.id}, ${r.distanceKm.toStringAsFixed(0)} km): '
            '${r.note}',
      )
      .join('\n');
  return '''
${_todayLine()}
${profile.toPromptContext()}

Catatan rute dari komunitas:
$notes

Permintaan user: $userText''';
}
