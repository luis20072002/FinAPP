import 'package:drift/drift.dart';

import '../../domain/tx_type.dart';
import '../database.dart';

class CategoryRepository {
  final AppDatabase db;
  CategoryRepository(this.db);

  /// Todas las categorías: gastos primero, luego por nombre; las de sistema
  /// ("Otros") al final de su grupo.
  Stream<List<CategoryRow>> watchAll() {
    final q = db.select(db.categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.type),
        (t) => OrderingTerm.asc(t.isSystem),
        (t) => OrderingTerm.asc(t.name),
      ]);
    return q.watch();
  }

  Future<int> insert(
      {required String name,
      required TxType type,
      required String icon,
      required int color}) {
    return db.into(db.categories).insert(CategoriesCompanion.insert(
        name: name, type: type, icon: icon, color: color));
  }

  Future<void> update(int id,
      {required String name, required String icon, required int color}) {
    return (db.update(db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(
            name: Value(name), icon: Value(icon), color: Value(color)));
  }

  /// Cuántos movimientos y recurrentes usan la categoría (para avisar antes
  /// de eliminar).
  Future<({int transactions, int recurring})> usage(int id) async {
    final txCount = await (db.selectOnly(db.transactions)
          ..addColumns([db.transactions.id.count()])
          ..where(db.transactions.categoryId.equals(id)))
        .map((r) => r.read(db.transactions.id.count())!)
        .getSingle();
    final recCount = await (db.selectOnly(db.recurringExpenses)
          ..addColumns([db.recurringExpenses.id.count()])
          ..where(db.recurringExpenses.categoryId.equals(id)))
        .map((r) => r.read(db.recurringExpenses.id.count())!)
        .getSingle();
    return (transactions: txCount, recurring: recCount);
  }

  /// Elimina una categoría reasignando primero sus movimientos y recurrentes
  /// a la categoría "Otros" del mismo tipo. Las de sistema no se eliminan.
  Future<void> delete(int id) async {
    await db.transaction(() async {
      final row = await (db.select(db.categories)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (row == null || row.isSystem) return;
      final fallback = await (db.select(db.categories)
            ..where((t) =>
                t.isSystem.equals(true) & t.type.equalsValue(row.type)))
          .getSingle();
      await (db.update(db.transactions)
            ..where((t) => t.categoryId.equals(id)))
          .write(TransactionsCompanion(categoryId: Value(fallback.id)));
      await (db.update(db.recurringExpenses)
            ..where((t) => t.categoryId.equals(id)))
          .write(RecurringExpensesCompanion(categoryId: Value(fallback.id)));
      await (db.delete(db.categories)..where((t) => t.id.equals(id))).go();
    });
  }
}
