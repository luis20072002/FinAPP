import 'month_key.dart';

/// Recurrente simplificado (independiente de la capa de datos) para poder
/// probar la lógica de pendientes sin base de datos.
class RecurringData {
  final int id;
  final String name;
  final int amount;
  final int categoryId;
  final int dayOfMonth;
  final bool active;
  final int? lastConfirmedMonth; // monthKey del último período confirmado
  final DateTime createdAt;

  const RecurringData({
    required this.id,
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.dayOfMonth,
    required this.active,
    required this.lastConfirmedMonth,
    required this.createdAt,
  });
}

/// Un cobro mensual que espera confirmación del usuario.
class PendingCharge {
  final int recurringId;
  final String name;
  final int amount;
  final int categoryId;
  final int periodKey; // mes (monthKey) al que corresponde el cobro
  final DateTime dueDate; // fecha de cobro de ese mes
  final int overduePeriods; // meses vencidos acumulados de este recurrente

  const PendingCharge({
    required this.recurringId,
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.periodKey,
    required this.dueDate,
    required this.overduePeriods,
  });
}

/// Calcula los cobros pendientes de confirmar a la fecha [now].
///
/// Un recurrente activo tiene pendiente cada mes posterior a
/// `lastConfirmedMonth` cuya fecha de cobro ya llegó. Como el modelo usa un
/// solo marcador por recurrente, aquí se expone SOLO el mes más antiguo:
/// al confirmarlo u omitirlo el marcador avanza y, si hay más meses
/// acumulados, el siguiente aparece de inmediato. [PendingCharge.overduePeriods]
/// permite avisar en la UI cuántos meses se acumularon.
List<PendingCharge> computePendingCharges(
    Iterable<RecurringData> items, DateTime now) {
  final today = dateOnly(now);
  final result = <PendingCharge>[];
  for (final r in items) {
    if (!r.active || r.dayOfMonth < 1) continue;
    // Sin confirmaciones previas, el "último confirmado" implícito es el mes
    // anterior a la creación: el primer cobro posible es el del mes en que
    // se creó el recurrente.
    final lastConfirmed = r.lastConfirmedMonth ?? (monthKey(r.createdAt) - 1);
    final first = lastConfirmed + 1;
    if (chargeDateInMonth(first, r.dayOfMonth).isAfter(today)) continue;
    var count = 1;
    while (!chargeDateInMonth(first + count, r.dayOfMonth).isAfter(today)) {
      count++;
    }
    result.add(PendingCharge(
      recurringId: r.id,
      name: r.name,
      amount: r.amount,
      categoryId: r.categoryId,
      periodKey: first,
      dueDate: chargeDateInMonth(first, r.dayOfMonth),
      overduePeriods: count,
    ));
  }
  result.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return result;
}
