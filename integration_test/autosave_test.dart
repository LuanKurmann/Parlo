import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:parlo/data/club_repository.dart';
import 'package:parlo/data/course_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/models/profile.dart';
import 'package:parlo/main.dart';

/// Integrationstest: läuft in der echten App auf einem Simulator oder Gerät,
/// mit der echten Datenbank-Datei.
///
/// Starten mit: `flutter test integration_test -d <Gerät>`
///
/// Achtung: `flutter test integration_test` deinstalliert die App danach.
/// Dabei gehen ALLE Daten der App auf dem Gerät verloren (auch fertige
/// Runden). Nicht auf einem Gerät mit echten Daten ausführen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('laufende Runde landet ohne Pause in der Datenbank', (
    tester,
  ) async {
    final db = AppDatabase(); // echte Datei auf dem Gerät
    final repository = RoundRepository(db);
    final profiles = ProfileRepository(db);
    // Bekannter Ausgangszustand: keine pausierte Runde, Onboarding erledigt.
    await repository.clearPausedRound();
    await profiles.save(const Profile());

    await tester.pumpWidget(
      ParloApp(
        repository: repository,
        profileRepository: profiles,
        settingsRepository: SettingsRepository(db),
        clubRepository: ClubRepository(db),
        courseRepository: CourseRepository(db),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pumpAndSettle();

    // Nicht pausieren! Direkt in der Datenbank nachsehen.
    final paused = await repository.loadPausedRound();
    expect(paused, isNotNull);
    expect(paused!.holeIndex, 2); // Loch 3
    expect(paused.round.holes[2].strokes, 6); // Par 5 + 1

    await db.close();
  });
}
