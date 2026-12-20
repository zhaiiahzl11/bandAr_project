import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

class AppCalendar extends StatelessWidget {
  const AppCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.onSelect,
    this.firstDate,
    this.lastDate,
  });

  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    final DateTime first = DateTime(month.year, month.month);
    final int daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final int leading = first.weekday % 7;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '${_monthName(month.month)} ${month.year}',
          style: textTheme.titleSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leading + daysInMonth,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: AppSpacing.xxs,
            crossAxisSpacing: AppSpacing.xxs,
          ),
          itemBuilder: (BuildContext context, int index) {
            if (index < leading) return const SizedBox.shrink();
            final int day = index - leading + 1;
            final DateTime date = DateTime(month.year, month.month, day);
            final bool enabled = _enabled(date);
            final bool isSelected =
                date.year == selected.year &&
                date.month == selected.month &&
                date.day == selected.day;
            return InkWell(
              onTap: enabled ? () => onSelect(date) : null,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.orange : null,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: textTheme.labelMedium?.copyWith(
                      color: !enabled
                          ? context.bandar.muted
                          : isSelected
                          ? AppColors.textOnOrange
                          : context.bandar.ink,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  bool _enabled(DateTime date) {
    if (firstDate != null && date.isBefore(_day(firstDate!))) return false;
    if (lastDate != null && date.isAfter(_day(lastDate!))) return false;
    return true;
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _monthName(int month) {
    const List<String> names = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[month - 1];
  }
}
