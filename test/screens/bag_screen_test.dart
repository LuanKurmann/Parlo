import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/club.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/screens/bag_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  late List<Club> saved;
  late List<(String, int)> added;
  late List<Club> deleted;

  setUp(() {
    saved = [];
    added = [];
    deleted = [];
  });

  Future<void> pumpBag(
    WidgetTester tester, {
    List<Club> bag = Club.standard,
    List<Club> custom = const [],
    DistanceUnit unit = DistanceUnit.meters,
  }) {
    // Hohe Fläche, damit die ganze Liste ohne Scrollen gebaut wird.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BagScreen(
          bag: bag,
          customClubs: custom,
          distanceUnit: unit,
          onBagChanged: (b) => saved = b,
          onAddCustom: (name, meters) async {
            added.add((name, meters));
            return Club.custom(id: 7, name: name, meters: meters);
          },
          onDeleteCustom: (c) async => deleted.add(c),
        ),
      ),
    );
  }

  testWidgets('abwählen und wieder anwählen', (tester) async {
    await pumpBag(tester);
    expect(find.text('IM BAG · 13 VON 14'), findsOneWidget);
    expect(find.text('135 m'), findsOneWidget); // Eisen 7

    await tester.tap(find.text('Driver'));
    await tester.pump();
    expect(find.text('IM BAG · 12 VON 14'), findsOneWidget);
    expect(saved, isNot(contains(Club.driver)));

    await tester.tap(find.text('Driver'));
    await tester.pump();
    expect(saved.first, Club.driver); // wieder vorne (längster)
  });

  testWidgets('höchstens 14 Schläger', (tester) async {
    final wood5 = Club.custom(id: 1, name: 'Holz 5', meters: 180);
    final iron2 = Club.custom(id: 2, name: 'Eisen 2', meters: 185);
    await pumpBag(
      tester,
      bag: [...Club.standard, wood5],
      custom: [wood5, iron2],
    );
    expect(find.text('IM BAG · 14 VON 14'), findsOneWidget);

    await tester.tap(find.text('Eisen 2'));
    await tester.pump();
    expect(find.text('Höchstens 14 Schläger im Bag.'), findsOneWidget);
    expect(saved, isEmpty); // nichts geändert
  });

  testWidgets('eigenen Schläger in Yards anlegen und löschen', (tester) async {
    await pumpBag(tester, bag: const [Club.driver], unit: DistanceUnit.yards);
    final button = find.widgetWithText(FilledButton, 'Hinzufügen');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Holz 5');
    await tester.enterText(find.widgetWithText(TextField, 'Distanz'), '200');
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(added, [('Holz 5', 183)]); // 200 yd ≈ 183 m
    expect(find.text('Holz 5'), findsOneWidget);
    expect(saved.map((c) => c.label), ['Driver', 'Holz 5']);

    await tester.tap(find.byTooltip('Holz 5 löschen'));
    await tester.pumpAndSettle();
    expect(deleted.single.label, 'Holz 5');
    expect(find.text('Holz 5'), findsNothing);
    expect(saved, [Club.driver]);
  });

  testWidgets('der letzte Schläger bleibt', (tester) async {
    await pumpBag(tester, bag: const [Club.iron7]);
    await tester.tap(find.text('Eisen 7'));
    await tester.pump();
    expect(find.text('Mindestens ein Schläger bleibt im Bag.'), findsOneWidget);
  });
}
