import 'package:drift/drift.dart';

import '../../domain/month_key.dart';
import '../database.dart';

class GoalRepository {
  final AppDatabase db;
  GoalRepository(this.db);

  Stream<List<GoalRow>> watchAll() {
    final q = db.select(db.goals)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return q.watch();
  }

  Stream<GoalRow?> watchGoal(int id) =>
      (db.select(db.goals)..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// Total ahorrado por meta (suma de aportes, retiros restan).
  Stream<Map<int, int>> watchSavedByGoal() {
    final sum = db.goalContributions.amount.sum();
    final q = db.selectOnly(db.goalContributions)
      ..addColumns([db.goalContributions.goalId, sum])
      ..groupBy([db.goalContributions.goalId]);
    return q.watch().map((rows) => {
          for (final r in rows)
            r.read(db.goalContributions.goalId)!: r.read(sum) ?? 0,
        });
  }

  Stream<List<GoalContributionRow>> watchContributions(int goalId) {
    final q = db.select(db.goalContributions)
      ..where((t) => t.goalId.equals(goalId))
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return q.watch();
  }

  Future<int> insert({required String name, int? target, DateTime? deadline}) {
    return db.into(db.goals).insert(GoalsCompanion.insert(
          name: name,
          targetAmount: Value(target),
          deadline: Value(deadline == null ? null : dateOnly(deadline)),
          createdAt: dateOnly(DateTime.now()),
        ));
  }

  Future<void> update(int id,
      {required String name, int? target, DateTime? deadline}) {
    return (db.update(db.goals)..where((t) => t.id.equals(id)))
        .write(GoalsCompanion(
          name: Value(name),
          targetAmount: Value(target),
          deadline: Value(deadline == null ? null : dateOnly(deadline)),
        ))
        .then((_) {});
  }

  /// Elimina la meta; sus aportes caen por el ON DELETE CASCADE.
  Future<void> delete(int id) =>
      (db.delete(db.goals)..where((t) => t.id.equals(id))).go();

  Future<int> addContribution({
    required int goalId,
    required int amount, // negativo = retiro
    required DateTime date,
    String? note,
  }) {
    final t = note?.trim();
    return db.into(db.goalContributions).insert(
          GoalContributionsCompanion.insert(
            goalId: goalId,
            amount: amount,
            date: dateOnly(date),
            note: Value((t == null || t.isEmpty) ? null : t),
          ),
        );
  }

  Future<void> deleteContribution(int id) =>
      (db.delete(db.goalContributions)..where((t) => t.id.equals(id))).go();
}
