/// Ergebnis zum Par als Text, wie im Prototyp: "+3", "0", "-2".
String formatToPar(int toPar) => toPar > 0 ? '+$toPar' : '$toPar';

const _weekdays = [
  'Montag',
  'Dienstag',
  'Mittwoch',
  'Donnerstag',
  'Freitag',
  'Samstag',
  'Sonntag',
];

const _months = [
  'Januar',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];

/// Datum ausgeschrieben, z. B. "Samstag, 12. Dezember".
///
/// Bewusst ohne Zusatzpaket (wie `intl`): Für Deutsch reichen zwei Listen.
/// `weekday` geht in Dart von 1 (Montag) bis 7 (Sonntag), deshalb -1.
String formatDateLong(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day}. ${_months[date.month - 1]}';
