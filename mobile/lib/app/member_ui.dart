import 'dart:math' as math;

import 'package:flutter/material.dart';

const cobalt = Color(0xff234bd7);
const ink = Color(0xff122042);
const muted = Color(0xff566481);
const ice = Color(0xffeaf0ff);
const mint = Color(0xffa6f5cf);
const heading = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w800,
  letterSpacing: -1,
  height: 1.14,
);
const section = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  letterSpacing: -.5,
);

extension MemberColors on BuildContext {
  ColorScheme get palette => Theme.of(this).colorScheme;
  TextStyle get detailStyle =>
      caption.copyWith(color: palette.onSurfaceVariant);
}

const caption = TextStyle(
  fontSize: 14,
  height: 1.35,
  color: muted,
  fontWeight: FontWeight.w500,
);
const label = TextStyle(
  fontSize: 13,
  letterSpacing: .1,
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
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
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
    color: context.palette.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      side: MediaQuery.highContrastOf(context)
          ? BorderSide(color: context.palette.outline)
          : BorderSide.none,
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

class HelpHeading extends StatelessWidget {
  const HelpHeading(
    this.title,
    this.details, {
    super.key,
    this.style = heading,
    this.titleKey,
  });
  final String title, details;
  final TextStyle style;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, key: titleKey, style: style),
        ),
      ),
      IconButton(
        tooltip: 'About $title',
        icon: const Icon(Icons.info_outline_rounded),
        color: context.palette.primary,
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
          builder: (ctx) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(title, style: section)),
                      IconButton(
                        tooltip: 'Close help',
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    details,
                    style: const TextStyle(fontSize: 16, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
