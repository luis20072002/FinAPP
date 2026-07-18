import 'dart:math';

import 'month_key.dart';

/// Aporte simplificado (independiente de la capa de datos) para poder
/// probar la analítica de metas sin base de datos.
typedef ContributionData = ({int amount, DateTime date});

/// Promedio de días de un mes calendario. Se usa para convertir ritmos
/// diarios en mensuales sin depender del mes concreto.
const double _avgDaysPerMonth = 30.44;

/// Métricas derivadas de una meta. Montos en COP enteros; los campos son
/// `null` cuando la métrica no aplica (p. ej. sin meta fija o sin fecha).
class GoalStats {
  final int saved;
  final int contributionCount;

  final int? target;
  final int? remaining; // lo que falta (>= 0; puede superar target si hay retiros)
  final double? progress; // saved / target, sin recortar (puede ser > 1.0)
  final bool completed;

  final int? daysLeft; // 0 = la fecha límite es hoy o ya pasó
  final int? requiredPerDay;
  final int? requiredPerWeek;
  final int? requiredPerMonth;
  final int? expectedByNow; // cuánto "deberías llevar" hoy según el plan lineal
  final bool? onTrack; // adelantado (true) / atrasado (false)

  final int? actualPerMonth; // ritmo real de ahorro
  final DateTime? projectedEnd; // fecha estimada de completar al ritmo actual
  final int? avgContribution; // promedio neto por aporte (retiros incluidos)
  final double? contributionsPerMonth;

  const GoalStats({
    required this.saved,
    required this.contributionCount,
    this.target,
    this.remaining,
    this.progress,
    required this.completed,
    this.daysLeft,
    this.requiredPerDay,
    this.requiredPerWeek,
    this.requiredPerMonth,
    this.expectedByNow,
    this.onTrack,
    this.actualPerMonth,
    this.projectedEnd,
    this.avgContribution,
    this.contributionsPerMonth,
  });
}

/// Cuánto "deberías llevar" ahorrado hoy según el plan lineal ideal:
/// el objetivo repartido uniformemente entre la creación de la meta y la
/// fecha límite. Sirve para el indicador adelantado/atrasado.
int expectedSavedByNow({
  required DateTime now,
  required DateTime createdAt,
  required int target,
  required DateTime deadline,
}) {
  final today = dateOnly(now);
  final planStart = dateOnly(createdAt);
  final totalWindow = max(dateOnly(deadline).difference(planStart).inDays, 1);
  final elapsedPlan = today.difference(planStart).inDays.clamp(0, totalWindow);
  return (target * elapsedPlan / totalWindow).round();
}

GoalStats computeGoalStats({
  required DateTime now,
  required DateTime createdAt,
  int? target,
  DateTime? deadline,
  required List<ContributionData> contributions,
}) {
  final today = dateOnly(now);
  final saved = contributions.fold<int>(0, (s, c) => s + c.amount);
  final n = contributions.length;

  // --- Ritmo real de ahorro -------------------------------------------------
  // Ventana observada: desde el primer aporte (o la creación de la meta si
  // aún no hay aportes) hasta hoy. Mínimo 1 día para no dividir entre cero.
  var startRef = contributions.isEmpty
      ? dateOnly(createdAt)
      : contributions
          .map((c) => dateOnly(c.date))
          .reduce((a, b) => a.isBefore(b) ? a : b);
  if (startRef.isAfter(today)) startRef = today;
  final elapsedDays = max(today.difference(startRef).inDays, 1);
  // Si el neto es <= 0 (más retiros que aportes) no hay ritmo que proyectar.
  final actualPerDay = saved > 0 ? saved / elapsedDays : 0.0;

  int? remaining;
  double? progress;
  var completed = false;
  if (target != null && target > 0) {
    progress = saved / target;
    remaining = max(target - saved, 0);
    completed = saved >= target;
  }

  int? daysLeft;
  int? requiredPerDay;
  int? requiredPerWeek;
  int? requiredPerMonth;
  int? expectedByNow;
  bool? onTrack;
  if (deadline != null) {
    final dl = dateOnly(deadline);
    daysLeft = max(dl.difference(today).inDays, 0);
    if (target != null && target > 0) {
      if (!completed && remaining! > 0 && daysLeft > 0) {
        // Cuánto ahorrar por día para llegar exacto a la fecha límite.
        // Semana y mes se recortan a lo restante: nunca "necesitas" más
        // de lo que falta.
        final perDay = remaining / daysLeft;
        requiredPerDay = perDay.ceil();
        requiredPerWeek = min((perDay * 7).ceil(), remaining);
        requiredPerMonth = min((perDay * _avgDaysPerMonth).ceil(), remaining);
      }
      // ¿Adelantado o atrasado? Se compara lo ahorrado contra el plan
      // lineal ideal (ver [expectedSavedByNow]).
      expectedByNow = expectedSavedByNow(
          now: now, createdAt: createdAt, target: target, deadline: deadline);
      onTrack = completed || saved >= expectedByNow;
    }
  }

  // --- Proyección de finalización ------------------------------------------
  DateTime? projectedEnd;
  if (target != null && target > 0 && !completed && actualPerDay > 0) {
    final days = (remaining! / actualPerDay).ceil();
    // Con ritmos ínfimos la proyección deja de ser informativa: tope 20 años.
    if (days <= 365 * 20) projectedEnd = today.add(Duration(days: days));
  }

  final monthsElapsed = elapsedDays / _avgDaysPerMonth;
  return GoalStats(
    saved: saved,
    contributionCount: n,
    target: target,
    remaining: remaining,
    progress: progress,
    completed: completed,
    daysLeft: daysLeft,
    requiredPerDay: requiredPerDay,
    requiredPerWeek: requiredPerWeek,
    requiredPerMonth: requiredPerMonth,
    expectedByNow: expectedByNow,
    onTrack: onTrack,
    actualPerMonth: saved > 0 ? (saved / monthsElapsed).round() : null,
    projectedEnd: projectedEnd,
    avgContribution: n > 0 ? (saved / n).round() : null,
    contributionsPerMonth: n > 0 ? n / monthsElapsed : null,
  );
}
