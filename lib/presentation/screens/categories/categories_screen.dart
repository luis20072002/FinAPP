import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_icons.dart';
import '../../../data/database.dart';
import '../../../domain/tx_type.dart';
import '../../providers.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/dialogs.dart';

/// CRUD de categorías, separadas por tipo. Las "Otros" son del sistema:
/// no se eliminan porque reciben los movimientos de categorías borradas.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  Future<void> _delete(
      BuildContext context, WidgetRef ref, CategoryRow cat) async {
    final usage = await ref.read(categoryRepoProvider).usage(cat.id);
    if (!context.mounted) return;
    final parts = <String>[
      if (usage.transactions > 0)
        usage.transactions == 1
            ? '1 movimiento'
            : '${usage.transactions} movimientos',
      if (usage.recurring > 0)
        usage.recurring == 1
            ? '1 gasto recurrente'
            : '${usage.recurring} gastos recurrentes',
    ];
    final message = parts.isEmpty
        ? 'No tiene movimientos asociados.'
        : 'Sus ${parts.join(' y ')} se reasignarán a la categoría "Otros".';
    final ok = await confirmAction(
      context,
      title: 'Eliminar "${cat.name}"',
      message: message,
    );
    if (!ok) return;
    await ref.read(categoryRepoProvider).delete(cat.id);
    if (context.mounted) showAppSnackBar(context, 'Categoría eliminada');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cats = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
    final expenses = [for (final c in cats) if (c.type == TxType.expense) c];
    final incomes = [for (final c in cats) if (c.type == TxType.income) c];

    Widget group(String title, List<CategoryRow> list) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
              child: Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
            Card(
              child: Column(
                children: [
                  for (final c in list)
                    ListTile(
                      leading: CategoryAvatar(category: c),
                      title: Text(c.name),
                      subtitle: c.isSystem
                          ? Text('Del sistema: recibe lo de categorías eliminadas',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant))
                          : null,
                      onTap: () => _openForm(context, existing: c),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _openForm(context, existing: c),
                          ),
                          if (!c.isSystem)
                            IconButton(
                              tooltip: 'Eliminar',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => _delete(context, ref, c),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Categorías')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nueva categoría',
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          group('Gastos', expenses),
          group('Ingresos', incomes),
        ],
      ),
    );
  }

  void _openForm(BuildContext context, {CategoryRow? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => CategoryFormScreen(existing: existing)),
    );
  }
}

class CategoryFormScreen extends ConsumerStatefulWidget {
  final CategoryRow? existing;

  const CategoryFormScreen({super.key, this.existing});

  @override
  ConsumerState<CategoryFormScreen> createState() =>
      _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  late final TextEditingController _nameCtrl;
  late TxType _type;
  late String _icon;
  late int _color;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _type = e?.type ?? TxType.expense;
    _icon = e?.icon ?? categoryIconOptions.keys.first;
    _color = e?.color ?? categoryColorOptions.first.toARGB32();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(categoryRepoProvider);
    final name = _nameCtrl.text.trim();
    if (_isEditing) {
      await repo.update(widget.existing!.id,
          name: name, icon: _icon, color: _color);
    } else {
      await repo.insert(name: name, type: _type, icon: _icon, color: _color);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
          title: Text(_isEditing ? 'Editar categoría' : 'Nueva categoría')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (!_isEditing) ...[
            SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Gasto')),
                ButtonSegment(value: TxType.income, label: Text('Ingreso')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _nameCtrl,
            autofocus: !_isEditing,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 40,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Nombre',
              counterText: '',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Ícono', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final entry in categoryIconOptions.entries)
                InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => setState(() => _icon = entry.key),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _icon == entry.key
                          ? Color(_color).withValues(alpha: 0.22)
                          : theme.colorScheme.surfaceContainerHigh,
                      border: _icon == entry.key
                          ? Border.all(color: Color(_color), width: 2)
                          : null,
                    ),
                    child: Icon(entry.value,
                        size: 22,
                        color: _icon == entry.key
                            ? Color(_color)
                            : theme.colorScheme.onSurfaceVariant),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Color', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in categoryColorOptions)
                InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => setState(() => _color = c.toARGB32()),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c,
                      border: _color == c.toARGB32()
                          ? Border.all(
                              color: theme.colorScheme.onSurface, width: 3)
                          : null,
                    ),
                    child: _color == c.toARGB32()
                        ? const Icon(Icons.check, size: 20, color: Colors.black)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          FilledButton(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: _nameCtrl.text.trim().isEmpty ? null : _save,
            child: Text(_isEditing ? 'Guardar cambios' : 'Crear categoría',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
