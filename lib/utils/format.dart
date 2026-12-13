import '../models/settings.dart';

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

const _weekdaysShort = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

const _monthsShort = [
  'Jan.',
  'Feb.',
  'März',
  'Apr.',
  'Mai',
  'Juni',
  'Juli',
  'Aug.',
  'Sept.',
  'Okt.',
  'Nov.',
  'Dez.',
];

/// Kurzes Datum für Rundenlisten: "Heute", "Gestern" oder "Sa, 5. Dez.".
///
/// [now] ist nur für Tests da, sonst gilt die aktuelle Zeit.
String formatRoundDate(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  if (sameDay(date, today)) return 'Heute';
  // DateTime rechnet über Monatsgrenzen hinweg richtig: 1. März - 1 Tag
  // ergibt den letzten Februar-Tag.
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (sameDay(date, yesterday)) return 'Gestern';

  return '${_weekdaysShort[date.weekday - 1]}, ${date.day}. '
      '${_monthsShort[date.month - 1]}';
}

/// Ein Yard ist genau 0.9144 Meter (international festgelegt).
const _metersPerYard = 0.9144;

/// Distanz für die Anzeige: "390 m" oder "427 yd".
///
/// [meters] ist immer in Metern gespeichert, umgerechnet wird nur hier.
/// Genaue Meter (double) übergeben, nicht schon gerundete: Sonst wird
/// bei Yards zweimal gerundet.
String formatDistance(num meters, DistanceUnit unit) =>
    '${convertDistance(meters, unit)} ${unit.label}';

/// Meter in die eingestellte Einheit umgerechnet (nur die Zahl).
int convertDistance(num meters, DistanceUnit unit) => switch (unit) {
  DistanceUnit.meters => meters.round(),
  DistanceUnit.yards => (meters / _metersPerYard).round(),
};

/// Weite Entfernung, z. B. zu einem Golfplatz: "4.2 km", "23 km" oder in
/// Meilen ("2.6 mi"), wenn Yards eingestellt sind.
String formatTravelDistance(double meters, DistanceUnit unit) {
  final (value, label) = switch (unit) {
    DistanceUnit.meters => (meters / 1000, 'km'),
    DistanceUnit.yards => (meters / 1609.344, 'mi'),
  };
  // Unter 10 eine Nachkommastelle, darüber ganze Zahlen.
  return value < 10
      ? '${value.toStringAsFixed(1)} $label'
      : '${value.round()} $label';
}
