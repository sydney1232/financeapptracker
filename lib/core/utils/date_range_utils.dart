import 'package:intl/intl.dart';

/// Preset time periods supported across the dashboard, analytics, and exports.
enum AnalyticsPeriod {
  thisWeek('This Week'),
  thisMonth('This Month'),
  last3Months('Last 3 Months'),
  thisYear('This Year'),
  allTime('All Time');

  const AnalyticsPeriod(this.label);
  final String label;
}

/// Immutable inclusive-start, exclusive-end date range.
class DateRangeWindow {
  const DateRangeWindow({
    required this.start,
    required this.endExclusive,
    required this.label,
  });

  final DateTime start;
  final DateTime endExclusive;
  final String label;

  bool contains(DateTime date) {
    return !date.isBefore(start) && date.isBefore(endExclusive);
  }

  /// Inclusive end date for display (one day before [endExclusive]).
  DateTime get endInclusive => endExclusive.subtract(const Duration(days: 1));
}

abstract final class DateRangeUtils {
  static final DateFormat shortDate = DateFormat('MMM d, y');
  static final DateFormat monthYear = DateFormat('MMMM y');
  static final DateFormat shortMonth = DateFormat('MMM');
  static final DateFormat monthDay = DateFormat('MMM d');
  static final DateFormat isoDate = DateFormat('yyyy-MM-dd');
  static final DateFormat fileTimestamp = DateFormat('yyyyMMdd_HHmmss');

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  static DateTime startOfNextMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 1);

  /// Computes a [DateRangeWindow] for a given [period] relative to [anchor].
  static DateRangeWindow windowFor(AnalyticsPeriod period, {DateTime? anchor}) {
    final now = anchor ?? DateTime.now();
    final today = startOfDay(now);
    final tomorrow = today.add(const Duration(days: 1));

    switch (period) {
      case AnalyticsPeriod.thisWeek:
        final weekdayOffset = today.weekday - DateTime.monday;
        final weekStart = today.subtract(Duration(days: weekdayOffset));
        return DateRangeWindow(
          start: weekStart,
          endExclusive: tomorrow,
          label:
              '${monthDay.format(weekStart)} - ${monthDay.format(today)}',
        );
      case AnalyticsPeriod.thisMonth:
        final monthStart = startOfMonth(now);
        return DateRangeWindow(
          start: monthStart,
          endExclusive: startOfNextMonth(now),
          label: monthYear.format(monthStart),
        );
      case AnalyticsPeriod.last3Months:
        final start = DateTime(now.year, now.month - 2, 1);
        return DateRangeWindow(
          start: start,
          endExclusive: startOfNextMonth(now),
          label: '${shortMonth.format(start)} - ${monthYear.format(now)}',
        );
      case AnalyticsPeriod.thisYear:
        final yearStart = DateTime(now.year, 1, 1);
        return DateRangeWindow(
          start: yearStart,
          endExclusive: DateTime(now.year + 1, 1, 1),
          label: '${now.year}',
        );
      case AnalyticsPeriod.allTime:
        return DateRangeWindow(
          start: DateTime(2000, 1, 1),
          endExclusive: DateTime(2100, 1, 1),
          label: 'All Time',
        );
    }
  }

  /// Returns a custom window spanning inclusive [startDate] to [endDate].
  static DateRangeWindow customWindow(DateTime startDate, DateTime endDate) {
    final s = startOfDay(startDate);
    final e = startOfDay(endDate).add(const Duration(days: 1));
    return DateRangeWindow(
      start: s,
      endExclusive: e,
      label: '${shortDate.format(s)} - ${shortDate.format(startOfDay(endDate))}',
    );
  }

  /// Returns a list of the last [count] calendar months ending with [anchor].
  static List<DateTime> recentMonths(int count, {DateTime? anchor}) {
    final now = anchor ?? DateTime.now();
    return List.generate(
      count,
      (index) => DateTime(now.year, now.month - (count - 1 - index), 1),
    );
  }
}
