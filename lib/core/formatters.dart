import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../domain/time_range.dart';

/// Formato de miles para pesos colombianos: punto como separador, sin decimales.
final NumberFormat _miles = NumberFormat.decimalPattern('es_CO');

/// Da formato COP a un monto entero: `1250000` → `$ 1.250.000`.
String formatCop(int amount) {
  final sign = amount < 0 ? '−' : '';
  return '$sign\$ ${_miles.format(amount.abs())}';
}

/// Solo miles, sin símbolo: `1250000` → `1.250.000` (para campos de entrada).
String formatMiles(int amount) => _miles.format(amount);

/// Formato con signo explícito para listas de movimientos:
/// ingresos `+$ 50.000`, gastos `−$ 50.000`.
String formatCopSigned(int amount, {required bool isIncome}) =>
    isIncome ? '+${formatCop(amount.abs())}' : '−${formatCop(amount.abs())}';

/// Versión compacta para ejes de gráficos: `1500000` → `1,5 M`, `85000` → `85 k`.
String formatCopCompact(num amount) {
  final abs = amount.abs();
  final sign = amount < 0 ? '−' : '';
  if (abs >= 1000000) {
    final m = abs / 1000000;
    final txt = m == m.roundToDouble()
        ? m.toStringAsFixed(0)
        : m.toStringAsFixed(1).replaceAll('.', ',');
    return '$sign$txt M';
  }
  if (abs >= 1000) return '$sign${(abs / 1000).round()} k';
  return '$sign${abs.round()}';
}

// ---------------------------------------------------------------------------
// Fechas (locale es_CO; requiere initializeDateFormatting en main)
// ---------------------------------------------------------------------------

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// `5 de julio de 2026`
String formatDateLong(DateTime d) =>
    DateFormat("d 'de' MMMM 'de' y", 'es_CO').format(d);

/// `5 jul 2026`
String formatDateShort(DateTime d) =>
    DateFormat('d MMM y', 'es_CO').format(d).replaceAll('.', '');

/// `5 jul` (sin año)
String formatDayMonth(DateTime d) =>
    DateFormat('d MMM', 'es_CO').format(d).replaceAll('.', '');

/// `Julio 2026`
String formatMonthYear(DateTime d) =>
    _capitalize(DateFormat('MMMM y', 'es_CO').format(d));

/// `Jul` (abreviatura de mes para ejes)
String formatMonthAbbr(DateTime d) =>
    _capitalize(DateFormat('MMM', 'es_CO').format(d).replaceAll('.', ''));

/// Encabezado de grupo en la lista de movimientos: Hoy / Ayer / `Martes, 15 jul`.
String formatDayHeader(DateTime d, DateTime today) {
  final day = DateTime(d.year, d.month, d.day);
  final t = DateTime(today.year, today.month, today.day);
  final diff = t.difference(day).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Ayer';
  final txt = DateFormat('EEEE, d MMM', 'es_CO').format(d).replaceAll('.', '');
  return _capitalize(txt);
}

/// Etiqueta legible de un rango de tiempo para chips y subtítulos.
String rangeLabel(TimeRange r) {
  switch (r.preset) {
    case RangePreset.thisMonth:
      return 'Este mes · ${_capitalize(DateFormat('MMMM', 'es_CO').format(r.start))}';
    case RangePreset.lastMonth:
      return 'Mes anterior · ${_capitalize(DateFormat('MMMM', 'es_CO').format(r.start))}';
    case RangePreset.last3Months:
      return 'Últimos 3 meses';
    case RangePreset.thisYear:
      return 'Este año · ${r.start.year}';
    case RangePreset.custom:
      final end = r.endExclusive.subtract(const Duration(days: 1));
      return '${formatDayMonth(r.start)} – ${formatDateShort(end)}';
  }
}

// ---------------------------------------------------------------------------
// Entrada de montos
// ---------------------------------------------------------------------------

/// Formatea en vivo lo que se escribe en un campo de monto:
/// solo dígitos, con separador de miles (`1.250.000`).
class CopInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = _miles.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Convierte el texto de un campo con [CopInputFormatter] a entero. `''` → 0.
int parseCopInput(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
