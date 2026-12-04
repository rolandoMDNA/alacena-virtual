import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../models/pantry_item.dart';
import '../../state/pantry_controller.dart';
import '../../utils/text_normalizer.dart';

Future<void> showEditPantryItemSheet({
  required BuildContext context,
  required PantryController controller,
  required PantryItem item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EditPantryItemSheet(controller: controller, item: item),
  );
}

class _EditPantryItemSheet extends StatefulWidget {
  const _EditPantryItemSheet({
    required this.controller,
    required this.item,
  });

  final PantryController controller;
  final PantryItem item;

  @override
  State<_EditPantryItemSheet> createState() => _EditPantryItemSheetState();
}

class _EditPantryItemSheetState extends State<_EditPantryItemSheet> {
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _minCtrl;
  late StorageLocation _location;
  late bool _autoRestock;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(
      text: formatQuantity(widget.item.quantity).replaceAll(',', '.'),
    );
    _minCtrl = TextEditingController(
      text: formatQuantity(widget.item.minStock).replaceAll(',', '.'),
    );
    _location = widget.item.location;
    _autoRestock = widget.item.autoRestock;
    _expiryDate = widget.item.expiryDate;
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 1825)),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _save() async {
    final qty = double.tryParse(_qtyCtrl.text.replaceAll(',', '.')) ?? widget.item.quantity;
    final minStock = double.tryParse(_minCtrl.text.replaceAll(',', '.')) ?? widget.item.minStock;

    final updated = widget.item.copyWith(
      quantity: qty.clamp(0.0, 999999.0),
      minStock: minStock.clamp(0.0, 999999.0),
      location: _location,
      autoRestock: _autoRestock,
      expiryDate: _expiryDate,
      clearExpiryDate: _expiryDate == null,
    );

    await widget.controller.updatePantryItem(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(widget.item.emoji, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.item.category.label,
                        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar de la alacena',
                  onPressed: () async {
                    await widget.controller.removePantryItem(widget.item.id);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Cantidad disponible',
                      suffixText: widget.item.unit.label,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _minCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Avisar / comprar al bajar de',
                      suffixText: widget.item.unit.label,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Ubicación en casa',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 8),
            SegmentedButton<StorageLocation>(
              segments: StorageLocation.values
                  .map(
                    (loc) => ButtonSegment<StorageLocation>(
                      value: loc,
                      label: Text('${loc.emoji} ${loc.label}'),
                    ),
                  )
                  .toList(),
              selected: {_location},
              onSelectionChanged: (s) => setState(() => _location = s.first),
            ),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Auto-añadir a la lista de la compra',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Lo añade automáticamente cuando baje del stock mínimo',
                style: TextStyle(fontSize: 12),
              ),
              value: _autoRestock,
              onChanged: (v) => setState(() => _autoRestock = v),
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fecha de caducidad / consumo preferente',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _expiryDate != null
                          ? 'Vence el ${_formatDate(_expiryDate!)}'
                          : 'Sin fecha límite asignada',
                      style: TextStyle(fontSize: 13, color: scheme.primary),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _pickCustomDate,
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: const Text('Calendario'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('+3 días'),
                  onPressed: () =>
                      setState(() => _expiryDate = today.add(const Duration(days: 3))),
                ),
                ActionChip(
                  label: const Text('+7 días'),
                  onPressed: () =>
                      setState(() => _expiryDate = today.add(const Duration(days: 7))),
                ),
                ActionChip(
                  label: const Text('+15 días'),
                  onPressed: () =>
                      setState(() => _expiryDate = today.add(const Duration(days: 15))),
                ),
                ActionChip(
                  label: const Text('+1 mes'),
                  onPressed: () =>
                      setState(() => _expiryDate = today.add(const Duration(days: 30))),
                ),
                if (_expiryDate != null)
                  ActionChip(
                    label: const Text('Quitar fecha'),
                    onPressed: () => setState(() => _expiryDate = null),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _save,
                child: const Text(
                  'Guardar cambios',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
