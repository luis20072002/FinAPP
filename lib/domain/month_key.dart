/// Utilidades de calendario basadas en un "índice de mes" absoluto:
/// `monthKey = año * 12 + (mes - 1)`.
///
/// Ese entero permite comparar y avanzar meses con aritmética simple
/// (julio 2026 = 24313; agosto = 24314) y es lo que se guarda en
/// `recurring_expenses.lastConfirmedMonth`.
library;

int monthKey(DateTime d) => d.year * 12 + (d.month - 1);

/// Primer día del mes que representa [key].
DateTime monthKeyStart(int key) => DateTime(key ~/ 12, key % 12 + 1, 1);

/// Cantidad de días del mes de [key] (el "día 0" del mes siguiente).
int daysInMonthKey(int key) {
  final start = monthKeyStart(key);
  return DateTime(start.year, start.month + 1, 0).day;
}

/// Fecha sin componente de hora.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Fecha de cobro de un recurrente en el mes [key]: su `dayOfMonth`
/// ajustado a meses cortos (día 31 en febrero → 28/29).
DateTime chargeDateInMonth(int key, int dayOfMonth) {
  final start = monthKeyStart(key);
  final day = dayOfMonth.clamp(1, daysInMonthKey(key));
  return DateTime(start.year, start.month, day);
}
