import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';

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
}
