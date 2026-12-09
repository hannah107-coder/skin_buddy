import 'package:flutter/material.dart';

import 'care_calendar_dates.dart';
import 'care_log.dart';

class CareMonthCalendar extends StatefulWidget {
  const CareMonthCalendar({
    super.key,
    required this.selected,
    required this.today,
    required this.hasEntry,
    required this.onSelected,
  });

  final DateTime selected;
  final DateTime today;
  final bool Function(DateTime) hasEntry;
  final ValueChanged<DateTime> onSelected;

  @override
  State<CareMonthCalendar> createState() => _CareMonthCalendarState();
}

class _CareMonthCalendarState extends State<CareMonthCalendar> {
  static const _weekdays = ['日', '一', '二', '三', '四', '五', '六'];
  static final _first = DateTime(2020);
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  @override
  void didUpdateWidget(covariant CareMonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(oldWidget.selected, widget.selected)) {
      _month = DateTime(widget.selected.year, widget.selected.month);
    }
  }

  void _pick(DateTime date) {
    if (!DateUtils.isSameMonth(date, _month)) {
      setState(() => _month = DateTime(date.year, date.month));
    }
    widget.onSelected(date);
  }

  void _step(int direction) =>
      setState(() => _month = DateTime(_month.year, _month.month + direction));

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(widget.today);
    final todayMonth = DateTime(today.year, today.month);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final days = careMonthDays(_month);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 8, 5, 10),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_month.year}年${_month.month}月',
                      key: const Key('care-calendar-month'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '上個月',
                    icon: const Icon(Icons.arrow_drop_up, size: 27),
                    onPressed: _month.isAfter(_first) ? () => _step(-1) : null,
                  ),
                  IconButton(
                    tooltip: '下個月',
                    icon: const Icon(Icons.arrow_drop_down, size: 27),
                    onPressed: _month.isBefore(todayMonth)
                        ? () => _step(1)
                        : null,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 32,
              child: Row(
                children: [
                  for (final text in _weekdays)
                    Expanded(
                      child: Center(
                        child: Text(
                          text,
                          semanticsLabel: '星期$text',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            for (var row = 0; row < 6; row++)
              Row(
                children: [
                  for (final date in days.skip(row * 7).take(7))
                    Expanded(child: _day(date, today, theme)),
                ],
              ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(Icons.circle, color: colors.primary, size: 6),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text('有照護紀錄', style: TextStyle(fontSize: 11)),
                  ),
                  if (!DateUtils.isSameDay(widget.selected, today) ||
                      !_month.isAtSameMomentAs(todayMonth))
                    TextButton(
                      onPressed: () => _pick(today),
                      child: const Text('回到今天'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(DateTime day, DateTime today, ThemeData theme) {
    final colors = theme.colorScheme;
    final selected = DateUtils.isSameDay(widget.selected, day);
    final isToday = DateUtils.isSameDay(today, day);
    final available = !day.isBefore(_first) && !day.isAfter(today);
    final outside = !DateUtils.isSameMonth(day, _month);
    final muted = outside || !available;
    final recorded = available && widget.hasEntry(day);
    final caption = careCalendarCaption(day);
    final foreground = selected
        ? colors.onPrimary
        : muted
        ? colors.onSurfaceVariant.withValues(alpha: .66)
        : colors.onSurface;
    final label =
        '${day.year}年${day.month}月${day.day}日'
        '${isToday ? '，今天' : ''}${caption == null ? '' : '，$caption'}${recorded ? '，有照護紀錄' : ''}';
    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      label: label,
      child: InkWell(
        key: ValueKey('care-day-${dayKey(day)}'),
        borderRadius: BorderRadius.circular(26),
        onTap: available ? () => _pick(day) : null,
        child: ExcludeSemantics(
          child: SizedBox(
            height: 54,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? colors.primary : null,
                    border: isToday && !selected
                        ? Border.all(color: colors.primary)
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 1,
                      vertical: 3,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.15,
                              color: foreground,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          if (caption != null)
                            Text(
                              caption,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.25,
                                color: foreground,
                              ),
                            ),
                          const SizedBox(height: 2),
                          SizedBox(
                            height: 4,
                            child: recorded
                                ? Icon(
                                    Icons.circle,
                                    size: 4,
                                    color: selected
                                        ? colors.onPrimary
                                        : colors.primary,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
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
