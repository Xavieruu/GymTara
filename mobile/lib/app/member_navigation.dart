import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'member_ui.dart';

class MemberNavigation extends StatelessWidget {
  const MemberNavigation({
    super.key,
    required this.selected,
    required this.onTap,
  });
  final int selected;
  final ValueChanged<int> onTap;
  static const items = [
    ('Home', Icons.home_outlined, Icons.home_rounded),
    ('Workouts', Icons.fitness_center_rounded, Icons.fitness_center_rounded),
    ('Check in', Icons.nfc, Icons.nfc),
    ('Progress', Icons.bar_chart_rounded, Icons.bar_chart_rounded),
    ('Profile', Icons.person_outline_rounded, Icons.person_rounded),
  ];
  void select(int index) {
    if (index != selected) HapticFeedback.selectionClick();
    onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final solid =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x20122042),
                  blurRadius: 22,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                enabled: !solid,
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(
                  color: context.palette.surface.withValues(
                    alpha: solid ? 1 : .91,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                    side: BorderSide(
                      color: solid
                          ? context.palette.outline
                          : context.palette.outlineVariant.withValues(
                              alpha: .7,
                            ),
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final (index, item) in items.indexed)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected == index,
                            label: item.$1,
                            onTap: () => select(index),
                            child: ExcludeSemantics(
                              child: InkWell(
                                onTap: () => select(index),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                    horizontal: 2,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? Duration.zero
                                            : const Duration(milliseconds: 160),
                                        curve: Curves.easeOut,
                                        width: selected == index ? 54 : 46,
                                        height: 34,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: index == 2
                                              ? cobalt
                                              : selected == index
                                              ? context.palette.primaryContainer
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                        child: Icon(
                                          selected == index ? item.$3 : item.$2,
                                          size: index == 2 ? 29 : 25,
                                          color: index == 2
                                              ? Colors.white
                                              : selected == index
                                              ? context.palette.primary
                                              : context
                                                    .palette
                                                    .onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          item.$1,
                                          style: TextStyle(
                                            color:
                                                selected == index || index == 2
                                                ? context.palette.primary
                                                : context
                                                      .palette
                                                      .onSurfaceVariant,
                                            fontSize: 12,
                                            fontWeight: selected == index
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
