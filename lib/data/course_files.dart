/// Dateiname der mitgelieferten Details einer Anlage, z. B.
/// "way-164019638_way-335066640.json.gz" für ["way/164019638",
/// "way/335066640"].
///
/// Reines Dart (ohne Flutter), damit es auch das Werkzeug
/// tool/fetch_course_details.dart benutzen kann.
String courseFileFor(List<String> osmIds) =>
    '${osmIds.map((id) => id.replaceAll('/', '-')).join('_')}.json.gz';

/// Ordner der mitgelieferten Platzdetails im App-Paket.
const courseDetailsDir = 'assets/course_details';
