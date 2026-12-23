import 'package:flutter/material.dart';

import '../../../app/member_ui.dart';

// Original schematic poses, expressed in a 120 x 120 frame.
// Each chain runs from head to shoulder, hip, knee, ankle, elbow and hand.
typedef _Pose = List<num>;
const _stand = [55, 22, 55, 36, 55, 63, 55, 84, 55, 105, 55, 51, 55, 66];
const _curl = [55, 22, 55, 36, 55, 63, 55, 84, 55, 105, 55, 51, 67, 40];
const _poses = <String, (_Pose, _Pose)>{
  '0025': (
    [24, 70, 38, 70, 68, 70, 90, 70, 94, 99, 51, 81, 48, 62],
    [24, 70, 38, 70, 68, 70, 90, 70, 94, 99, 38, 53, 38, 36],
  ),
  '0027': (
    [91, 39, 78, 45, 47, 60, 60, 82, 55, 105, 78, 61, 78, 78],
    [91, 39, 78, 45, 47, 60, 60, 82, 55, 105, 62, 41, 66, 57],
  ),
  '0043': (
    [55, 22, 55, 36, 55, 63, 55, 84, 55, 105, 46, 47, 58, 38],
    [59, 49, 52, 61, 35, 84, 63, 81, 55, 105, 42, 71, 55, 62],
  ),
  '0085': (_stand, [92, 52, 78, 55, 45, 61, 56, 82, 55, 105, 78, 71, 78, 87]),
  '0201': (
    [55, 22, 55, 36, 55, 63, 55, 84, 55, 105, 58, 52, 74, 47],
    [55, 22, 55, 36, 55, 63, 55, 84, 55, 105, 58, 52, 64, 68],
  ),
  '0294': (_stand, _curl),
  '0313': (_stand, _curl),
  '0334': (
    [60, 22, 60, 36, 60, 63, 68, 84, 72, 105, 76, 52, 80, 69],
    [60, 22, 60, 36, 60, 63, 68, 84, 72, 105, 86, 36, 103, 37],
  ),
  '0417': (_stand, [55, 15, 55, 29, 55, 56, 55, 77, 55, 98, 55, 44, 55, 59]),
  '0652': (
    [60, 30, 60, 44, 60, 68, 66, 89, 71, 110, 81, 32, 87, 20],
    [60, 10, 60, 24, 60, 48, 66, 69, 71, 90, 94, 36, 87, 20],
  ),
  '0662': (
    [105, 54, 92, 60, 62, 72, 37, 82, 12, 92, 92, 78, 92, 96],
    [106, 77, 92, 79, 61, 84, 36, 88, 12, 92, 75, 88, 92, 96],
  ),
};

class MovementSketch extends StatelessWidget {
  const MovementSketch(this.id, {super.key});
  final String id;
  static bool supports(String id) => _poses.containsKey(id);
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      decoration: BoxDecoration(
        color: ice,
        borderRadius: BorderRadius.circular(18),
      ),
      child: AspectRatio(
        aspectRatio: 2.25,
        child: CustomPaint(painter: _Sketch(id)),
      ),
    ),
  );
}

class _Sketch extends CustomPainter {
  const _Sketch(this.id);
  final String id;
  @override
  bool shouldRepaint(_Sketch old) => old.id != id;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 120;
    canvas.scale(scale);
    final pair = _poses[id]!;
    void line(Offset a, Offset b, Color c, double width) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = c
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void frame(_Pose p) {
      Offset point(int i) =>
          Offset(p[i * 2].toDouble(), p[i * 2 + 1].toDouble());
      final head = point(0),
          shoulder = point(1),
          hip = point(2),
          knee = point(3),
          ankle = point(4),
          elbow = point(5),
          hand = point(6);
      final front = id == '0334' || id == '0652';
      final bench = id == '0025', push = id == '0662', hang = id == '0652';
      if (!hang) {
        final y = bench
            ? 101.0
            : push
            ? 99.0
            : 108.0;
        line(Offset(10, y), Offset(110, y), ink.withValues(alpha: .22), 2);
      }
      if (bench) {
        line(const Offset(16, 77), const Offset(75, 77), ink, 5);
        for (final x in [24.0, 66.0]) {
          line(Offset(x, 77), Offset(x, 99), ink, 4);
        }
      }
      if (hang) line(const Offset(18, 20), const Offset(102, 20), ink, 4);
      if (id == '0201') line(hand, const Offset(92, 7), ink, 2);
      line(head, shoulder, ink, 5);
      line(shoulder, hip, ink, 11);
      canvas.drawCircle(head, 8, Paint()..color = ink);
      for (final side in front ? [1, -1] : [1]) {
        Offset mirror(Offset v) => Offset(60 + (v.dx - 60) * side, v.dy);
        final foot = mirror(ankle);
        line(hip, mirror(knee), ink, 7);
        line(mirror(knee), foot, ink, 6);
        if (!hang) {
          line(
            foot,
            Offset(
              foot.dx + (push ? -3 : 10) * side,
              bench
                  ? 99
                  : push
                  ? 96
                  : 105,
            ),
            ink,
            5,
          );
        }
        final joint = front ? Offset(60 + 10.0 * side, shoulder.dy) : shoulder;
        if (front) line(shoulder, joint, ink, 8);
        line(joint, mirror(elbow), cobalt, 6);
        line(mirror(elbow), mirror(hand), cobalt, 5);
        if (!hang && !push && id != '0043') {
          canvas.drawCircle(mirror(hand), 5, Paint()..color = cobalt);
          canvas.drawCircle(mirror(hand), 2, Paint()..color = Colors.white);
        }
      }
      if (id == '0043') canvas.drawCircle(shoulder, 6, Paint()..color = cobalt);
    }

    frame(pair.$1);
    line(const Offset(126, 60), const Offset(144, 60), cobalt, 3);
    for (final y in [53.0, 67.0]) {
      line(Offset(137, y), const Offset(144, 60), cobalt, 3);
    }
    canvas.translate(150, 0);
    frame(pair.$2);
  }
}
