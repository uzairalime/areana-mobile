import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../cubit/booking_state.dart';

/// Calendar for the venue's booking window.
/// Opens on the month that contains [initialDate], so the next open
/// days are on screen. Days outside [days] stay untappable.
Future<DateTime?> showBookableDatePicker(
  BuildContext context, {
  required List<DateTime> days,
  required DateTime initialDate,
}) {
  if (days.isEmpty) return Future.value();
  return showDialog<DateTime>(
    context: context,
    builder: (context) =>
        BookableDateDialog(days: days, initialDate: initialDate),
  );
}

class BookableDateDialog extends StatefulWidget {
  const BookableDateDialog({
    super.key,
    required this.days,
    required this.initialDate,
  });

  final List<DateTime> days;
  final DateTime initialDate;

  @override
  State<BookableDateDialog> createState() => _BookableDateDialogState();
}

class _BookableDateDialogState extends State<BookableDateDialog> {
  static const _months = [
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
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late DateTime _selected;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _selected = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _month = DateTime(_selected.year, _selected.month);
  }

  Set<String> get _open => {for (final day in widget.days) formatDate(day)};

  DateTime get _first => widget.days.first;

  DateTime get _last => widget.days.last;

  bool _isOpen(DateTime day) => _open.contains(formatDate(day));

  bool get _canGoBack {
    final previous = DateTime(_month.year, _month.month - 1);
    return !DateTime(_first.year, _first.month).isAfter(previous);
  }

  bool get _canGoForward {
    final next = DateTime(_month.year, _month.month + 1);
    return !DateTime(_last.year, _last.month).isBefore(next);
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final labels = MaterialLocalizations.of(context).narrowWeekdays;
    final start = DateTime(_month.year, _month.month);
    final lead = (start.weekday % 7 - firstWeekday + 7) % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const .symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Text(
            'Choose a date',
            style: context.textTheme.labelLarge?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: .w700,
            ),
          ),
          8.h,
          Text(
            'Open through ${_last.day} ${_shortMonths[_last.month - 1]}',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: .w800,
              fontSize: 20,
            ),
          ),
          16.h,
          Row(
            children: [
              Text(
                '${_months[_month.month - 1]} ${_month.year}',
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w800,
                ),
              ).expand(),
              IconButton(
                onPressed: _canGoBack
                    ? () => setState(() {
                        _month = DateTime(_month.year, _month.month - 1);
                      })
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: _canGoForward
                    ? () => setState(() {
                        _month = DateTime(_month.year, _month.month + 1);
                      })
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Text(
                  labels[(firstWeekday + i) % 7],
                  textAlign: .center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: .w700,
                  ),
                ).expand(),
            ],
          ),
          8.h,
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: lead + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 40,
            ),
            itemBuilder: (context, index) {
              if (index < lead) return const SizedBox.shrink();
              final day = DateTime(_month.year, _month.month, index - lead + 1);
              final open = _isOpen(day);
              final selected = formatDate(day) == formatDate(_selected);
              final color = selected
                  ? AppColors.onPrimary
                  : open
                  ? AppColors.text
                  : AppColors.textDisabled;
              final child = Text(
                '${day.day}',
                style: context.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: selected || open ? .w800 : .w600,
                ),
              );
              if (!open) return Center(child: child);
              return InkWell(
                onTap: () => setState(() => _selected = day),
                customBorder: const CircleBorder(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : null,
                    shape: .circle,
                  ),
                  child: Center(child: child),
                ),
              );
            },
          ),
          8.h,
          Row(
            mainAxisAlignment: .end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: _isOpen(_selected)
                    ? () => Navigator.of(context).pop(_selected)
                    : null,
                child: const Text('OK'),
              ),
            ],
          ),
        ],
      ).paddingAll(AppSizes.spaceMd),
    );
  }
}
