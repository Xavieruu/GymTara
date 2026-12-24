import 'dart:math' as math;

import 'package:flutter/material.dart';

const cobalt = Color(0xff234bd7);
const ink = Color(0xff122042);
const muted = Color(0xff566481);
const ice = Color(0xffeaf0ff);
const mint = Color(0xffa6f5cf);
const heading = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.w900,
  letterSpacing: -1,
  height: 1.14,
);
const section = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w800,
  letterSpacing: -.5,
);

extension MemberColors on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;
  TextStyle get detailStyle =>
      caption.copyWith(color: palette.onSurfaceVariant);
}

const caption = TextStyle(
  fontSize: 13,
  color: muted,
  fontWeight: FontWeight.w500,
);
const label = TextStyle(
  fontSize: 11.5,
  letterSpacing: 1.3,
  fontWeight: FontWeight.w800,
);

class MemberScroll extends StatelessWidget {
  const MemberScroll({super.key, required this.children, this.refresh});
  final List<Widget> children;
  final Future<void> Function()? refresh;
  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
    return refresh == null
        ? scroll
        : RefreshIndicator(onRefresh: refresh!, child: scroll);
  }
}

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.surface,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.palette.outlineVariant),
      borderRadius: BorderRadius.circular(20),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

// Machined rings and grip slots echo the weight plate on the staff sign-in page.
class WeightPlate extends CustomPainter {
  const WeightPlate();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width - 6, size.height * .47);
    canvas.rotate(-.23);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x27ffffff);
    for (final r in [24.0, 34.0, 92.0, 102.0, 111.0]) {
      rim.strokeWidth = r == 102 ? 6 : 1.5;
      canvas.drawCircle(Offset.zero, r, rim);
    }
    rim.strokeWidth = 16;
    rim.strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 64),
        .4,
        .77,
        false,
        rim,
      );
      canvas.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(WeightPlate oldDelegate) => false;
}
