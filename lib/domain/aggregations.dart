import 'dart:collection';

import 'month_key.dart';
import 'time_range.dart';
import 'tx_type.dart';

/// Movimiento simplificado para agregaciones (independiente de la BD).
typedef TxData = ({int amount, TxType type, DateTime date, int categoryId});

class PeriodTotals {
  final int income;
  final int expense;
  const PeriodTotals(this.income, this.expense);

  int get balance => income - expense;
  static const zero = PeriodTotals(0, 0);
}

PeriodTotals totalsOf(Iterable<TxData> txs) {
  var income = 0, expense = 0;
  for (final t in txs) {
    if (t.type.isIncome) {
      income += t.amount;
    } else {
      expense += t.amount;
    }
  }
  return PeriodTotals(income, expense);
}

/// Gasto total por categoría, de mayor a menor.
List<({int categoryId, int total})> expenseByCategory(Iterable<TxData> txs) {
  final map = <int, int>{};
  for (final t in txs) {
    if (!t.type.isIncome) {
      map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
    }
  }
  final list = [
    for (final e in map.entries) (categoryId: e.key, total: e.value)
  ];
  list.sort((a, b) => b.total.compareTo(a.total));
  return list;
}

class MonthTotals {
  final int key; // monthKey
  final int income;
  final int expense;
  const MonthTotals(this.key, this.income, this.expense);

  int get balance => income - expense;
}

/// Ingresos y gastos por cada mes cubierto por [range] (incluye meses en
/// cero para que los gráficos no tengan huecos).
List<MonthTotals> monthlyTotals(Iterable<TxData> txs, TimeRange range) {
  final income = <int, int>{for (final k in range.monthKeys) k: 0};
  final expense = <int, int>{for (final k in range.monthKeys) k: 0};
  for (final t in txs) {
    final k = monthKey(t.date);
    if (!income.containsKey(k)) continue; // fuera del rango
    if (t.type.isIncome) {
      income[k] = income[k]! + t.amount;
    } else {
      expense[k] = expense[k]! + t.amount;
    }
  }
  return [
    for (final k in range.monthKeys) MonthTotals(k, income[k]!, expense[k]!)
  ];
}

/// Puntos (fecha, balance acumulado) para la línea de balance: parte de 0 al
/// inicio del rango y acumula ingresos − gastos por día. Se ancla el último
/// punto a hoy (o al fin del rango si ya pasó) para que la línea no quede
/// colgando en el último movimiento.
List<({DateTime date, int cumulative})> cumulativeBalance(
    Iterable<TxData> txs, TimeRange range, DateTime now) {
  final byDay = SplayTreeMap<DateTime, int>();
  for (final t in txs) {
    final d = dateOnly(t.date);
    final signed = t.type.isIncome ? t.amount : -t.amount;
    byDay[d] = (byDay[d] ?? 0) + signed;
  }
  if (byDay.isEmpty) return const [];

  final points = <({DateTime date, int cumulative})>[];
  if (byDay.firstKey() != range.start) {
    points.add((date: range.start, cumulative: 0));
  }
  var run = 0;
  for (final e in byDay.entries) {
    run += e.value;
    points.add((date: e.key, cumulative: run));
  }
  final today = dateOnly(now);
  final endAnchor = range.lastDay.isAfter(today) ? today : range.lastDay;
  if (endAnchor.isAfter(points.last.date)) {
    points.add((date: endAnchor, cumulative: run));
  }
  return points;
}
