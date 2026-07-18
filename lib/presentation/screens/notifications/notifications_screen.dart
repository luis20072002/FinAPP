import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../domain/recurring_logic.dart';
import '../../providers.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';

/// Notificaciones internas de la app (sin push): cobros recurrentes que ya
/// llegaron a su fecha y esperan que el usuario los confirme u omita.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _confirm(
      BuildContext context, WidgetRef ref, PendingCharge c) async {
    await ref.read(recurringRepoProvider).confirmCharge(c);
    if (context.mounted) {
      showAppSnackBar(
          context, 'Gasto de "${c.name}" registrado (${formatCop(c.amount)})');
    }
  }

  Future<void> _skip(
      BuildContext context, WidgetRef ref, PendingCharge c) async {
    final ok = await confirmAction(
      context,
      title: 'Omitir cobro',
      message:
          'El cobro de "${c.name}" de este período se marcará como resuelto SIN registrar el gasto.',
      confirmLabel: 'Omitir',
      destructive: false,
    );
    if (!ok) return;
    await ref.read(recurringRepoProvider).skipCharge(c);
    if (context.mounted) showAppSnackBar(context, 'Cobro omitido');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pending = ref.watch(pendingChargesProvider).value ?? const [];
    final catsMap = ref.watch(categoriesMapProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: pending.isEmpty
          ? EmptyState(
              icon: Icons.check_circle_outline,
              title: 'Estás al día',
              message:
                  'Cuando un gasto recurrente llegue a su fecha de cobro, aparecerá aquí para que lo confirmes.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Cobros pendientes de confirmar. Al confirmar, el gasto se registra con la fecha de cobro.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                for (final c in pending)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CategoryAvatar(
                                  category: catsMap[c.categoryId], size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(c.name,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${formatCop(c.amount)} · cobro del ${formatDayMonth(c.dueDate)}'
                                      '${catsMap[c.categoryId] == null ? '' : ' · ${catsMap[c.categoryId]!.name}'}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                              color: theme.colorScheme
                                                  .onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (c.overduePeriods > 1)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer
                                      .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Acumula ${c.overduePeriods} meses sin confirmar: este es el más antiguo',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                      color:
                                          theme.colorScheme.onErrorContainer),
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => _skip(context, ref, c),
                                child: const Text('Omitir'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: () => _confirm(context, ref, c),
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Confirmar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
