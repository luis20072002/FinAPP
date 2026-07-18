import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/database.dart';
import 'category_avatar.dart';

/// Barra horizontal de gasto por categoría: ícono, nombre, monto y una barra
/// proporcional al máximo de la lista. Se usa en el dashboard (top 3) y en
/// los informes (top 5).
class CategoryBar extends StatelessWidget {
  final CategoryRow? category;
  final int amount;
  final int maxAmount;
  final double? percent; // porcentaje del total, opcional

  const CategoryBar({
    super.key,
    required this.category,
    required this.amount,
    required this.maxAmount,
    this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = category == null
        ? theme.colorScheme.outline
        : Color(category!.color);
    final fraction = maxAmount <= 0 ? 0.0 : (amount / maxAmount).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CategoryAvatar(category: category, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category?.name ?? 'Sin categoría',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    if (percent != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '${(percent! * 100).round()} %',
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    Text(formatCop(amount),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    backgroundColor:
                        theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
