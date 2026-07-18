import 'month_key.dart';

enum RangePreset { thisMonth, lastMonth, last3Months, thisYear, custom }

/// Rango de tiempo semiabierto `[start, endExclusive)` usado por el dashboard,
/// la lista de movimientos y los informes.
class TimeRange {
  final RangePreset preset;
  final DateTime start;

  /// Primer día FUERA del rango (facilita las comparaciones `date < end`).
  final DateTime endExclusive;

  const TimeRange._(this.preset, this.start, this.endExclusive);

  factory TimeRange.thisMonth(DateTime now) => TimeRange._(
        RangePreset.thisMonth,
        DateTime(now.year, now.month, 1),
        DateTime(now.year, now.month + 1, 1),
      );

  factory TimeRange.lastMonth(DateTime now) => TimeRange._(
        RangePreset.lastMonth,
        DateTime(now.year, now.month - 1, 1),
        DateTime(now.year, now.month, 1),
      );

  /// Mes actual + los dos anteriores, completos hasta fin del mes actual.
  factory TimeRange.last3Months(DateTime now) => TimeRange._(
        RangePreset.last3Months,
        DateTime(now.year, now.month - 2, 1),
        DateTime(now.year, now.month + 1, 1),
      );

  factory TimeRange.thisYear(DateTime now) => TimeRange._(
        RangePreset.thisYear,
        DateTime(now.year, 1, 1),
        DateTime(now.year + 1, 1, 1),
      );

  /// Rango personalizado con ambos extremos incluidos.
  factory TimeRange.custom(DateTime from, DateTime to) {
    final a = dateOnly(from);
    final b = dateOnly(to);
    final lo = a.isBefore(b) ? a : b;
    final hi = a.isBefore(b) ? b : a;
    return TimeRange._(
        RangePreset.custom, lo, hi.add(const Duration(days: 1)));
  }

  bool contains(DateTime d) =>
      !d.isBefore(start) && d.isBefore(endExclusive);

  /// Último día incluido en el rango.
  DateTime get lastDay => endExclusive.subtract(const Duration(days: 1));

  int get dayCount => endExclusive.difference(start).inDays;

  /// Llaves de mes cubiertas (total o parcialmente) por el rango,
  /// en orden ascendente. Se usa para los gráficos mensuales.
  List<int> get monthKeys {
    final first = monthKey(start);
    final last = monthKey(lastDay);
    return [for (var k = first; k <= last; k++) k];
  }

  @override
  bool operator ==(Object other) =>
      other is TimeRange &&
      other.preset == preset &&
      other.start == start &&
      other.endExclusive == endExclusive;

  @override
  int get hashCode => Object.hash(preset, start, endExclusive);
}
