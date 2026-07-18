/// Tipo de movimiento. Se persiste por índice (`0` = ingreso, `1` = gasto):
/// NO reordenar los valores, agregaría corrupción silenciosa en la BD.
enum TxType {
  income,
  expense;

  bool get isIncome => this == TxType.income;

  String get label => isIncome ? 'Ingreso' : 'Gasto';
  String get labelPlural => isIncome ? 'Ingresos' : 'Gastos';
}
