import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../providers.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';
import 'recurring_form_screen.dart';

/// Gastos recurrentes mensuales. La app no los descuenta sola: cuando llega
/// su fecha aparecen en Notificaciones y el usuario confirma cada cobro.
class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final recs = ref.watch(recurringProvider).value ?? const [];
    final catsMap = ref.watch(categoriesMapProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Gastos recurrentes')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nuevo recurrente',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecurringFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: recs.isEmpty
          ? EmptyState(
              icon: Icons.autorenew,
              title: 'Sin gastos recurrentes',
              message:
                  'Registra cobros mensuales (Netflix, arriendo, plan del celular…). Cuando llegue su día, te aparecerán en Notificaciones para confirmarlos.',
              actionLabel: 'Nuevo recurrente',
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RecurringFormScreen()),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Card(
                  child: Column(
                    children: [
                      for (final r in recs)
                        Opacity(
                          opacity: r.active ? 1 : 0.5,
                          child: ListTile(
                            leading:
                                CategoryAvatar(category: catsMap[r.categoryId]),
                            title: Text(r.name),
                            subtitle: Text(
                              '${formatCop(r.amount)} · día ${r.dayOfMonth} de cada mes'
                              '${r.active ? '' : ' · pausado'}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      RecurringFormScreen(existing: r)),
                            ),
                            trailing: Switch(
                              value: r.active,
                              onChanged: (v) => ref
                                  .read(recurringRepoProvider)
                                  .setActive(r.id, v),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Apaga el interruptor para pausar un recurrente sin borrarlo.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
    );
  }
}
