import 'package:finapp/domain/aggregations.dart';
import 'package:finapp/domain/month_key.dart';
import 'package:finapp/domain/time_range.dart';
import 'package:finapp/domain/tx_type.dart';
import 'package:flutter_test/flutter_test.dart';

TxData tx(int amount, TxType type, DateTime date, {int cat = 1}) =>
    (amount: amount, type: type, date: date, categoryId: cat);

void main() {
  final now = DateTime(2026, 7, 17);

  group('TimeRange', () {
    test('este mes cubre del 1 al último día', () {
      final r = TimeRange.thisMonth(now);
      expect(r.start, DateTime(2026, 7, 1));
      expect(r.endExclusive, DateTime(2026, 8, 1));
      expect(r.contains(DateTime(2026, 7, 31)), isTrue);
      expect(r.contains(DateTime(2026, 8, 1)), isFalse);
    });

    test('últimos 3 meses arranca dos meses atrás', () {
      final r = TimeRange.last3Months(now);
      expect(r.start, DateTime(2026, 5, 1));
      expect(r.monthKeys, [
        monthKey(DateTime(2026, 5, 1)),
        monthKey(DateTime(2026, 6, 1)),
        monthKey(DateTime(2026, 7, 1)),
      ]);
    });

    test('custom acepta extremos invertidos e incluye ambos días', () {
      final r = TimeRange.custom(DateTime(2026, 7, 10), DateTime(2026, 7, 1));
      expect(r.start, DateTime(2026, 7, 1));
      expect(r.contains(DateTime(2026, 7, 10)), isTrue);
      expect(r.dayCount, 10);
    });
  });

  group('agregaciones', () {
    test('totales del período', () {
      final t = totalsOf([
        tx(1000, TxType.income, now),
        tx(300, TxType.expense, now),
        tx(200, TxType.expense, now),
      ]);
      expect(t.income, 1000);
      expect(t.expense, 500);
      expect(t.balance, 500);
    });

    test('gasto por categoría ordenado de mayor a menor', () {
      final r = expenseByCategory([
        tx(100, TxType.expense, now, cat: 1),
        tx(900, TxType.expense, now, cat: 2),
        tx(400, TxType.expense, now, cat: 1),
        tx(9999, TxType.income, now, cat: 3), // los ingresos no cuentan
      ]);
      expect(r.map((e) => e.categoryId), [2, 1]);
      expect(r.first.total, 900);
      expect(r.last.total, 500);
    });

    test('totales mensuales incluyen meses sin datos', () {
      final range = TimeRange.last3Months(now); // may, jun, jul
      final r = monthlyTotals([
        tx(100, TxType.income, DateTime(2026, 5, 10)),
        tx(40, TxType.expense, DateTime(2026, 7, 2)),
      ], range);
      expect(r, hasLength(3));
      expect(r[0].income, 100);
      expect(r[1].income, 0);
      expect(r[1].expense, 0);
      expect(r[2].expense, 40);
    });

    test('balance acumulado ancla inicio en 0 y fin en hoy', () {
      final range = TimeRange.thisMonth(now);
      final pts = cumulativeBalance([
        tx(1000, TxType.income, DateTime(2026, 7, 5)),
        tx(300, TxType.expense, DateTime(2026, 7, 10)),
      ], range, now);
      expect(pts.first.date, DateTime(2026, 7, 1));
      expect(pts.first.cumulative, 0);
      expect(pts[1], (date: DateTime(2026, 7, 5), cumulative: 1000));
      expect(pts[2], (date: DateTime(2026, 7, 10), cumulative: 700));
      // Último punto anclado a hoy (17/7), no al fin de mes futuro.
      expect(pts.last.date, DateTime(2026, 7, 17));
      expect(pts.last.cumulative, 700);
    });

    test('balance acumulado vacío sin movimientos', () {
      expect(cumulativeBalance([], TimeRange.thisMonth(now), now), isEmpty);
    });
  });
}
