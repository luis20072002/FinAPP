import 'package:drift/drift.dart';

import '../../domain/month_key.dart';
import '../../domain/time_range.dart';
import '../../domain/tx_type.dart';
import '../database.dart';

class TransactionRepository {
  final AppDatabase db;
  TransactionRepository(this.db);

  /// Movimientos dentro de un rango (para dashboard e informes).
  Stream<List<TransactionRow>> watchInRange(TimeRange range) {
    final q = db.select(db.transactions)
      ..where((t) =>
          t.date.isBiggerOrEqualValue(range.start) &
          t.date.isSmallerThanValue(range.endExclusive))
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return q.watch();
  }

  /// Movimientos filtrados para la pantalla de lista.
  Stream<List<TransactionRow>> watchFiltered({
    required TimeRange range,
    TxType? type,
    int? categoryId,
  }) {
    final q = db.select(db.transactions)
      ..where((t) =>
          t.date.isBiggerOrEqualValue(range.start) &
          t.date.isSmallerThanValue(range.endExclusive))
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (type != null) {
      q.where((t) => t.type.equalsValue(type));
    }
    if (categoryId != null) {
      q.where((t) => t.categoryId.equals(categoryId));
    }
    return q.watch();
  }

  Future<int> insert({
    required TxType type,
    required int amount,
    required int categoryId,
    required DateTime date,
    String? note,
    int? sourceRecurringId,
  }) {
    return db.into(db.transactions).insert(TransactionsCompanion.insert(
          type: type,
          amount: amount,
          categoryId: categoryId,
          date: dateOnly(date),
          note: Value(_cleanNote(note)),
          sourceRecurringId: Value(sourceRecurringId),
        ));
  }

  Future<void> update(
    int id, {
    required TxType type,
    required int amount,
    required int categoryId,
    required DateTime date,
    String? note,
  }) {
    return (db.update(db.transactions)..where((t) => t.id.equals(id)))
        .write(TransactionsCompanion(
      type: Value(type),
      amount: Value(amount),
      categoryId: Value(categoryId),
      date: Value(dateOnly(date)),
      note: Value(_cleanNote(note)),
    ))
        .then((_) {});
  }

  Future<void> delete(int id) =>
      (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();

  static String? _cleanNote(String? note) {
    final t = note?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
