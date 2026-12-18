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
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xffe2e7f2))),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Row(
              children: [
                for (final (index, item) in items.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected == index,
                      label: item.$1,
                      onTap: () => onTap(index),
                      child: ExcludeSemantics(
                        child: InkWell(
                          onTap: () => onTap(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 2,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 46,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: index == 2
                                        ? cobalt
                                        : selected == index
                                        ? ice
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Icon(
                                    selected == index ? item.$3 : item.$2,
                                    size: index == 2 ? 29 : 25,
                                    color: index == 2
                                        ? Colors.white
                                        : selected == index
                                        ? cobalt
                                        : muted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    item.$1,
                                    style: TextStyle(
                                      color: selected == index || index == 2
                                          ? cobalt
                                          : muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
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
  );
}
