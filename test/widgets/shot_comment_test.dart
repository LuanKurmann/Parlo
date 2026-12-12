import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/widgets/pfiff.dart';
import 'package:parlo/widgets/shot_comment.dart';

void main() {
  const tee = GeoPoint(47, 7.5);
  // 0.0009° Breite ≈ 100 m.
  GeoPoint north(double meters) => GeoPoint(47 + meters / 111195, 7.5);

  HoleScore par4() => HoleScore.start(number: 1, par: 4, lengthMeters: 350);

  test('Abschlag aufs Fairway, mit Schläger', () {
    final hole = par4().addShot(
      Shot(from: tee, to: north(215), club: Club.driver),
    );
    // Ohne erkanntes Fairway kein Urteil dazu, ab 200 m aber ein "Wow".
    expect(shotComment(hole).$2, 'Wow, 215 m mit dem Driver!');
    expect(shotComment(hole, fairway: Fairway.hit), (
      PfiffMood.cheer,
      'Mitten aufs Fairway, 215 m mit dem Driver!',
    ));
  });

  test('Abschlag rechts daneben, in Yards', () {
    final hole = par4()
        .addShot(Shot(from: tee, to: north(180)))
        .setFairway(Fairway.right);
    expect(
      shotComment(hole, unit: DistanceUnit.yards, fairway: Fairway.right),
      (PfiffMood.happy, '197 yd, leicht rechts. Passt.'),
    );
  });

  test('aufs Grün in Regulation', () {
    final hole = par4()
        .addShot(Shot(from: tee, to: north(220)))
        .addShot(Shot(from: north(220), to: north(340), onGreen: true));
    expect(shotComment(hole), (
      PfiffMood.cheer,
      'Auf dem Grün in 2! Mit 2 Putts: Par.',
    ));
  });

  test('später Schlag: lang, kurz, normal', () {
    var hole = par4().addShot(Shot(from: tee, to: north(100)));
    hole = hole.addShot(Shot(from: north(100), to: north(305)));
    expect(shotComment(hole).$2, 'Wow, 205 m!');
    hole = hole.addShot(Shot(from: north(305), to: north(320)));
    expect(shotComment(hole).$2, 'Kurz, aber vorwärts. Weiter gehts!');
    hole = hole.addShot(
      Shot(from: north(320), to: north(400), club: Club.pitchingWedge),
    );
    expect(shotComment(hole).$2, '80 m mit dem Pitching Wedge. Weiter gehts!');
  });
}
