/// Türkçe tarih biçimlendirme yardımcıları (ek paket gerektirmez).
library;

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];
const _weekdays = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];
const weekdayShort = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

String formatLongDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}, ${_weekdays[d.weekday - 1]}';

String formatShortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// Son tarih için göreli metin: "Bugün", "Yarın", "2 gün gecikti" vb.
String formatDue(DateTime due, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final d = DateTime(due.year, due.month, due.day);
  final diff = d.difference(today).inDays;
  if (diff == 0) return 'Bugün';
  if (diff == 1) return 'Yarın';
  if (diff == -1) return 'Dün (gecikti)';
  if (diff < 0) return '${-diff} gün gecikti';
  if (diff < 7) return '$diff gün kaldı';
  return formatShortDate(d);
}
