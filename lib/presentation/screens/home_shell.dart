import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/time_range.dart';
import '../../domain/tx_type.dart';
import '../providers.dart';
import 'dashboard/dashboard_screen.dart';
import 'goals/goal_form_screen.dart';
import 'goals/goals_screen.dart';
import 'more/more_screen.dart';
import 'notifications/notifications_screen.dart';
import 'reports/reports_screen.dart';
import 'transactions/transaction_form_screen.dart';
import 'transactions/transactions_screen.dart';

/// Estructura principal: bottom navigation con 5 secciones y campana de
/// notificaciones (recurrentes pendientes) siempre visible con badge.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  int _index = 0;

  static const _titles = ['Inicio', 'Movimientos', 'Informes', 'Metas', 'Más'];

  void _goToTab(int i) => setState(() => _index = i);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Al volver a la app puede haber cambiado el día (o el mes): se
    // recalculan los cobros pendientes y los presets de rango de tiempo.
    ref.invalidate(pendingChargesProvider);
    final range = ref.read(rangeProvider);
    if (range.preset != RangePreset.custom) {
      ref.read(rangeProvider.notifier).setPreset(range.preset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NotificationsScreen()),
            ),
            icon: Badge.count(
              count: pending,
              isLabelVisible: pending > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onNavigate: _goToTab),
          const TransactionsScreen(),
          ReportsScreen(onNavigate: _goToTab),
          const GoalsScreen(),
          const MoreScreen(),
        ],
      ),
      floatingActionButton: switch (_index) {
        1 => FloatingActionButton(
            tooltip: 'Agregar movimiento',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const TransactionFormScreen(
                      initialType: TxType.expense)),
            ),
            child: const Icon(Icons.add),
          ),
        3 => FloatingActionButton(
            tooltip: 'Nueva meta',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GoalFormScreen()),
            ),
            child: const Icon(Icons.add),
          ),
        _ => null,
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goToTab,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Movs'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: 'Informes'),
          NavigationDestination(
              icon: Icon(Icons.savings_outlined),
              selectedIcon: Icon(Icons.savings),
              label: 'Metas'),
          NavigationDestination(
              icon: Icon(Icons.more_horiz),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'Más'),
        ],
      ),
    );
  }
}
