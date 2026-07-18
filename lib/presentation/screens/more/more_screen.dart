import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sample_data.dart';
import '../../providers.dart';
import '../../widgets/dialogs.dart';
import '../categories/categories_screen.dart';
import '../notifications/notifications_screen.dart';
import '../recurring/recurring_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _loadSample(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final hasData = await hasAnyTransaction(db);
    if (!context.mounted) return;
    if (hasData) {
      final ok = await confirmAction(
        context,
        title: 'Cargar datos de ejemplo',
        message:
            'Ya tienes movimientos registrados. Los datos de ejemplo se agregarán encima de los tuyos (luego puedes borrar todo desde esta misma pantalla).',
        confirmLabel: 'Cargar',
        destructive: false,
      );
      if (!ok || !context.mounted) return;
    }
    await insertSampleData(db);
    if (context.mounted) {
      showAppSnackBar(context,
          'Datos de ejemplo cargados: revisa el inicio, los informes y la campana');
    }
  }

  Future<void> _wipe(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAction(
      context,
      title: 'Borrar todos los datos',
      message:
          'Se eliminarán TODOS los movimientos, metas, aportes y recurrentes, y las categorías volverán a las iniciales. Esta acción no se puede deshacer.',
      confirmLabel: 'Borrar todo',
    );
    if (!ok || !context.mounted) return;
    await wipeAllData(ref.read(databaseProvider));
    if (context.mounted) showAppSnackBar(context, 'Datos borrados');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pending = ref.watch(pendingCountProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: const Text('Categorías'),
                subtitle: const Text('Crea, edita y elimina tus categorías'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CategoriesScreen())),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.autorenew),
                title: const Text('Gastos recurrentes'),
                subtitle: const Text('Cobros mensuales que confirmas tú'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RecurringScreen())),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: Badge.count(
                  count: pending,
                  isLabelVisible: pending > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                title: const Text('Notificaciones'),
                subtitle: const Text('Cobros pendientes de confirmar'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen())),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.science_outlined),
                title: const Text('Cargar datos de ejemplo'),
                subtitle: const Text(
                    '4 meses de movimientos, metas y recurrentes de prueba'),
                onTap: () => _loadSample(context, ref),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading:
                    Icon(Icons.delete_forever, color: theme.colorScheme.error),
                title: Text('Borrar todos los datos',
                    style: TextStyle(color: theme.colorScheme.error)),
                subtitle: const Text(
                    'Movimientos, metas, recurrentes y categorías personalizadas'),
                onTap: () => _wipe(context, ref),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Acerca de FinAPP'),
            subtitle: const Text('v1.0 · 100 % offline, tus datos viven solo en este teléfono'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'FinAPP',
              applicationVersion: '1.0.0',
              applicationLegalese: 'App personal de finanzas. Sin nube, sin cuentas, sin anuncios.',
              children: const [
                SizedBox(height: 12),
                Text(
                    'Todos los datos se guardan localmente en una base SQLite dentro del teléfono. '
                    'Hecha con Flutter, drift y Riverpod.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
