import 'package:finapp/domain/month_key.dart';
import 'package:finapp/domain/recurring_logic.dart';
import 'package:flutter_test/flutter_test.dart';

RecurringData rec({
  int id = 1,
  int dayOfMonth = 10,
  bool active = true,
  int? lastConfirmedMonth,
  DateTime? createdAt,
}) {
  return RecurringData(
    id: id,
    name: 'Netflix',
    amount: 26900,
    categoryId: 8,
    dayOfMonth: dayOfMonth,
    active: active,
    lastConfirmedMonth: lastConfirmedMonth,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
  );
}

void main() {
  group('monthKey', () {
    test('ida y vuelta', () {
      final k = monthKey(DateTime(2026, 7, 17));
      expect(monthKeyStart(k), DateTime(2026, 7, 1));
      expect(monthKeyStart(k + 1), DateTime(2026, 8, 1));
      expect(monthKeyStart(k - 7), DateTime(2025, 12, 1));
    });

    test('día de cobro se ajusta en meses cortos', () {
      // Febrero 2026 tiene 28 días.
      expect(chargeDateInMonth(monthKey(DateTime(2026, 2, 1)), 31),
          DateTime(2026, 2, 28));
      expect(chargeDateInMonth(monthKey(DateTime(2026, 4, 1)), 31),
          DateTime(2026, 4, 30));
    });
  });

  group('computePendingCharges', () {
    final today = DateTime(2026, 7, 17);
    final june = monthKey(DateTime(2026, 6, 1));
    final july = monthKey(DateTime(2026, 7, 1));

    test('pendiente cuando el día ya llegó y el mes no está confirmado', () {
      final pending =
          computePendingCharges([rec(lastConfirmedMonth: june)], today);
      expect(pending, hasLength(1));
      expect(pending.first.periodKey, july);
      expect(pending.first.dueDate, DateTime(2026, 7, 10));
      expect(pending.first.overduePeriods, 1);
    });

    test('sin pendiente si el día de cobro aún no llega', () {
      final pending = computePendingCharges(
          [rec(dayOfMonth: 25, lastConfirmedMonth: june)], today);
      expect(pending, isEmpty);
    });

    test('sin pendiente si el mes actual ya se confirmó', () {
      final pending =
          computePendingCharges([rec(lastConfirmedMonth: july)], today);
      expect(pending, isEmpty);
    });

    test('inactivo no genera pendientes', () {
      final pending = computePendingCharges(
          [rec(active: false, lastConfirmedMonth: june)], today);
      expect(pending, isEmpty);
    });

    test('meses acumulados: expone el más antiguo y cuenta los vencidos', () {
      // Nada confirmado desde abril → mayo, junio y julio están vencidos.
      final april = monthKey(DateTime(2026, 4, 1));
      final pending =
          computePendingCharges([rec(lastConfirmedMonth: april)], today);
      expect(pending, hasLength(1));
      expect(pending.first.periodKey, monthKey(DateTime(2026, 5, 1)));
      expect(pending.first.dueDate, DateTime(2026, 5, 10));
      expect(pending.first.overduePeriods, 3);
    });

    test('sin marcador usa el mes de creación como inicio', () {
      final r = rec(
          lastConfirmedMonth: null, createdAt: DateTime(2026, 6, 20));
      final pending = computePendingCharges([r], today);
      // Primer período posible: junio (mes de creación). Su cobro (10/6)
      // ya pasó, así que junio aparece pendiente y julio queda acumulado.
      expect(pending, hasLength(1));
      expect(pending.first.periodKey, june);
      expect(pending.first.overduePeriods, 2);
    });

    test('día 31 en mes corto queda pendiente el último día', () {
      final pending = computePendingCharges(
        [rec(dayOfMonth: 31, lastConfirmedMonth: june)],
        DateTime(2026, 7, 31),
      );
      expect(pending, hasLength(1));
      expect(pending.first.dueDate, DateTime(2026, 7, 31));
    });

    test('ordenados por fecha de cobro', () {
      final pending = computePendingCharges([
        rec(id: 1, dayOfMonth: 15, lastConfirmedMonth: june),
        rec(id: 2, dayOfMonth: 3, lastConfirmedMonth: june),
      ], today);
      expect(pending.map((p) => p.recurringId), [2, 1]);
    });
  });
}
