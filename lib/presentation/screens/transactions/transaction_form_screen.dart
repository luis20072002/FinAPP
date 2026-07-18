import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_icons.dart';
import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/month_key.dart';
import '../../../domain/tx_type.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/dialogs.dart';

/// Alta y edición de movimientos. El flujo de "nuevo gasto" está pensado para
/// el mínimo de taps: monto con teclado numérico ya abierto → categoría →
/// guardar (la fecha ya viene en hoy y la nota es opcional).
class TransactionFormScreen extends ConsumerStatefulWidget {
  final TransactionRow? existing;
  final TxType initialType;

  const TransactionFormScreen(
      {super.key, this.existing, this.initialType = TxType.expense});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  late TxType _type;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  int? _categoryId;
  late DateTime _date;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _amountCtrl =
        TextEditingController(text: e == null ? '' : formatMiles(e.amount));
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId;
    _date = e?.date ?? dateOnly(DateTime.now());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  bool get _canSave =>
      parseCopInput(_amountCtrl.text) > 0 && _categoryId != null;

  Future<void> _save({required bool addAnother}) async {
    final repo = ref.read(transactionRepoProvider);
    final amount = parseCopInput(_amountCtrl.text);
    if (_isEditing) {
      await repo.update(
        widget.existing!.id,
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        date: _date,
        note: _noteCtrl.text,
      );
    } else {
      await repo.insert(
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        date: _date,
        note: _noteCtrl.text,
      );
    }
    if (!mounted) return;
    if (addAnother) {
      showAppSnackBar(context,
          _type.isIncome ? 'Ingreso guardado' : 'Gasto guardado');
      _amountCtrl.clear();
      _noteCtrl.clear();
      setState(() {});
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Eliminar movimiento',
      message: 'Esta acción no se puede deshacer.',
    );
    if (!ok || !mounted) return;
    await ref.read(transactionRepoProvider).delete(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 366)),
      helpText: 'Fecha del movimiento',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cats = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
    final typeCats = [for (final c in cats) if (c.type == _type) c];
    final accent = _type.isIncome ? incomeColor : expenseColor;
    final today = dateOnly(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing
            ? 'Editar movimiento'
            : (_type.isIncome ? 'Nuevo ingreso' : 'Nuevo gasto')),
        actions: [
          if (_isEditing)
            IconButton(
                tooltip: 'Eliminar',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          SegmentedButton<TxType>(
            segments: const [
              ButtonSegment(
                  value: TxType.expense,
                  label: Text('Gasto'),
                  icon: Icon(Icons.remove)),
              ButtonSegment(
                  value: TxType.income,
                  label: Text('Ingreso'),
                  icon: Icon(Icons.add)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              // La categoría pertenece a un tipo: al cambiar de tipo se
              // limpia si ya no corresponde.
              final cat = ref.read(categoriesMapProvider)[_categoryId];
              if (cat != null && cat.type != _type) _categoryId = null;
            }),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _amountCtrl,
            autofocus: !_isEditing,
            keyboardType: TextInputType.number,
            inputFormatters: [CopInputFormatter()],
            onChanged: (_) => setState(() {}),
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: accent),
            decoration: InputDecoration(
              labelText: 'Monto',
              prefixText: r'$ ',
              prefixStyle: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700, color: accent),
              hintText: '0',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Categoría', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          if (typeCats.isEmpty)
            Text('No hay categorías de este tipo. Crea una en Más → Categorías.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in typeCats)
                  ChoiceChip(
                    avatar: Icon(iconForKey(c.icon),
                        size: 18,
                        color: _categoryId == c.id
                            ? theme.colorScheme.onSecondaryContainer
                            : Color(c.color)),
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _categoryId = c.id),
                  ),
              ],
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Fecha', style: theme.textTheme.labelLarge),
              const SizedBox(width: 12),
              ActionChip(
                avatar: const Icon(Icons.event, size: 18),
                label: Text(
                    _date == today ? 'Hoy' : formatDateShort(_date)),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteCtrl,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: 'Nota (opcional)',
              counterText: '',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: _canSave ? () => _save(addAnother: false) : null,
            child: Text(_isEditing ? 'Guardar cambios' : 'Guardar',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          if (!_isEditing) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _canSave ? () => _save(addAnother: true) : null,
              child: const Text('Guardar y agregar otro'),
            ),
          ],
        ],
      ),
    );
  }
}
