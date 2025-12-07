import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Cardio Duration Standardization Tests', () {
    // Logic copied from FitFlexWorkoutTrackerPage and FitFlexClientWorkoutHistoryPage
    String formatDuration(Duration duration) {
      return '${duration.inMinutes} min';
    }

    String getDurationUnit(Duration duration) {
      return 'min';
    }

    test('formatDuration always returns minutes', () {
      expect(formatDuration(const Duration(seconds: 30)),
          '0 min'); // 30 sec is 0 min
      expect(formatDuration(const Duration(minutes: 10)), '10 min');
      expect(formatDuration(const Duration(hours: 1)), '60 min');
      expect(formatDuration(const Duration(minutes: 90)), '90 min');
    });

    test('getDurationUnit always returns "min"', () {
      expect(getDurationUnit(const Duration(seconds: 30)), 'min');
      expect(getDurationUnit(const Duration(minutes: 10)), 'min');
      expect(getDurationUnit(const Duration(hours: 1)), 'min');
    });

    test('Input logic simulation', () {
      // Simulating the input logic in FitFlexWorkoutTrackerPage
      // final input = int.tryParse(p0) ?? 0;
      // Duration newDuration = Duration(minutes: input);

      int input = 30;
      Duration newDuration = Duration(minutes: input);
      expect(newDuration.inMinutes, 30);
      expect(newDuration.inSeconds, 1800);

      input = 90; // 1 hour 30 mins
      newDuration = Duration(minutes: input);
      expect(newDuration.inMinutes, 90);
      expect(newDuration.inHours, 1); // 1 hour
    });
  });
}
