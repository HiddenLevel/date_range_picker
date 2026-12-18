import 'package:material_ui/material_ui.dart';
import 'package:flutter_date_range_picker/flutter_date_range_picker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Finder fieldWithLabel(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextFormField));

  group('DayNamesRow Widget', () {
    testWidgets('renders correctly with default week days', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DayNamesRow(textStyle: kTheme.dayNameTextStyle)),
        ),
      );

      for (var day in defaultWeekDays()) {
        expect(find.text(day), findsOneWidget);
      }
    });
  });

  group('DateRangePickerWidget', () {
    testWidgets('renders correctly and initializes with initial dateRange', (
      WidgetTester tester,
    ) async {
      final initialDateRange = DateRange(
        DateTime(2023, 1, 1),
        DateTime(2023, 1, 5),
      );
      final minDate = DateTime(2022, 1, 1);
      final maxDate = DateTime(2023, 12, 31);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: DateRangePickerWidget(
                initialDateRange: initialDateRange,
                minDate: minDate,
                maxDate: maxDate,
                onDateRangeChanged: (DateRange? dateRange) {},
              ),
            ),
          ),
        ),
      );

      expect(find.byType(DateRangePickerWidget), findsOneWidget);
      expect(find.byType(MonthSelectorAndDoubleIndicator), findsOneWidget);
      expect(find.byType(DayNamesRow), findsNWidgets(2));
      expect(find.byType(MonthWrapWidget), findsNWidgets(2));
      expect(find.byType(DayTileWidget), findsWidgets);
    });

    testWidgets('validates minutes using HH:mm:ss', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 1, 10, 34, 56),
                DateTime(2023, 1, 2, 11, 34, 56),
              ),
              onDateRangeChanged: (_) {},
            ),
          ),
        ),
      );

      final startTimeField = tester.widget<TextFormField>(
        fieldWithLabel('Start time'),
      );

      expect(startTimeField.validator?.call('10:34:56'), isNull);
      expect(startTimeField.validator?.call('10:70:56'), 'Invalid time');
    });

    testWidgets('rejects an end time before the selected start time', (
      tester,
    ) async {
      DateRange? changedRange;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 1, 10),
                DateTime(2023, 1, 1, 12),
              ),
              onDateRangeChanged: (range) => changedRange = range,
            ),
          ),
        ),
      );

      await tester.enterText(fieldWithLabel('End time'), '01:00:00');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(changedRange?.start, DateTime(2023, 1, 1, 10));
      expect(changedRange?.end, DateTime(2023, 1, 1, 12));
      expect(
        tester
            .widget<TextFormField>(fieldWithLabel('End time'))
            .controller
            ?.text,
        '12:00:00',
      );
    });

    testWidgets('preserves incomplete field text across calendar rebuilds', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 1, 10),
                DateTime(2023, 1, 2, 12),
              ),
              onDateRangeChanged: (_) {},
            ),
          ),
        ),
      );

      await tester.enterText(fieldWithLabel('Start date'), '2023/01/0');
      await tester.tap(find.byIcon(Icons.keyboard_arrow_right));
      await tester.pump();

      expect(
        tester
            .widget<TextFormField>(fieldWithLabel('Start date'))
            .controller
            ?.text,
        '2023/01/0',
      );
    });

    testWidgets('updates the calendar when a complete date is entered', (
      tester,
    ) async {
      final pickerKey = GlobalKey<DateRangePickerWidgetState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              key: pickerKey,
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 10, 8),
                DateTime(2023, 1, 20, 18),
              ),
              onDateRangeChanged: (_) {},
            ),
          ),
        ),
      );

      await tester.enterText(fieldWithLabel('Start date'), '2023/01/05');
      await tester.pump();

      expect(
        pickerKey.currentState!.controller.startDate,
        DateTime(2023, 1, 5, 8),
      );
      final selectedDay = tester.widget<DayTileWidget>(
        find.byWidgetPredicate(
          (widget) =>
              widget is DayTileWidget && widget.value == DateTime(2023, 1, 5),
        ),
      );
      expect(selectedDay.color, kTheme.selectedColor);
    });

    testWidgets('quick ranges preserve their supplied dates and times', (
      tester,
    ) async {
      final pickerKey = GlobalKey<DateRangePickerWidgetState>();
      DateRange? changedRange;
      final preset = DateRange(
        DateTime(2023, 1, 1, 12, 30, 15),
        DateTime(2023, 1, 8, 12, 30, 15),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              key: pickerKey,
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 2, 8),
                DateTime(2023, 1, 3, 18),
              ),
              quickDateRanges: [
                QuickDateRange(dateRange: preset, label: 'Last 7 days'),
              ],
              onDateRangeChanged: (range) => changedRange = range,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Last 7 days'));
      await tester.pump();

      expect(pickerKey.currentState!.controller.dateRange?.start, preset.start);
      expect(pickerKey.currentState!.controller.dateRange?.end, preset.end);
      expect(
        changedRange?.end.difference(changedRange!.start),
        const Duration(days: 7),
      );
    });

    testWidgets('disposes persistent text controllers with the picker', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              doubleMonth: false,
              initialDateRange: DateRange(
                DateTime(2023, 1, 1, 10),
                DateTime(2023, 1, 2, 12),
              ),
              onDateRangeChanged: (_) {},
            ),
          ),
        ),
      );
      final textController = tester
          .widget<TextFormField>(fieldWithLabel('Start date'))
          .controller!;

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));

      expect(() => textController.addListener(() {}), throwsFlutterError);
    });

    testWidgets('synchronizes changed range and constraints', (tester) async {
      final pickerKey = GlobalKey<DateRangePickerWidgetState>();

      Widget buildPicker(DateRange range, DateTime minDate) => MaterialApp(
        home: Scaffold(
          body: DateRangePickerWidget(
            key: pickerKey,
            doubleMonth: false,
            initialDateRange: range,
            minDate: minDate,
            onDateRangeChanged: (_) {},
          ),
        ),
      );

      await tester.pumpWidget(
        buildPicker(
          DateRange(DateTime(2023, 1, 1, 10), DateTime(2023, 1, 2, 12)),
          DateTime(2022, 1, 1),
        ),
      );
      await tester.pumpWidget(
        buildPicker(
          DateRange(DateTime(2023, 1, 1, 14), DateTime(2023, 1, 2, 18)),
          DateTime(2023, 1, 1),
        ),
      );

      expect(
        pickerKey.currentState!.controller.startDate,
        DateTime(2023, 1, 1, 14),
      );
      expect(
        pickerKey.currentState!.controller.endDate,
        DateTime(2023, 1, 2, 18),
      );
      expect(pickerKey.currentState!.controller.minDate, DateTime(2023, 1, 1));
      expect(
        tester
            .widget<TextFormField>(fieldWithLabel('Start time'))
            .controller
            ?.text,
        '14:00:00',
      );
    });

    for (final editEndFirst in [true, false]) {
      testWidgets(
        'dialog saves both times when ${editEndFirst ? 'end' : 'start'} is edited first',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(1200, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final initialRange = DateRange(
            DateTime(2023, 1, 1, 10),
            DateTime(2023, 1, 2, 12),
          );
          DateRange? result;
          final changedRanges = <DateRange?>[];

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showDateRangePickerDialog(
                      context: context,
                      builder: (context, onDateRangeChanged) =>
                          DateRangePickerWidget(
                            initialDateRange: initialRange,
                            onDateRangeChanged: (range) {
                              changedRanges.add(range);
                              onDateRangeChanged(range);
                            },
                          ),
                    );
                  },
                  child: const Text('Open picker'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open picker'));
          await tester.pumpAndSettle();

          final firstLabel = editEndFirst ? 'End time' : 'Start time';
          final secondLabel = editEndFirst ? 'Start time' : 'End time';
          final firstValue = editEndFirst ? '18:30:00' : '08:30:00';
          final secondValue = editEndFirst ? '08:30:00' : '18:30:00';

          await tester.enterText(fieldWithLabel(firstLabel), firstValue);
          await tester.tap(fieldWithLabel(secondLabel));
          await tester.pump();
          await tester.enterText(fieldWithLabel(secondLabel), secondValue);
          expect(changedRanges.last?.start, DateTime(2023, 1, 1, 8, 30));
          expect(changedRanges.last?.end, DateTime(2023, 1, 2, 18, 30));
          await tester.tap(find.text('Confirm'));
          await tester.pumpAndSettle();

          expect(result?.start, DateTime(2023, 1, 1, 8, 30));
          expect(result?.end, DateTime(2023, 1, 2, 18, 30));
        },
      );
    }

    for (final editEndFirst in [true, false]) {
      testWidgets(
        'dialog saves both dates when ${editEndFirst ? 'end' : 'start'} is edited first',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(1200, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final initialRange = DateRange(
            DateTime(2023, 1, 10, 8, 30),
            DateTime(2023, 1, 20, 18, 30),
          );
          DateRange? result;

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showDateRangePickerDialog(
                      context: context,
                      builder: (context, onDateRangeChanged) =>
                          DateRangePickerWidget(
                            initialDateRange: initialRange,
                            onDateRangeChanged: onDateRangeChanged,
                          ),
                    );
                  },
                  child: const Text('Open picker'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open picker'));
          await tester.pumpAndSettle();

          final firstLabel = editEndFirst ? 'End date' : 'Start date';
          final secondLabel = editEndFirst ? 'Start date' : 'End date';
          final firstValue = editEndFirst ? '2023/01/25' : '2023/01/05';
          final secondValue = editEndFirst ? '2023/01/05' : '2023/01/25';

          await tester.enterText(fieldWithLabel(firstLabel), firstValue);
          await tester.tap(fieldWithLabel(secondLabel));
          await tester.pump();
          await tester.enterText(fieldWithLabel(secondLabel), secondValue);
          await tester.tap(find.text('Confirm'));
          await tester.pumpAndSettle();

          expect(result?.start, DateTime(2023, 1, 5, 8, 30));
          expect(result?.end, DateTime(2023, 1, 25, 18, 30));
        },
      );
    }
  });
}
