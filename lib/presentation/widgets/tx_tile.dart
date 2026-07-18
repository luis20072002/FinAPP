import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/database.dart';
import '../theme.dart';
import 'category_avatar.dart';

/// Fila de un movimiento en listas (dashboard y pantalla de movimientos).
class TxTile extends StatelessWidget {
  final TransactionRow tx;
  final CategoryRow? category;
  final VoidCallback? onTap;

  const TxTile(
      {super.key, required this.tx, required this.category, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = tx.type.isIncome;
    final hasNote = tx.note != null && tx.note!.isNotEmpty;
    return ListTile(
      onTap: onTap,
      leading: CategoryAvatar(category: category),
      title: Text(
        hasNote ? tx.note! : (category?.name ?? 'Sin categoría'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: hasNote
          ? Text(category?.name ?? 'Sin categoría',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant))
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCopSigned(tx.amount, isIncome: isIncome),
            style: theme.textTheme.titleSmall?.copyWith(
              color: isIncome ? incomeColor : expenseColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (tx.sourceRecurringId != null)
            Text('recurrente',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
