import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../../home/data/membership_repository.dart';
import '../../home/providers/membership_providers.dart';

import 'training_panel.dart';

const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.today,
    required this.visits,
    required this.open,
  });
  final DateTime today;
  final List<Attendance> visits;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));
    final count = days
        .where(
          (date) => visits.any((v) => DateUtils.isSameDay(v.manilaTime, date)),
        )
        .length;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('This week', style: section),
                  Text(
                    '$count ${count == 1 ? 'day' : 'days'} at the gym',
                    style: context.detailStyle,
                  ),
                ],
              ),
            ),
            TextButton(onPressed: open, child: const Text('View month')),
          ],
        ),
        const SizedBox(height: 10),
        Surface(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _Day(
                    date: days[i],
                    today: today,
                    visits: visits,
                    showWeekday: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.today,
    required this.visits,
    this.onTap,
    this.showWeekday = false,
    this.selected = false,
  });
  final DateTime date, today;
  final List<Attendance> visits;
  final bool showWeekday, selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final visited = visits.any((v) => DateUtils.isSameDay(v.manilaTime, date));
    final current = DateUtils.isSameDay(date, today);
    return Semantics(
      label:
          '${MaterialLocalizations.of(context).formatFullDate(date)}${visited ? ', visited' : ''}${current ? ', today' : ''}',
      button: onTap != null,
      selected: selected,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: [
              if (showWeekday) ...[
                Text(weekdays[date.weekday - 1], style: context.detailStyle),
                const SizedBox(height: 6),
              ],
              Container(
                height: 36,
                width: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? ink
                      : visited
                      ? cobalt
                      : current
                      ? context.palette.primaryContainer
                      : Colors.transparent,
                  border: current
                      ? Border.all(
                          color: visited || selected
                              ? mint
                              : context.palette.primary,
                          width: 2.5,
                        )
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      color: selected || visited
                          ? Colors.white
                          : current
                          ? context.palette.primary
                          : date.isAfter(today)
                          ? context.palette.onSurfaceVariant
                          : context.palette.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: current ? 16 : 5,
                height: 5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: current
                      ? context.palette.onSurface
                      : visited
                      ? cobalt
                      : Colors.transparent,
                ),
              ),
              const SizedBox(height: 3),
            ],
          ),
        ),
      ),
    );
  }
}

class VisitList extends StatelessWidget {
  const VisitList({super.key, required this.visits});
  final List<Attendance> visits;
  @override
  Widget build(BuildContext context) {
    if (visits.isEmpty) {
      return Surface(
        child: Text('No check-ins yet.', style: context.detailStyle),
      );
    }
    return Surface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (index, v) in visits.indexed) ...[
            if (index > 0) const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: ice,
                foregroundColor: cobalt,
                child: Icon(switch (v.source) {
                  'nfc' => Icons.nfc_rounded,
                  'qr' => Icons.qr_code_rounded,
                  _ => Icons.check_rounded,
                }),
              ),
              title: Text(
                MaterialLocalizations.of(context)
                    .formatMediumDate(v.manilaTime),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${TimeOfDay.fromDateTime(v.manilaTime).format(context)} · ${v.source == 'manual' ? 'Front desk' : v.source.toUpperCase()}',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, required this.id, required this.today});
  final String id;
  final DateTime today;
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressState();
}

class _ProgressState extends ConsumerState<ProgressScreen> {
  bool training = false;
  DateTime? pastMonth, selected;
  @override
  Widget build(BuildContext context) {
    final toggle = OutlinedButton.icon(
      onPressed: () => setState(() => training = !training),
      icon: Icon(training ? Icons.calendar_month : Icons.insights),
      label: Text(training ? 'View attendance' : 'Workout progress'),
    );
    if (training) {
      return MemberScroll(
        children: [
          const HelpHeading(
            'Workout progress',
            'Streaks count consecutive training days through today or yesterday in Manila. Personal records use your heaviest set for each exercise, with reps breaking ties. Only workouts saved on this phone count.',
          ),
          toggle,
          const SizedBox(height: 12),
          TrainingPanel(id: widget.id, today: widget.today),
        ],
      );
    }
    final now = DateTime.utc(widget.today.year, widget.today.month);
    final month = pastMonth ?? now;
    final provider = visitMonthProvider((memberId: widget.id, month: month));
    final data = ref.watch(provider);
    final local = MaterialLocalizations.of(context);
    void move(int delta) => setState(() {
      final next = DateTime.utc(month.year, month.month + delta);
      pastMonth = next == now ? null : next;
      selected = null;
    });
    return MemberScroll(
      refresh: () async {
        ref.invalidate(provider);
        try {
          await ref.read(provider.future);
        } catch (_) {
          /* Retry below. */
        }
      },
      children: [
        const HelpHeading(
          'Attendance',
          'Select a date to see its check-ins. Each day counts once toward your weekly total, even if you return. Dates use Manila time.',
        ),
        toggle,

        const SizedBox(height: 18),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: () => move(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                local.formatMonthYear(month),
                style: section,
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: month.isBefore(now) ? () => move(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        ...data.when<List<Widget>>(
          loading: () => [const LinearProgressIndicator()],
          error: (_, _) => [
            const Text('Couldn’t load attendance.'),
            OutlinedButton(
              onPressed: () => ref.invalidate(provider),
              child: const Text('Retry'),
            ),
          ],
          data: (all) {
            final visits = all
                .where(
                  (v) =>
                      v.manilaTime.month == month.month &&
                      v.manilaTime.year == month.year,
                )
                .toList();
            final count = visits.map((v) => v.manilaTime.day).toSet().length;
            final days = DateUtils.getDaysInMonth(month.year, month.month);
            final offset = month.weekday - 1;
            final shown = selected == null
                ? visits
                : visits
                      .where((v) => DateUtils.isSameDay(v.manilaTime, selected))
                      .toList();
            return [
              Surface(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final day in weekdays)
                          Expanded(
                            child: Text(
                              day,
                              style: context.detailStyle,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (int row = 0; row * 7 < offset + days; row++)
                      Row(
                        children: [
                          for (int col = 0; col < 7; col++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final n = row * 7 + col - offset + 1;
                                  if (n < 1 || n > days) {
                                    return const SizedBox.shrink();
                                  }
                                  final date = DateTime.utc(
                                    month.year,
                                    month.month,
                                    n,
                                  );
                                  return _Day(
                                    date: date,
                                    today: widget.today,
                                    visits: visits,
                                    selected: selected == date,
                                    onTap: date.isAfter(widget.today)
                                        ? null
                                        : () => setState(
                                            () => selected = date == selected
                                                ? null
                                                : date,
                                          ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    const Divider(),
                    Wrap(
                      spacing: 16,
                      alignment: WrapAlignment.center,
                      children: [
                        Text(
                          '$count ${count == 1 ? 'day' : 'days'} visited',
                          style: TextStyle(
                            color: context.palette.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${visits.length} check-in${visits.length == 1 ? '' : 's'}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selected == null
                          ? 'Monthly visits'
                          : local.formatMediumDate(selected!),
                      style: section,
                    ),
                  ),
                  if (selected != null)
                    TextButton(
                      onPressed: () => setState(() => selected = null),
                      child: const Text('Show all'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (shown.isEmpty)
                Text(
                  selected == null
                      ? 'No visits this month.'
                      : 'No visits on this day.',
                  style: context.detailStyle,
                )
              else
                VisitList(visits: shown),
            ];
          },
        ),
      ],
    );
  }
}
