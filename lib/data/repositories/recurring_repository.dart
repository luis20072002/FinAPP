import 'package:drift/drift.dart';

import '../../domain/month_key.dart';
import '../../domain/recurring_logic.dart';
import '../../domain/tx_type.dart';
import '../database.dart';

class RecurringRepository {
  final AppDatabase db;
  RecurringRepository(this.db);

  Stream<List<RecurringRow>> watchAll() {
    final q = db.select(db.recurringExpenses)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return q.watch();
  }

  Future<int> insert({
    required String name,
    required int amount,
    required int categoryId,
    required int dayOfMonth,
  }) {
    final now = DateTime.now();
    return db.into(db.recurringExpenses).insert(
          RecurringExpensesCompanion.insert(
            name: name,
            amount: amount,
            categoryId: categoryId,
            dayOfMonth: dayOfMonth,
            // El primer período que puede quedar pendiente es el del mes de
            // creación (si su día de cobro ya llegó, aparece de inmediato y
            // el usuario decide confirmarlo u omitirlo).
            lastConfirmedMonth: Value(monthKey(now) - 1),
            createdAt: dateOnly(now),
          ),
        );
  }

  Future<void> update(
    int id, {
    required String name,
    required int amount,
    required int categoryId,
    required int dayOfMonth,
  }) {
    return (db.update(db.recurringExpenses)..where((t) => t.id.equals(id)))
        .write(RecurringExpensesCompanion(
          name: Value(name),
          amount: Value(amount),
          categoryId: Value(categoryId),
          dayOfMonth: Value(dayOfMonth),
        ))
        .then((_) {});
  }

  Future<void> setActive(int id, bool active) {
    return (db.update(db.recurringExpenses)..where((t) => t.id.equals(id)))
        .write(RecurringExpensesCompanion(active: Value(active)))
        .then((_) {});
  }

  /// Elimina el recurrente. Los gastos ya registrados se conservan
  /// (su `sourceRecurringId` queda en null por el ON DELETE SET NULL).
  Future<void> delete(int id) =>
      (db.delete(db.recurringExpenses)..where((t) => t.id.equals(id))).go();

  /// Confirmar un cobro: crea el gasto con la fecha de cobro del período y
  /// avanza el marcador de último mes confirmado. Todo en una transacción
  /// para que no queden estados a medias.
  Future<void> confirmCharge(PendingCharge charge) async {
    await db.transaction(() async {
      await db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: TxType.expense,
            amount: charge.amount,
            categoryId: charge.categoryId,
            date: charge.dueDate,
            note: Value(charge.name),
            sourceRecurringId: Value(charge.recurringId),
          ));
      await _advanceMarker(charge);
    });
  }

  /// Omitir un cobro: avanza el marcador sin registrar gasto este mes.
  Future<void> skipCharge(PendingCharge charge) => _advanceMarker(charge);

  Future<void> _advanceMarker(PendingCharge charge) async {
    final row = await (db.select(db.recurringExpenses)
          ..where((t) => t.id.equals(charge.recurringId)))
        .getSingleOrNull();
    if (row == null) return;
    // Solo avanzar hacia adelante: protege contra dobles taps o eventos
    // duplicados que intenten confirmar un período viejo.
    final current = row.lastConfirmedMonth;
    if (current != null && current >= charge.periodKey) return;
    await (db.update(db.recurringExpenses)
          ..where((t) => t.id.equals(charge.recurringId)))
        .write(RecurringExpensesCompanion(
            lastConfirmedMonth: Value(charge.periodKey)));
  }
}
