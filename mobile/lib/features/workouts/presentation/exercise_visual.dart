import 'package:flutter/material.dart';

import '../../../app/member_ui.dart';
import '../domain/exercise.dart';
import 'movement_sketch.dart';

// Curated by exercise ID. Only use a pose pair for the matching variation.
const posePairs = <String, (String, String)>{
  '0025': ('68.png', '70.png'), // Barbell bench press
  '0289': ('113.jpg', '114.jpg'), // Dumbbell bench press
  '0030': ('15.png', '16.png'), // Barbell close-grip bench press
  '0076': ('84.jpg', '90.jpg'), // Barbell rear delt row
  '0118': ('91.jpg', '92.jpg'), // Barbell reverse grip bent over row
  '0031': ('27.png', '28.png'), // Barbell curl
  '0294': ('23.png', '24.png'), // Dumbbell biceps curl
  '0416': ('23.png', '24.png'), // Dumbbell standing biceps curl
  '0868': ('19.png', '20.png'), // Cable curl
  '1326': ('73.png', '75.png'), // Chin-up
  '0277': ('135.png', '136.png'), // Decline crunch
  '0033': ('115.jpg', '116.jpg'), // Barbell decline bench press
  '0336': ('121.jpg', '122.jpg'), // Dumbbell lunge
  '0171': ('119.jpg', '120.jpg'), // Cable incline fly
  '0042': ('149.png', '150.png'), // Barbell front squat
  '0313': ('47.png', '48.png'), // Dumbbell hammer curl
  '0165': ('51.png', '52.png'), // Cable hammer curl (with rope)
  '0489': ('11.png', '12.png'), // Hyperextension
  '0334': ('177.jpg', '178.jpg'), // Dumbbell lateral raise
  '0586': ('179.jpg', '180.jpg'), // Lever lying leg curl
  '0599': ('181.jpg', '182.jpg'), // Lever seated leg curl
  '0180': ('143.jpg', '144.jpg'), // Cable low seated row
  '0239': ('143.jpg', '144.jpg'), // Cable straight back seated row
  '0070': ('93.png', '94.png'), // Barbell preacher curl
  '0074': ('145.jpg', '146.jpg'), // Barbell rack pull
  '0314': ('105.png', '106.png'), // Dumbbell incline bench press
  '0047': ('129.jpg', '130.jpg'), // Barbell incline bench press
  '0091': ('171.jpg', '172.jpg'), // Barbell seated overhead press
  '0405': ('173.jpg', '174.jpg'), // Dumbbell seated shoulder press
  '0095': ('43.png', '44.png'), // Barbell shrug
  '0406': ('39.jpg', '40.jpg'), // Dumbbell shrug
  '0262': ('147.png', '148.png'), // Cross body crunch
  '0044': ('66.png', '67.png'), // Barbell good morning
};

const _folder = 'assets/exercises/poses';

class ExerciseVisual extends StatelessWidget {
  const ExerciseVisual(this.exercise, {this.thumbnail = false, super.key});
  final Exercise exercise;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) {
    final pair = posePairs[exercise.id];
    if (thumbnail) {
      return ExcludeSemantics(
        child: Container(
          width: 52,
          height: 56,
          decoration: BoxDecoration(
            color: pair == null ? ice : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(4),
          child: pair == null
              ? CustomPaint(painter: _Target(exercise.target))
              : Image.asset(
                  '$_folder/${pair.$2}',
                  cacheHeight: 144,
                  fit: BoxFit.contain,
                ),
        ),
      );
    }
    if (pair == null) {
      if (MovementSketch.supports(exercise.id)) {
        return MovementSketch(exercise.id);
      }
      final back = _Target.back.contains(exercise.target);
      return Semantics(
        image: true,
        label: 'Target area: ${exercise.target}',
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ice,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size(90, 158),
                painter: _Target(exercise.target),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  exercise.target == 'cardiovascular system'
                      ? 'Cardio'
                      : back
                      ? 'Back view'
                      : 'Front view',
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (final (index, file) in [pair.$1, pair.$2].indexed)
                Expanded(
                  child: InkWell(
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => Dialog(
                        backgroundColor: Colors.white,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: InteractiveViewer(
                                maxScale: 4,
                                child: Image.asset(
                                  '$_folder/$file',
                                  semanticLabel:
                                      '${exercise.name}, position ${index + 1}',
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text(
                                'Close',
                                style: TextStyle(color: cobalt),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        '$_folder/$file',
                        height: 164,
                        fit: BoxFit.contain,
                        semanticLabel:
                            '${exercise.name}, position ${index + 1}. Enlarge',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        TextButton(
          onPressed: () async {
            final credits = await DefaultAssetBundle.of(context)
                .loadString('$_folder/CREDITS.txt');
            if (!context.mounted) return;
            final blocks = credits.split('\n\n');
            final source = blocks.firstWhere(
              (block) => block.startsWith('${exercise.name}\n'),
            );
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                scrollable: true,
                title: const Text('Illustration credits'),
                content: SelectableText('${blocks.first}\n\n$source'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
          child: const Text('Everkinetic · CC BY-SA 3.0'),
        ),
      ],
    );
  }
}

// Schematic target regions. These are not exercise poses.
class _Target extends CustomPainter {
  const _Target(this.target);
  final String target;
  static const back = {
    'glutes',
    'hamstrings',
    'calves',
    'triceps',
    'traps',
    'upper back',
    'lats',
    'spine',
    'levator scapulae',
  };
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, 0);
    final scale = (size.width / 94).clamp(0.0, size.height / 180);
    canvas.scale(scale);
    final base = Paint()..color = const Color(0xffa6b8d6);
    final highlight = Paint()..color = cobalt;
    void oval(double x, double y, double w, double h, Paint paint) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        paint,
      );
    }

    oval(0, 12, 19, 23, base);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, 19, 12, 13),
        const Radius.circular(3),
      ),
      base,
    );
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(sign, 1);
      final body = Path()
        ..moveTo(-.2, 26)
        ..quadraticBezierTo(25, 25, 26, 35)
        ..lineTo(35, 64)
        ..lineTo(43, 91)
        ..quadraticBezierTo(47, 106, 38, 100)
        ..lineTo(27, 73)
        ..lineTo(20, 49)
        ..lineTo(15, 73)
        ..quadraticBezierTo(23, 94, 15, 124)
        ..quadraticBezierTo(19, 135, 12, 164)
        ..lineTo(18, 173)
        ..quadraticBezierTo(18, 179, 6, 176)
        ..lineTo(4, 164)
        ..lineTo(2, 125)
        ..lineTo(0, 98)
        ..close();
      canvas.drawPath(body, base);
      canvas.clipPath(body);
      void region(
        String name,
        double x,
        double y,
        double w,
        double h, [
        double angle = 0,
      ]) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(angle);
        oval(
          0,
          0,
          w,
          h,
          name == target ? highlight : Paint()
            ..color = const Color(0xffc8d6ed),
        );
        canvas.restore();
      }

      region('delts', 21, 36, 13, 16, -.3);
      region(back.contains(target) ? 'triceps' : 'biceps', 26, 54, 9, 23, -.31);
      region('forearms', 34, 77, 7, 24, -.34);
      if (back.contains(target)) {
        region('upper back', 10, 43, 15, 21);
        region('lats', 13, 58, 10, 27, .22);
        region('traps', 8, 31, 17, 8, .4);
        region('levator scapulae', 6, 34, 5, 17, -.4);
        region('spine', 2, 59, 3.5, 39);
        region('glutes', 9, 87, 18, 19);
        region('hamstrings', 9, 110, 13, 26);
        region('calves', 10, 142, 10, 30, .05);
      } else {
        region('pectorals', 10, 42, 19, 16, -.08);
        region('serratus anterior', 14, 56, 7, 16, .24);
        for (final y in [55.0, 64.0, 73.0]) {
          region('abs', 5, y, 9, 8);
        }
        region('adductors', 4, 101, 7, 29, -.08);
        region('quads', 11, 106, 9, 34, .05);
        region('abductors', 17, 92, 6, 24);
        if (target == 'cardiovascular system') {
          canvas.drawPath(
            Path()
              ..moveTo(0, 51)
              ..lineTo(10, 41)
              ..cubicTo(14, 32, 4, 31, 0, 37)
              ..close(),
            highlight,
          );
        }
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Target oldDelegate) => target != oldDelegate.target;
}
