import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_date_range_picker/flutter_date_range_picker.dart';
import 'package:intl/intl.dart';

/// The default [CalendarTheme] used by the date range picker.
const CalendarTheme kTheme = CalendarTheme(
  selectedColor: Colors.blue,
  dayNameTextStyle: TextStyle(color: Colors.black45, fontSize: 10),
  inRangeColor: Color(0xFFD9EDFA),
  inRangeTextStyle: TextStyle(color: Colors.blue),
  selectedTextStyle: TextStyle(color: Colors.white),
  todayTextStyle: TextStyle(fontWeight: FontWeight.bold),
  defaultTextStyle: TextStyle(color: Colors.black, fontSize: 12),
  radius: 10,
  tileSize: 40,
  disabledTextStyle: TextStyle(color: Colors.grey),
);

/// A function that builds a day tile for the date range picker.
///
/// * [dayModel] - The model for the day tile to be built.
/// * [theme] - The theme to apply to the day tile.
/// * [onTap] - A callback function to be called when the day tile is tapped.
Widget kDayTileBuilder(
  DayModel dayModel,
  CalendarTheme theme,
  ValueChanged<DateTime> onTap,
) {
  TextStyle combinedTextStyle = theme.defaultTextStyle;

  if (dayModel.isToday) {
    combinedTextStyle = combinedTextStyle.merge(theme.todayTextStyle);
  }

  if (dayModel.isInRange) {
    combinedTextStyle = combinedTextStyle.merge(theme.inRangeTextStyle);
  }

  if (dayModel.isSelected) {
    combinedTextStyle = combinedTextStyle.merge(theme.selectedTextStyle);
  }

  if (!dayModel.isSelectable) {
    combinedTextStyle = combinedTextStyle.merge(theme.disabledTextStyle);
  }

  return DayTileWidget(
    size: theme.tileSize,
    textStyle: combinedTextStyle,
    backgroundColor: dayModel.isInRange ? theme.inRangeColor : null,
    color: dayModel.isSelected ? theme.selectedColor : null,
    text: dayModel.date.day.toString(),
    value: dayModel.date,
    onTap: dayModel.isSelectable ? onTap : null,
    radius: BorderRadius.horizontal(
      left: Radius.circular(
        dayModel.isEnd && dayModel.isInRange ? 0 : theme.radius,
      ),
      right: Radius.circular(
        dayModel.isStart && dayModel.isInRange ? 0 : theme.radius,
      ),
    ),
    backgroundRadius: BorderRadius.horizontal(
      left: Radius.circular(dayModel.isStart ? theme.radius : 0),
      right: Radius.circular(dayModel.isEnd ? theme.radius : 0),
    ),
  );
}

/// A widget that displays the names of the days of the week for the date range picker.
class DayNamesRow extends StatelessWidget {
  /// Creates a [DayNamesRow].
  ///
  /// * [key] - The [Key] for this widget.
  /// * [textStyle] - The style to apply to the day names text.
  /// * [weekDays] - The names of the days of the week to display. If null, defaults to the default week days.
  DayNamesRow({super.key, required this.textStyle, List<String>? weekDays})
    : weekDays = weekDays ?? defaultWeekDays();

  final TextStyle textStyle;
  final List<String> weekDays;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var day in weekDays)
          Expanded(
            child: Center(child: Text(day, style: textStyle)),
          ),
      ],
    );
  }
}

/// A widget that displays a date range picker.
///
/// The onDateRangeChanged callback is called whenever the selected date range
/// is changed.
///
/// The initialDisplayedDate is the date that is initially displayed when the
/// picker is opened. If no initial date is provided, the current date is used.
///
/// The minimumDateRangeLength and maximumDateRangeLength properties can be used
/// to limit the length of the selected date range.
///
/// The doubleMonth property can be set to true to display two months at a time.
///
/// The disabledDates property can be used to disable specific dates.
///
/// The quickDateRanges property can be used to display a list of quick selection
/// dateRanges at the top of the picker.
///
/// The height property can be used to set the height of the picker.
///
/// The theme property can be used to customize the appearance of the picker.
class DateRangePickerWidget extends StatefulWidget {
  const DateRangePickerWidget({
    super.key,
    required this.onDateRangeChanged,
    this.initialDisplayedDate,
    this.minimumDateRangeLength,
    this.initialDateRange,
    this.minDate,
    this.maxDate,
    this.theme = kTheme,
    this.maximumDateRangeLength,
    this.disabledDates = const [],
    this.quickDateRanges = const [],
    this.doubleMonth = true,
    this.height = 600,
    this.displayMonthsSeparator = true,
    this.separatorThickness = 1,
    this.minimunHTimeDiff = 1,
    this.useUtc = false,
  });

  /// Called whenever the selected date range is changed.
  final ValueChanged<DateRange?> onDateRangeChanged;

  /// A list of quick selection dateRanges displayed at the top of the picker.
  final List<QuickDateRange> quickDateRanges;

  /// The initial selected date range.
  final DateRange? initialDateRange;

  /// The maximum length of the selected date range.
  final int? maximumDateRangeLength;

  /// The minimum length of the selected date range.
  final int? minimumDateRangeLength;

  /// The minimum time hour difference between the date range.
  final int minimunHTimeDiff;

  /// Set to true to display two months at a time.
  final bool doubleMonth;

  /// The earliest selectable date.
  final DateTime? minDate;

  /// The latest selectable date.
  final DateTime? maxDate;

  /// The date that is initially displayed when the picker is opened.
  final DateTime? initialDisplayedDate;

  /// The height of the picker.
  final double height;

  /// A list of dates that are disabled and cannot be selected.
  final List<DateTime> disabledDates;

  /// The theme used to customize the appearance of the picker.
  final CalendarTheme theme;

  /// Used to either display or hide the vertical separator between months if [doubleMonth] mode is active
  final bool displayMonthsSeparator;

  /// Thickness of the vertical separator between months if [doubleMonth] mode is active
  final double separatorThickness;

  /// If any of the dates generated should be in UTC.
  final bool useUtc;

  @override
  State<DateRangePickerWidget> createState() => DateRangePickerWidgetState();
}

class DateRangePickerWidgetState extends State<DateRangePickerWidget> {
  late RangePickerController controller;
  late CalendarWidgetController calendarController;
  late StreamSubscription<void> subscription;

  @override
  void initState() {
    super.initState();
    _createControllers(
      dateRange: widget.initialDateRange,
      currentMonth:
          widget.initialDisplayedDate ??
          widget.initialDateRange?.start ??
          DateTime.now(),
    );
  }

  void _createControllers({
    required DateRange? dateRange,
    required DateTime currentMonth,
  }) {
    controller = RangePickerController(
      dateRange: dateRange,
      minDate: widget.minDate,
      maxDate: widget.maxDate,
      onDateRangeChanged: widget.onDateRangeChanged,
      disabledDates: widget.disabledDates,
      minimumDateRangeLength: widget.minimumDateRangeLength,
      maximumDateRangeLength: widget.maximumDateRangeLength,
      minimunHTimeDiff: widget.minimunHTimeDiff,
      utc: widget.useUtc,
    );
    calendarController = CalendarWidgetController(
      controller: controller,
      currentMonth: currentMonth,
    );
    subscription = calendarController.updateStream.listen((event) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant DateRangePickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    final initialRangeChanged = !_sameDateRange(
      oldWidget.initialDateRange,
      widget.initialDateRange,
    );
    final displayedDateChanged =
        oldWidget.initialDisplayedDate != widget.initialDisplayedDate;
    // These values are final on RangePickerController, so changing either one
    // requires replacing the controller while retaining the current range.
    final immutableConfigurationChanged =
        oldWidget.minimunHTimeDiff != widget.minimunHTimeDiff ||
        oldWidget.useUtc != widget.useUtc;

    if (!initialRangeChanged &&
        !displayedDateChanged &&
        !immutableConfigurationChanged) {
      // Update mutable configuration in place. Replacing the controller for a
      // callback-only rebuild would discard in-progress text field edits.
      controller
        ..minDate = widget.minDate
        ..maxDate = widget.maxDate
        ..minimumDateRangeLength = widget.minimumDateRangeLength
        ..maximumDateRangeLength = widget.maximumDateRangeLength
        ..disabledDates = widget.disabledDates
        ..onDateRangeChanged = widget.onDateRangeChanged;
      return;
    }

    final previousCalendarController = calendarController;
    final previousSubscription = subscription;

    _createControllers(
      dateRange: initialRangeChanged
          ? widget.initialDateRange
          : controller.dateRange,
      currentMonth: displayedDateChanged && widget.initialDisplayedDate != null
          ? widget.initialDisplayedDate!
          : calendarController.currentMonth,
    );

    previousSubscription.cancel();
    previousCalendarController.dispose();
  }

  bool _sameDateRange(DateRange? first, DateRange? second) {
    if (first == null || second == null) return first == second;
    // DateRange equality intentionally ignores time, but widget
    // synchronization must detect time-only changes as well.
    return first.start == second.start && first.end == second.end;
  }

  @override
  void dispose() {
    subscription.cancel();
    calendarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: widget.theme.tileSize * 7 * (widget.doubleMonth ? 2 : 1),
          child: MonthSelectorAndDoubleIndicator(
            doubleMonth: widget.doubleMonth,
            onPrevious: calendarController.previous,
            onNext: calendarController.next,
            currentMonth: calendarController.currentMonth,
            nextMonth: calendarController.nextMonth,
            style: widget.theme.monthTextStyle,
          ),
        ),
        const SizedBox(height: 20),
        IntrinsicHeight(
          child: Row(
            children: [
              EnrichedMonthWrapWidget(
                theme: widget.theme,
                onDateChanged: calendarController.onDateChanged,
                days: calendarController.retrieveDatesForMonth(),
                delta: calendarController.retrieveDeltaForMonth(),
                rangePickerController: controller,
                calendarWidgetController: calendarController,
                use: widget.doubleMonth ? 0 : 2,
              ),
              if (widget.doubleMonth) ...{
                if (widget.displayMonthsSeparator)
                  VerticalDivider(
                    thickness: widget.separatorThickness,
                    color: widget.theme.separatorColor,
                  ),
                EnrichedMonthWrapWidget(
                  theme: widget.theme,
                  onDateChanged: calendarController.onDateChanged,
                  days: calendarController.retrieveDatesForNextMonth(),
                  delta: calendarController.retrieveDeltaForNextMonth(),
                  rangePickerController: controller,
                  calendarWidgetController: calendarController,
                  use: 1,
                ),
              },
            ],
          ),
        ),
      ],
    );

    if (widget.quickDateRanges.isNotEmpty) {
      child = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 150,
            child: QuickSelectorWidget(
              selectedDateRange: controller.dateRange,
              quickDateRanges: widget.quickDateRanges,
              onDateRangeChanged: (dateRange) {
                calendarController.setDateRange(
                  dateRange,
                  preserveExistingTimes: false,
                );
              },
              theme: widget.theme,
            ),
          ),
          Container(
            color: Colors.black12,
            width: 1,
            height: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child,
          if (widget.quickDateRanges.isNotEmpty) const SizedBox(width: 16),
        ],
      );
    }

    return SizedBox(height: widget.height, child: child);
  }
}

/// A widget that displays a vertical column of days in a month grid, along with the day names row.
class EnrichedMonthWrapWidget extends StatefulWidget {
  const EnrichedMonthWrapWidget({
    super.key,
    required this.theme,
    required this.onDateChanged,
    required this.days,
    required this.delta,
    required this.rangePickerController,
    required this.calendarWidgetController,
    this.minHTimeDiff = 1,
    required this.use,
  });

  /// The theme to use for the calendar.
  final CalendarTheme theme;

  /// A callback that is called when the selected date changes.
  final ValueChanged<DateTime> onDateChanged;

  /// The days to display in the month grid.
  final List<DayModel> days;

  /// The number of days to pad at the beginning of the grid.
  final int delta;

  final int use;

  final RangePickerController rangePickerController;

  final CalendarWidgetController calendarWidgetController;

  final int minHTimeDiff;

  @override
  State<EnrichedMonthWrapWidget> createState() =>
      _EnrichedMonthWrapWidgetState();
}

class _EnrichedMonthWrapWidgetState extends State<EnrichedMonthWrapWidget> {
  // Controllers are owned by the State so text, cursor, and selection survive
  // calendar navigation and other picker rebuilds.
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _startTimeController;
  late final TextEditingController _endTimeController;
  DateTime? _lastStartDate;
  DateTime? _lastEndDate;
  // Prevent model-to-field synchronization from being interpreted as a fresh
  // user edit by the controller listeners below.
  bool _updatingControllerText = false;

  final DateFormat dateFormat = DateFormat('yyyy/MM/dd');
  final DateFormat timeFormat = DateFormat('HH:mm:ss');

  @override
  void initState() {
    super.initState();
    _lastStartDate = widget.rangePickerController.startDate;
    _lastEndDate = widget.rangePickerController.endDate;
    _startDateController = TextEditingController(
      text: _formatDate(_lastStartDate),
    );
    _endDateController = TextEditingController(text: _formatDate(_lastEndDate));
    _startTimeController = TextEditingController(
      text: durationToString(widget.rangePickerController.startTime),
    );
    _endTimeController = TextEditingController(
      text: _lastEndDate == null
          ? ''
          : durationToString(widget.rangePickerController.endTime),
    );
    // Commit complete values immediately. Save/Confirm can otherwise run
    // before the focused field receives an editing-complete or focus-loss
    // callback.
    _startDateController.addListener(_commitStartDateIfComplete);
    _endDateController.addListener(_commitEndDateIfComplete);
    _startTimeController.addListener(_commitStartTimeIfComplete);
    _endTimeController.addListener(_commitEndTimeIfComplete);
  }

  void _commitStartDateIfComplete() =>
      _commitDateIfComplete(true, _startDateController);

  void _commitEndDateIfComplete() =>
      _commitDateIfComplete(false, _endDateController);

  void _commitDateIfComplete(
    bool isStartDate,
    TextEditingController controller,
  ) {
    // Preserve partial input while only committing a complete yyyy/MM/dd value.
    if (_updatingControllerText || controller.text.length != 10) return;
    try {
      dateFormat.parseStrict(controller.text, widget.rangePickerController.utc);
      _checkDateSelection(isStartDate, controller);
    } on FormatException {
      // Keep the incomplete or invalid value available for correction.
    }
  }

  void _commitStartTimeIfComplete() =>
      _commitTimeIfComplete(true, _startTimeController);

  void _commitEndTimeIfComplete() =>
      _commitTimeIfComplete(false, _endTimeController);

  void _commitTimeIfComplete(
    bool isStartTime,
    TextEditingController controller,
  ) {
    // Preserve partial input while only committing a complete HH:mm:ss value.
    if (_updatingControllerText || controller.text.length != 8) return;
    try {
      timeFormat.parseStrict(controller.text);
      _checkTimeSelection(isStartTime, controller);
    } on FormatException {
      // Keep the incomplete or invalid value available for correction.
    }
  }

  void _setControllerText(TextEditingController controller, String text) {
    // Assigning controller.text notifies listeners synchronously, hence the
    // guard must surround the assignment rather than a later rebuild.
    _updatingControllerText = true;
    controller.text = text;
    _updatingControllerText = false;
  }

  @override
  void didUpdateWidget(covariant EnrichedMonthWrapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final startDate = widget.rangePickerController.startDate;
    final endDate = widget.rangePickerController.endDate;

    // Refresh fields only when the model value changes. Unrelated rebuilds must
    // not overwrite a partial value that the user is still typing.
    if (startDate != _lastStartDate) {
      _lastStartDate = startDate;
      _setControllerText(_startDateController, _formatDate(startDate));
      _setControllerText(
        _startTimeController,
        durationToString(widget.rangePickerController.startTime),
      );
    }
    if (endDate != _lastEndDate) {
      _lastEndDate = endDate;
      _setControllerText(_endDateController, _formatDate(endDate));
      _setControllerText(
        _endTimeController,
        endDate == null
            ? ''
            : durationToString(widget.rangePickerController.endTime),
      );
    }
  }

  String _formatDate(DateTime? date) =>
      date == null ? '' : dateFormat.format(date);

  @override
  void dispose() {
    _startDateController.removeListener(_commitStartDateIfComplete);
    _endDateController.removeListener(_commitEndDateIfComplete);
    _startTimeController.removeListener(_commitStartTimeIfComplete);
    _endTimeController.removeListener(_commitEndTimeIfComplete);
    _startDateController.dispose();
    _endDateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.theme.tileSize * 7,
      child: Column(
        children: [
          DayNamesRow(textStyle: widget.theme.dayNameTextStyle),
          const SizedBox(height: 16),
          MonthWrapWidget(
            days: widget.days,
            delta: widget.delta,
            dayTileBuilder: (dayModel) =>
                kDayTileBuilder(dayModel, widget.theme, widget.onDateChanged),
            placeholderBuilder: (index) => buildPlaceholder(),
          ),
          if (widget.use == 0)
            Row(children: [getDateFormInput(true), getTimeFormInput(true)]),
          if (widget.use == 1)
            Row(children: [getDateFormInput(false), getTimeFormInput(false)]),
          if (widget.use == 2)
            Column(
              children: [
                Row(children: [getDateFormInput(true), getTimeFormInput(true)]),
                const SizedBox(height: 5),
                Row(
                  children: [getDateFormInput(false), getTimeFormInput(false)],
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// A placeholder widget to use for days that do not exist in the current month.
  SizedBox buildPlaceholder() =>
      SizedBox(width: widget.theme.tileSize, height: widget.theme.tileSize);

  /// Only supports YYYY/MM/DD format.
  Widget getDateFormInput(bool isStartDate) {
    String label = 'Start date';
    TextEditingController controller = _startDateController;

    if (!isStartDate) {
      label = 'End date';
      controller = _endDateController;
    }

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            isDense: true,
            border: const OutlineInputBorder(borderSide: BorderSide()),
            errorBorder: const OutlineInputBorder(borderSide: BorderSide()),
            labelText: label,
            hintText: 'YYYY/MM/DD',
            hintStyle: const TextStyle(fontStyle: FontStyle.italic),
          ),
          validator: (startDate) {
            if (startDate == null) {
              return "$label required.";
            }
            try {
              dateFormat.parseStrict(startDate);
            } catch (e) {
              return "Invalid date";
            }
            return null;
          },
          onChanged: (value) {},
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp("[0-9/]")),
            LengthLimitingTextInputFormatter(10),
            DateFormatter(maxYear: widget.rangePickerController.maxDate?.year),
          ],
          onEditingComplete: () {
            _checkDateSelection(isStartDate, controller);
          },
          onTapOutside: (_) {
            //_checkDateSelection(isStartDate, controller);
          },
        ),
      ),
    );
  }

  void _checkDateSelection(bool isStartDate, TextEditingController controller) {
    try {
      DateTime latestDt = dateFormat.parseStrict(
        controller.text,
        widget.rangePickerController.utc,
      );
      final dateRange = widget.rangePickerController.dateRange;
      if (isStartDate) {
        if (widget.rangePickerController.minDate != null &&
            latestDt != widget.rangePickerController.minDate) {
          assert(latestDt.isAfter(widget.rangePickerController.minDate!));
        } else if (dateRange != null) {
          assert(
            dateRange.end.difference(latestDt) >
                Duration(hours: widget.minHTimeDiff),
          );
        }
        if (widget.calendarWidgetController.controller.endDate != null) {
          assert(
            widget.calendarWidgetController.controller.endDate!.isAfter(
              latestDt,
            ),
          );
          widget.calendarWidgetController.setDateRange(
            DateRange(
              latestDt,
              widget.calendarWidgetController.controller.endDate!,
            ),
          );
        } else {
          widget.onDateChanged(latestDt);
        }
      } else {
        if (widget.rangePickerController.maxDate != null &&
            latestDt != widget.rangePickerController.maxDate) {
          assert(latestDt.isBefore(widget.rangePickerController.maxDate!));
        } else if (dateRange != null) {
          assert(
            latestDt.difference(dateRange.start) >
                Duration(hours: widget.minHTimeDiff),
          );
        }
        if (widget.calendarWidgetController.controller.startDate != null) {
          assert(
            widget.calendarWidgetController.controller.startDate!.isBefore(
              latestDt,
            ),
          );
          widget.calendarWidgetController.setDateRange(
            DateRange(
              widget.calendarWidgetController.controller.startDate!,
              latestDt,
            ),
          );
        } else {
          widget.onDateChanged(latestDt);
        }
      }
    } catch (e) {
      if (isStartDate) {
        _setControllerText(
          controller,
          widget.rangePickerController.prevStartDate == null
              ? ""
              : dateFormat.format(widget.rangePickerController.prevStartDate!),
        );
      } else {
        _setControllerText(
          controller,
          widget.rangePickerController.prevEndDate == null
              ? ""
              : dateFormat.format(widget.rangePickerController.prevEndDate!),
        );
      }
      return;
    }
  }

  void _checkTimeSelection(bool isStartTime, TextEditingController controller) {
    try {
      Duration duration = parseDuration(controller.text);
      final dateRange = widget.rangePickerController.dateRange;
      if (isStartTime) {
        if (dateRange != null) {
          assert(
            dateRange.end.difference(
                  dateOnly(
                    dateRange.start,
                    dateRange.start.isUtc,
                  ).add(duration),
                ) >
                Duration(hours: widget.minHTimeDiff),
          );
        }
        widget.rangePickerController.startTime = duration;
      } else {
        if (dateRange != null) {
          // Rebuild the end instant from its calendar date and the newly typed
          // time. Adding the duration to dateRange.end would double-count its
          // existing time component.
          final endDateTime = dateOnly(
            dateRange.end,
            dateRange.end.isUtc,
          ).add(duration);
          assert(
            endDateTime.difference(dateRange.start) >
                Duration(hours: widget.minHTimeDiff),
          );
        }
        widget.rangePickerController.endTime = duration;
      }
    } catch (e) {
      if (isStartTime) {
        controller.text = durationToString(
          widget.rangePickerController.startTime,
        );
      } else {
        controller.text = durationToString(
          widget.rangePickerController.endTime,
        );
      }
      return;
    }
  }

  /// Only supports HH:mm:ss format.
  Widget getTimeFormInput(bool isStartTime) {
    String label = 'Start time';
    TextEditingController controller = _startTimeController;

    if (!isStartTime) {
      label = 'End time';
      controller = _endTimeController;
    }

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            isDense: true,
            border: const OutlineInputBorder(borderSide: BorderSide()),
            errorBorder: const OutlineInputBorder(borderSide: BorderSide()),
            labelText: label,
            hintText: '00:00:00',
            hintStyle: const TextStyle(fontStyle: FontStyle.italic),
          ),
          validator: (dateTime) {
            if (dateTime == null) {
              return "$label required.";
            }
            try {
              timeFormat.parseStrict(dateTime);
            } catch (e) {
              return "Invalid time";
            }
            return null;
          },
          onChanged: (value) {},
          enabled: isStartTime
              ? widget.calendarWidgetController.controller.startDate != null
              : widget.calendarWidgetController.controller.endDate != null,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp("[0-9:]")),
            LengthLimitingTextInputFormatter(8),
            TimeFormatter(),
          ],
          onEditingComplete: () {
            _checkTimeSelection(isStartTime, controller);
          },
          onTapOutside: (_) {
            _checkTimeSelection(isStartTime, controller);
          },
        ),
      ),
    );
  }
}
