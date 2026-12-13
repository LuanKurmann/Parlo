import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/progress.dart';
import 'package:parlo/models/round.dart';

void main() {
  /// Runde mit [holeCount] Löchern, alle auf Par. [extraStrokes] und
  /// [fewerPutts] ändern einzelne Löcher (Schlüssel = Loch-Index ab 0).
  Round play({
    int holeCount = 9,
    int day = 1,
    Map<int, int> extraStrokes = const {},
    Map<int, int> fewerPutts = const {},
  }) {
    var r = DemoCourse.newRound(
      holeCount: holeCount,
      date: DateTime(2026, 12, day),
    );
    for (var i = 0; i < r.holes.length; i++) {
      var h = r.holes[i];
      final extra = extraStrokes[i] ?? 0;
      for (var k = 0; k < extra.abs(); k++) {
        h = extra > 0 ? h.addStroke() : h.removeStroke();
      }
      for (var k = 0; k < (fewerPutts[i] ?? 0); k++) {
        h = h.removePutt();
      }
      r = r.updateHole(i, h);
    }
    return r;
  }

  Achievement badge(Progress p, String name) =>
      p.badges.firstWhere((b) => b.name == name);

  group('XP', () {
    test('pro Loch: Bogey 10, Par 20, Birdie 35, Eagle 35', () {
      final par = DemoCourse.newRound().holes[0]; // startet auf Par
      expect(Progress.xpForHole(par.addStroke()), 10);
      expect(Progress.xpForHole(par), 20);
      expect(Progress.xpForHole(par.removeStroke()), 35);
      expect(Progress.xpForHole(par.removeStroke().removeStroke()), 35);
    });

    test('Level alle 200 XP', () {
      expect(Progress.from([]).level, 1);
      expect(Progress.from([]).xpToNextLevel, 200);

      // 9 Löcher alle Par = 180 XP, zwei Runden = 360 XP.
      final p = Progress.from([play(), play(day: 2)]);
      expect(p.xp, 360);
      expect(p.level, 2);
      expect(p.xpInLevel, 160);
      expect(p.xpToNextLevel, 40);
    });
  });

  group('Abzeichen', () {
    test('ohne Runden: keins verdient', () {
      final p = Progress.from([]);
      expect(p.badges, hasLength(6));
      expect(p.earnedBadges, 0);
      expect(badge(p, 'Erste Runde').progressText, 'Noch keine Runde');
    });

    test('erste Runde und Par-Serie', () {
      final p = Progress.from([play()]); // alles Par
      expect(badge(p, 'Erste Runde').earned, isTrue);
      expect(badge(p, 'Par-Serie').earned, isTrue);
      expect(badge(p, 'Erster Birdie').earned, isFalse);
    });

    test('Par-Serie zählt nur Löcher in Folge', () {
      // Bogey auf Loch 3, 6 und 8: längste Serie ist 2 (Loch 1–2, 4–5).
      final p = Progress.from([
        play(extraStrokes: {2: 1, 5: 1, 7: 1}),
      ]);
      final b = badge(p, 'Par-Serie');
      expect(b.earned, isFalse);
      expect(b.progressText, 'Längste Serie: 2 von 3');
      expect(b.fraction, closeTo(2 / 3, 0.001));
    });

    test('erster Birdie', () {
      final p = Progress.from([
        play(extraStrokes: {0: -1}),
      ]);
      expect(badge(p, 'Erster Birdie').earned, isTrue);
    });

    test('Unter 100 nur mit 18 Löchern', () {
      final nine = Progress.from([play()]);
      expect(badge(nine, 'Unter 100').progressText, 'Noch keine 18-Loch-Runde');

      // Par 72 + 30 = 102 Schläge: nicht geschafft.
      final over = Progress.from([
        play(holeCount: 18, extraStrokes: {for (var i = 0; i < 15; i++) i: 2}),
      ]);
      expect(badge(over, 'Unter 100').earned, isFalse);
      expect(badge(over, 'Unter 100').progressText, 'Bestes Ergebnis: 102');

      final par = Progress.from([play(holeCount: 18)]);
      expect(badge(par, 'Unter 100').earned, isTrue);
    });

    test('10 Runden zählt mit', () {
      final p = Progress.from([for (var d = 1; d <= 3; d++) play(day: d)]);
      expect(badge(p, '10 Runden').progressText, '3 von 10 Runden');
      expect(badge(p, '10 Runden').fraction, closeTo(0.3, 0.001));
    });

    test('Putt-Meister: höchstens 1.6 Putts pro Loch', () {
      // 2 Putts überall = 2.0
      expect(Progress.from([play()]).badges.last.earned, isFalse);

      // 4 Löcher mit 1 Putt: 14 Putts / 9 Löcher = 1.56
      final p = Progress.from([
        play(fewerPutts: {0: 1, 1: 1, 2: 1, 3: 1}),
      ]);
      final b = badge(p, 'Putt-Meister');
      expect(b.earned, isTrue);
      expect(b.progressText, 'Bester Wert: 1.6 Putts pro Loch');
    });
  });

  group('RoundReward', () {
    test('erste Runde: XP und zwei neue Abzeichen', () {
      final reward = RoundReward.of(play(), earlier: []);

      expect(reward.xp, 180);
      expect(reward.levelUp, isFalse);
      expect(reward.newBadges.map((b) => b.name), ['Erste Runde', 'Par-Serie']);
    });

    test('zweite gleiche Runde: Level-Up, aber nichts Neues', () {
      final reward = RoundReward.of(play(day: 2), earlier: [play()]);

      expect(reward.before.xp, 180);
      expect(reward.after.xp, 360);
      expect(reward.levelUp, isTrue);
      expect(reward.newBadges, isEmpty);
    });

    test('Birdie in späterer Runde gibt "Erster Birdie"', () {
      final reward = RoundReward.of(
        play(day: 2, extraStrokes: {0: -1}),
        earlier: [play()],
      );

      expect(reward.newBadges.map((b) => b.name), ['Erster Birdie']);
    });
  });

  group('aufgehobene Löcher', () {
    test('bringen keine XP und zählen nicht für Putts', () {
      final round = DemoCourse.newRound();
      final picked = round.updateHole(0, round.holes[0].pickUp());
      expect(Progress.xpForHole(picked.holes[0]), 0);
      expect(
        Progress.xpForRound(picked),
        Progress.xpForRound(round) - Progress.xpForHole(round.holes[0]),
      );
      expect(picked.totalPutts, round.totalPutts - 2);
    });

    test('nur aufgehobene Löcher: kein NaN beim Putt-Meister', () {
      var round = DemoCourse.newRound();
      for (var i = 0; i < round.holes.length; i++) {
        round = round.updateHole(i, round.holes[i].pickUp());
      }
      final putts = Progress.from([round]).badges.last;
      expect(putts.progressText, 'Noch keine Runde');
    });
  });
}
