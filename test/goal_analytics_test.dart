import 'package:finapp/domain/goal_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 7, 17);

  group('computeGoalStats', () {
    test('meta sin aportes ni objetivo: todo neutro', () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 6, 1),
        contributions: const [],
      );
      expect(s.saved, 0);
      expect(s.target, isNull);
      expect(s.progress, isNull);
      expect(s.completed, isFalse);
      expect(s.onTrack, isNull);
      expect(s.projectedEnd, isNull);
      expect(s.avgContribution, isNull);
    });

    test('progreso y restante con objetivo', () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 5, 1),
        target: 1000000,
        contributions: [
          (amount: 300000, date: DateTime(2026, 6, 1)),
          (amount: 200000, date: DateTime(2026, 7, 1)),
        ],
      );
      expect(s.saved, 500000);
      expect(s.progress, 0.5);
      expect(s.remaining, 500000);
      expect(s.completed, isFalse);
    });

    test('requeridos por día/semana/mes con fecha límite', () {
      // Faltan 500.000 y quedan 100 días → 5.000/día.
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 5, 1),
        target: 1000000,
        deadline: DateTime(2026, 10, 25), // 100 días después del 17/7
        contributions: [
          (amount: 500000, date: DateTime(2026, 6, 1)),
        ],
      );
      expect(s.daysLeft, 100);
      expect(s.requiredPerDay, 5000);
      expect(s.requiredPerWeek, 35000);
      // 5.000 × 30,44 = 152.200 → techo
      expect(s.requiredPerMonth, 152200);
    });

    test('semana y mes se recortan a lo restante cuando queda poco tiempo',
        () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 5, 1),
        target: 100000,
        deadline: now.add(const Duration(days: 2)),
        contributions: [
          (amount: 90000, date: DateTime(2026, 6, 1)),
        ],
      );
      expect(s.requiredPerDay, 5000);
      expect(s.requiredPerWeek, 10000); // no más de lo restante
      expect(s.requiredPerMonth, 10000);
    });

    test('adelantado vs. atrasado según el plan lineal', () {
      // Meta creada el 1/6, vence el 1/8 (61 días). Al 17/7 pasaron 46 días
      // → plan: 1.000.000 × 46/61 ≈ 754.098.
      final expected = expectedSavedByNow(
        now: now,
        createdAt: DateTime(2026, 6, 1),
        target: 1000000,
        deadline: DateTime(2026, 8, 1),
      );
      expect(expected, 754098);

      final behind = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 6, 1),
        target: 1000000,
        deadline: DateTime(2026, 8, 1),
        contributions: [(amount: 700000, date: DateTime(2026, 6, 10))],
      );
      expect(behind.onTrack, isFalse);

      final ahead = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 6, 1),
        target: 1000000,
        deadline: DateTime(2026, 8, 1),
        contributions: [(amount: 800000, date: DateTime(2026, 6, 10))],
      );
      expect(ahead.onTrack, isTrue);
    });

    test('meta cumplida: completed y sin requeridos', () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 5, 1),
        target: 500000,
        deadline: DateTime(2026, 12, 1),
        contributions: [(amount: 600000, date: DateTime(2026, 6, 1))],
      );
      expect(s.completed, isTrue);
      expect(s.onTrack, isTrue);
      expect(s.requiredPerDay, isNull);
      expect(s.projectedEnd, isNull);
    });

    test('proyección de fin según el ritmo real', () {
      // 300.000 ahorrados en 30 días (primer aporte 17/6) → 10.000/día.
      // Faltan 700.000 → 70 días desde hoy.
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 6, 17),
        target: 1000000,
        contributions: [
          (amount: 150000, date: DateTime(2026, 6, 17)),
          (amount: 150000, date: DateTime(2026, 7, 10)),
        ],
      );
      expect(s.projectedEnd, DateTime(2026, 7, 17).add(const Duration(days: 70)));
    });

    test('retiros: el neto manda y sin ritmo no hay proyección', () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 6, 1),
        target: 1000000,
        contributions: [
          (amount: 200000, date: DateTime(2026, 6, 5)),
          (amount: -300000, date: DateTime(2026, 7, 1)),
        ],
      );
      expect(s.saved, -100000);
      expect(s.remaining, 1100000); // hay que reponer el retiro
      expect(s.actualPerMonth, isNull);
      expect(s.projectedEnd, isNull);
    });

    test('fecha límite vencida: daysLeft 0 y sin requeridos', () {
      final s = computeGoalStats(
        now: now,
        createdAt: DateTime(2026, 1, 1),
        target: 1000000,
        deadline: DateTime(2026, 7, 1),
        contributions: [(amount: 100000, date: DateTime(2026, 2, 1))],
      );
      expect(s.daysLeft, 0);
      expect(s.requiredPerDay, isNull);
      expect(s.onTrack, isFalse);
    });
  });
}
