import 'dart:math';

import 'package:drift/drift.dart';

import '../domain/month_key.dart';
import '../domain/tx_type.dart';
import 'database.dart';

/// Datos de ejemplo para probar los gráficos de inmediato: ~4 meses de
/// movimientos, dos metas con aportes y dos recurrentes (con cobros del mes
/// actual pendientes de confirmar, para ver la campana con badge).
///
/// Se borran fácil con [wipeAllData] (Más → Borrar todos los datos).
Future<void> insertSampleData(AppDatabase db) async {
  final now = dateOnly(DateTime.now());
  final rng = Random(42); // semilla fija: datos reproducibles
  final cats = await db.select(db.categories).get();
  int cat(String name, TxType type) =>
      cats.firstWhere((c) => c.name == name && c.type == type).id;

  final txs = <TransactionsCompanion>[];
  void addTx(TxType type, int amount, int categoryId, DateTime date,
      [String? note]) {
    if (date.isAfter(now)) return; // nunca datos en el futuro
    txs.add(TransactionsCompanion.insert(
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: Value(note),
    ));
  }

  final currentKey = monthKey(now);
  // Mes actual + 3 anteriores.
  for (var k = currentKey - 3; k <= currentKey; k++) {
    final mStart = monthKeyStart(k);
    DateTime day(int d) =>
        DateTime(mStart.year, mStart.month, d.clamp(1, daysInMonthKey(k)));

    // Ingresos
    addTx(TxType.income, 3200000, cat('Salario', TxType.income), day(1),
        'Pago de nómina');
    if (k.isEven) {
      addTx(TxType.income, 450000 + rng.nextInt(6) * 50000,
          cat('Freelance', TxType.income), day(12 + rng.nextInt(10)),
          'Proyecto freelance');
    }

    // Gastos fijos del mes
    addTx(TxType.expense, 950000, cat('Arriendo', TxType.expense), day(3),
        'Arriendo apartamento');
    addTx(TxType.expense, 175000 + rng.nextInt(9) * 5000,
        cat('Servicios', TxType.expense), day(10), 'Luz, agua e internet');

    // Mercado y comida: varias veces al mes
    for (final d in [2, 6, 9, 13, 17, 21, 25, 28]) {
      addTx(TxType.expense, 28000 + rng.nextInt(14) * 5000,
          cat('Comida', TxType.expense), day(d),
          d % 3 == 0 ? 'Mercado' : 'Almuerzo / domicilio');
    }

    // Transporte semanal
    for (final d in [5, 12, 19, 26]) {
      addTx(TxType.expense, 15000 + rng.nextInt(4) * 5000,
          cat('Transporte', TxType.expense), day(d), 'Transporte semana');
    }

    // Ocio un par de veces al mes
    addTx(TxType.expense, 45000 + rng.nextInt(8) * 5000,
        cat('Ocio', TxType.expense), day(8), 'Salida fin de semana');
    addTx(TxType.expense, 30000 + rng.nextInt(6) * 5000,
        cat('Ocio', TxType.expense), day(22), 'Cine y helado');

    // Gastos ocasionales
    if (k % 3 == 0) {
      addTx(TxType.expense, 65000, cat('Salud', TxType.expense), day(15),
          'Droguería');
    }
  }
  addTx(TxType.income, 150000, cat('Regalos', TxType.income),
      now.subtract(const Duration(days: 40)), 'Regalo de cumpleaños');

  // --- Recurrentes: creados hace 3 meses, con los meses pasados confirmados
  // y el mes actual pendiente (si su día de cobro ya llegó).
  final createdRec = monthKeyStart(currentKey - 3);
  Future<void> addRecurring(
      String name, int amount, String catName, int dayOfMonth) async {
    final id = await db.into(db.recurringExpenses).insert(
          RecurringExpensesCompanion.insert(
            name: name,
            amount: amount,
            categoryId: cat(catName, TxType.expense),
            dayOfMonth: dayOfMonth,
            lastConfirmedMonth: Value(currentKey - 1),
            createdAt: createdRec,
          ),
        );
    // Los cobros ya confirmados de meses anteriores quedan como gastos.
    for (var k = currentKey - 3; k < currentKey; k++) {
      final due = chargeDateInMonth(k, dayOfMonth);
      if (due.isAfter(now)) continue;
      txs.add(TransactionsCompanion.insert(
        type: TxType.expense,
        amount: amount,
        categoryId: cat(catName, TxType.expense),
        date: due,
        note: Value(name),
        sourceRecurringId: Value(id),
      ));
    }
  }

  await addRecurring('Netflix', 26900, 'Suscripciones', 5);
  await addRecurring('Plan celular', 45000, 'Servicios', 15);

  await db.batch((b) => b.insertAll(db.transactions, txs));

  // --- Metas
  final viajeId = await db.into(db.goals).insert(GoalsCompanion.insert(
        name: 'Viaje a San Andrés',
        targetAmount: const Value(3000000),
        deadline: Value(now.add(const Duration(days: 120))),
        createdAt: now.subtract(const Duration(days: 90)),
      ));
  final fondoId = await db.into(db.goals).insert(GoalsCompanion.insert(
        name: 'Fondo de emergencia',
        targetAmount: const Value(null),
        deadline: const Value(null),
        createdAt: now.subtract(const Duration(days: 70)),
      ));
  await db.batch((b) => b.insertAll(db.goalContributions, [
        for (final c in [
          (viajeId, 400000, 85, 'Prima'),
          (viajeId, 500000, 55, null),
          (viajeId, 350000, 25, null),
          (viajeId, 300000, 6, 'Ahorro del mes'),
          (fondoId, 200000, 60, null),
          (fondoId, 250000, 30, null),
          (fondoId, 200000, 8, null),
        ])
          GoalContributionsCompanion.insert(
            goalId: c.$1,
            amount: c.$2,
            date: now.subtract(Duration(days: c.$3)),
            note: Value(c.$4),
          ),
      ]));
}

/// Borra TODOS los datos y vuelve a dejar las categorías iniciales.
Future<void> wipeAllData(AppDatabase db) async {
  await db.transaction(() async {
    await db.delete(db.transactions).go();
    await db.delete(db.goalContributions).go();
    await db.delete(db.goals).go();
    await db.delete(db.recurringExpenses).go();
    await db.delete(db.categories).go();
    await db.seedDefaultCategories();
  });
}

/// ¿La base está vacía de movimientos? (para ofrecer datos de ejemplo)
Future<bool> hasAnyTransaction(AppDatabase db) async {
  final c = await (db.selectOnly(db.transactions)
        ..addColumns([db.transactions.id.count()]))
      .map((r) => r.read(db.transactions.id.count())!)
      .getSingle();
  return c > 0;
}
