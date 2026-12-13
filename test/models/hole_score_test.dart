import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/shot.dart';

void main() {
  // Hilfsfunktion: ein frisches Par-4-Loch für jeden Test.
  HoleScore par4() => HoleScore.start(number: 1, par: 4, lengthMeters: 342);

  group('Start', () {
    test('beginnt mit Schlägen = Par, 2 Putts, Fairway getroffen', () {
      final hole = par4();
      expect(hole.strokes, 4);
      expect(hole.putts, 2);
      expect(hole.fairway, Fairway.hit);
      expect(hole.penalties, isEmpty);
    });

    test('Par 3 hat kein Fairway', () {
      final hole = HoleScore.start(number: 2, par: 3, lengthMeters: 148);
      expect(hole.hasFairway, isFalse);
      expect(hole.fairway, isNull);
      expect(hole.setFairway(Fairway.left).fairway, isNull);
    });
  });

  group('Schläge', () {
    test('erhöhen und senken', () {
      expect(par4().addStroke().strokes, 5);
      expect(par4().removeStroke().strokes, 3);
    });

    test('bleiben zwischen 1 und 15', () {
      var hole = par4();
      for (var i = 0; i < 20; i++) {
        hole = hole.removeStroke();
      }
      expect(hole.strokes, 1);

      for (var i = 0; i < 20; i++) {
        hole = hole.addStroke();
      }
      expect(hole.strokes, 15);
    });

    test('weniger Schläge kürzen zu viele Putts', () {
      // 4 Schläge, 2 Putts -> 2 Schläge: höchstens 1 Putt möglich
      final hole = par4().removeStroke().removeStroke();
      expect(hole.strokes, 2);
      expect(hole.putts, 1);
    });

    test('ändern das Original nicht (immutable)', () {
      final original = par4();
      original.addStroke();
      expect(original.strokes, 4);
    });
  });

  group('Putts', () {
    test('höchstens Schläge minus eins', () {
      final hole = par4().addPutt().addPutt().addPutt();
      expect(hole.putts, 3);
    });

    test('nie unter null', () {
      final hole = par4().removePutt().removePutt().removePutt();
      expect(hole.putts, 0);
    });
  });

  group('Strafschläge', () {
    test('erhöhen die Schläge', () {
      final hole = par4().addPenalty(PenaltyType.water);
      expect(hole.strokes, 5);
      expect(hole.penaltyStrokes, 1);
    });

    test('Regelverstoss zählt zwei Schläge', () {
      final hole = par4().addPenalty(PenaltyType.ruleBreach);
      expect(hole.strokes, 6);
      expect(hole.penaltyStrokes, 2);
    });

    test('entfernen senkt die Schläge wieder', () {
      final hole = par4()
          .addPenalty(PenaltyType.water)
          .addPenalty(PenaltyType.lostBall)
          .removePenalty(0);
      expect(hole.penalties, [PenaltyType.lostBall]);
      expect(hole.strokes, 5);
    });

    test('werden ignoriert, wenn das Maximum überschritten würde', () {
      var hole = par4();
      for (var i = 0; i < 11; i++) {
        hole = hole.addStroke();
      }
      expect(hole.strokes, 15);
      expect(hole.addPenalty(PenaltyType.water).strokes, 15);
    });
  });

  group('Score-Name', () {
    test('vom Eagle bis +3', () {
      final hole = par4();
      expect(hole.removeStroke().removeStroke().scoreName, 'Eagle');
      expect(hole.removeStroke().scoreName, 'Birdie');
      expect(hole.scoreName, 'Par');
      expect(hole.addStroke().scoreName, 'Bogey');
      expect(hole.addStroke().addStroke().scoreName, 'Doppelbogey');
      expect(hole.addStroke().addStroke().addStroke().scoreName, '+3');
    });
  });

  group('Score-Name: Seltenes und Aufgehoben', () {
    HoleScore par5() => HoleScore.start(number: 1, par: 5, lengthMeters: 480);
    HoleScore down(HoleScore h, int n) {
      for (var i = 0; i < n; i++) {
        h = h.removeStroke();
      }
      return h;
    }

    test('Albatros, Hole-in-one und aufgehoben', () {
      expect(down(par5(), 3).scoreName, 'Albatros'); // 2 auf Par 5
      expect(down(par5(), 4).scoreName, 'Hole-in-one');
      final picked = par5().pickUp();
      expect((picked.scoreName, picked.strokes), ('Aufgehoben', 7));
      // Weiter erfassen hebt "aufgehoben" auf.
      expect(picked.addPutt().pickedUp, isFalse);
    });

    test('mit "−" nie weniger Schläge als Strafschläge + 1', () {
      final hole = down(par5().addPenalty(PenaltyType.water), 10);
      expect(hole.strokes, 2);
    });
  });

  group('Schläge von der Karte', () {
    const tee = GeoPoint(47, 7.5);
    const fairway = GeoPoint(47.002, 7.5); // ≈ 222 m
    const green = GeoPoint(47.003, 7.5);
    const drive = Shot(from: tee, to: fairway, club: Club.driver);
    const approach = Shot(
      from: fairway,
      to: green,
      club: Club.iron8,
      onGreen: true,
    );

    group('Scorecard und Karte zusammen', () {
      HoleScore start() =>
          HoleScore.start(number: 1, par: 4, lengthMeters: 340);

      test('Rückgängig bringt den Scorecard-Stand zurück, nicht Par', () {
        var hole = start().addStroke().addStroke().addStroke(); // 7
        hole = hole.addShot(drive);
        expect(hole.strokes, 1); // Karte übernimmt
        expect(hole.removeLastShot().strokes, 7);
      });

      test('mit "+" ergänzter Schlag bleibt bei weiteren Schlägen', () {
        var hole = start().addShot(drive).addStroke(); // vergessener Schlag
        expect(hole.strokes, 2);
        hole = hole.addShot(approach); // aufs Grün, 2 Putts
        expect(hole.strokes, 5); // 2 Kartenschläge + 1 ergänzt + 2 Putts
        expect(hole.changeGreenPutts(1).strokes, 6);
      });

      test('"−" geht nicht unter die Kartenschläge', () {
        final hole = start().addShot(drive).addShot(approach); // 2 + 2 Putts
        expect(hole.removeStroke().strokes, 3); // ein Putt weniger geht
        expect(hole.removeStroke().removeStroke().removeStroke().strokes, 2);
      });

      test('Ball nicht auf dem Grün, Loch fertig: nachtragen', () {
        final hole = start().addShot(drive);
        expect(hole.inPlay, isTrue);
        final done = hole.holeOut(toGreen: 1, newPutts: 2);
        expect((done.strokes, done.putts, done.inPlay), (4, 2, false));
        // Noch ein Kartenschlag: wieder offen.
        expect(done.addShot(drive).holedOut, isFalse);
      });
    });

    group('Schlag mit Strafe', () {
      // Abschlag ins Aus: Der Ball bleibt auf dem Abschlag.
      const outFromTee = Shot(
        from: tee,
        to: tee,
        drop: PenaltyType.outOfBounds,
        back: true,
      );

      test('Abschlag ins Aus: Schlag + Strafe, der nächste ist der dritte', () {
        var hole = par4()
            .addPenalty(PenaltyType.outOfBounds)
            .addShot(outFromTee);
        expect(hole.strokes, 2);
        expect(hole.inPlay, isTrue);

        hole = hole
            .addShot(drive)
            .addShot(const Shot(from: fairway, to: green, onGreen: true));
        expect(hole.strokes, 6); // 3 Schläge + 1 Strafe + 2 Putts
        expect(hole.changeGreenPutts(-1).strokes, 5);
      });

      test('ins Wasser mit Drop', () {
        final hole = par4()
            .addShot(drive)
            .addPenalty(PenaltyType.water)
            .addShot(
              const Shot(from: fairway, to: green, drop: PenaltyType.water),
            );
        expect(hole.strokes, 3); // 2 Schläge + 1 Strafe
      });

      test('Rückgängig entfernt den Schlag und seine Strafe', () {
        final hole = par4()
            .addShot(drive)
            .addPenalty(PenaltyType.ruleBreach)
            .addPenalty(PenaltyType.outOfBounds)
            .addShot(outFromTee)
            .removeLastShot();
        expect(hole.shots, hasLength(1));
        expect(hole.penalties, [PenaltyType.ruleBreach]);
        expect(hole.strokes, 3); // 1 Schlag + 2 Regelverstoss
      });
    });

    test('Distanz eines Schlags', () {
      expect(drive.meters, 222);
    });

    test('unterwegs zählen nur die Schläge, auf dem Grün die Putts dazu', () {
      var hole = par4().addShot(drive);
      expect(hole.strokes, 1);
      expect(hole.inPlay, isTrue); // kein "Eagle" mitten im Loch
      expect(hole.putts, 2); // bleibt für später
      expect(hole.lastShot, drive);

      hole = hole.addShot(approach);
      expect(hole.strokes, 4); // 2 Schläge + 2 Putts
      expect(hole.scoreName, 'Par');
      expect(hole.inPlay, isFalse);
    });

    test('Strafschläge zählen mit', () {
      final hole = par4().addShot(drive).addPenalty(PenaltyType.water);
      expect(hole.strokes, 2);
      expect(hole.addShot(approach).strokes, 5);
    });

    test('Rückgängig rechnet neu, bis zum Startwert', () {
      var hole = par4().addShot(drive).addShot(approach);
      hole = hole.removeLastShot();
      expect(hole.strokes, 1);
      expect(hole.shots, [drive]);
      hole = hole.removeLastShot();
      expect(hole.strokes, 4); // Par
      expect(hole.lastShot, isNull);
      expect(identical(hole.removeLastShot(), hole), isTrue);
    });

    test('Schläge bleiben bei anderen Änderungen erhalten', () {
      final hole = par4().addShot(drive).addPutt().setFairway(Fairway.left);
      expect(hole.shots, [drive]);
    });

    test('Putts auf dem Grün zählen die Schläge mit', () {
      var hole = par4().addShot(drive).addShot(approach); // 2 + 2 Putts
      expect(hole.strokes, 4);
      hole = hole.changeGreenPutts(-1);
      expect((hole.putts, hole.strokes), (1, 3)); // Birdie
      hole = hole.changeGreenPutts(-1);
      expect((hole.putts, hole.strokes), (0, 2)); // eingelocht
      expect(hole.changeGreenPutts(-1), same(hole)); // nicht unter 0
      hole = hole.changeGreenPutts(1).changeGreenPutts(1).changeGreenPutts(1);
      expect((hole.putts, hole.strokes), (3, 5));
    });

    test('Putts ohne Ball auf dem Grün: wie bisher', () {
      final unterwegs = par4().addShot(drive);
      final hole = unterwegs.changeGreenPutts(1);
      final old = unterwegs.addPutt();
      expect((hole.putts, hole.strokes), (old.putts, old.strokes));
    });
  });
}
