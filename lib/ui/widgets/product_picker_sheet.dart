import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../state/pantry_controller.dart';
import '../../utils/text_normalizer.dart';

enum PickerDestination {
  pantry,
  shopping,
}

Future<void> showProductPickerSheet({
  required BuildContext context,
  required PantryController controller,
  required PickerDestination destination,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ProductPickerSheet(
      controller: controller,
      destination: destination,
    ),
  );
}

class ProductPickerSheet extends StatefulWidget {
  const ProductPickerSheet({
    super.key,
    required this.controller,
    required this.destination,
  });

  final PantryController controller;
  final PickerDestination destination;

  @override
  State<ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<ProductPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  ProductCategory? _selectedCategory;
  bool _showManualForm = false;

  // Campos del formulario manual
  final TextEditingController _manualNameCtrl = TextEditingController();
  final TextEditingController _manualQtyCtrl = TextEditingController(text: '1');
  final TextEditingController _manualMinCtrl = TextEditingController(text: '1');
  final TextEditingController _manualShelfDaysCtrl = TextEditingController(text: '10');
  String _selectedEmoji = '🥘';
  ProductCategory _manualCategory = ProductCategory.fruitsAndVeg;
  StorageLocation _manualLocation = StorageLocation.nevera;
  MeasurementUnit _manualUnit = MeasurementUnit.ud;

  static const List<String> _quickEmojis = [
    '🥘',
    '🍎',
    '🥦',
    '🥛',
    '🧀',
    '🍗',
    '🥩',
    '🐟',
    '🍝',
    '🥖',
    '🥫',
    '🫒',
    '🧃',
    '🧊',
    '🍪',
    '🥚',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _manualNameCtrl.dispose();
    _manualQtyCtrl.dispose();
    _manualMinCtrl.dispose();
    _manualShelfDaysCtrl.dispose();
    super.dispose();
  }

  void _openManualCreator([String? prefillName]) {
    setState(() {
      _showManualForm = true;
      if (prefillName != null && prefillName.trim().isNotEmpty) {
        _manualNameCtrl.text = prefillName.trim();
      }
      if (_selectedCategory != null) {
        _manualCategory = _selectedCategory!;
        _selectedEmoji = _selectedCategory!.emoji;
      }
      _applyDefaultsForUnit(_manualUnit);
    });
  }

  void _applyDefaultsForUnit(MeasurementUnit unit) {
    _manualQtyCtrl.text = formatQuantity(unit.defaultBuy).replaceAll(',', '.');
    _manualMinCtrl.text = formatQuantity(unit.defaultMin).replaceAll(',', '.');
  }

  Future<void> _submitManualProduct() async {
    final name = _manualNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe el nombre del producto')),
      );
      return;
    }

    final qty = double.tryParse(_manualQtyCtrl.text.replaceAll(',', '.')) ??
        _manualUnit.defaultBuy;
    final minStock = double.tryParse(_manualMinCtrl.text.replaceAll(',', '.')) ??
        _manualUnit.defaultMin;
    final shelfDays = int.tryParse(_manualShelfDaysCtrl.text) ?? 14;

    final created = await widget.controller.createCustomCatalogProduct(
      name: name,
      emoji: _selectedEmoji,
      category: _manualCategory,
      defaultLocation: _manualLocation,
      defaultUnit: _manualUnit,
      shelfLifeDays: shelfDays.clamp(1, 1095),
      suggestedMinStock: minStock.clamp(0, 99999),
      suggestedBuyQuantity: qty <= 0 ? _manualUnit.defaultBuy : qty,
    );

    if (widget.destination == PickerDestination.pantry) {
      await widget.controller.addCatalogToPantry(
        created,
        quantity: qty <= 0 ? created.suggestedBuyQuantity : qty,
        location: _manualLocation,
      );
    } else {
      await widget.controller.addCatalogToShopping(
        created,
        quantity: qty <= 0 ? created.suggestedBuyQuantity : qty,
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          widget.destination == PickerDestination.pantry
              ? '${created.emoji} ${created.name} guardado en catálogo y añadido a tu alacena'
              : '${created.emoji} ${created.name} guardado en catálogo y añadido a la compra',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPantry = widget.destination == PickerDestination.pantry;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _showManualForm
                            ? 'Nuevo producto personalizado'
                            : (isPantry
                                ? 'Añadir a Mi Alacena'
                                : 'Añadir a Lista de la Compra'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _showManualForm
                            ? 'Se guardará en tu catálogo para futuras veces'
                            : 'Toca + para añadir al instante o crea uno manual',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showManualForm)
                  TextButton.icon(
                    onPressed: () => setState(() => _showManualForm = false),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Catálogo'),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: () => _openManualCreator(_searchController.text),
                    icon: const Icon(Icons.edit_note_rounded, size: 19),
                    label: const Text('Manual'),
                  ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: _showManualForm ? _buildManualForm(context) : _buildCatalogBrowser(context),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogBrowser(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = _searchController.text;
    final isPantry = widget.destination == PickerDestination.pantry;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final filtered = widget.controller.fullCatalog.where((item) {
          if (_selectedCategory != null && item.category != _selectedCategory) {
            return false;
          }
          return item.matchesQuery(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar entre +70 productos (ej. leche, pollo, arroz...)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear_rounded),
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Todos'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                    ),
                  ),
                  ...ProductCategory.values.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${cat.emoji} ${cat.shortLabel}'),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() {
                          _selectedCategory = _selectedCategory == cat ? null : cat;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: filtered.length + (query.trim().isNotEmpty ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == filtered.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Card(
                        color: scheme.primaryContainer.withValues(alpha: 0.45),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            child: const Icon(Icons.add_rounded),
                          ),
                          title: Text(
                            'Crear "${query.trim()}" manualmente',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Añadir producto personalizado con tus propias unidades',
                          ),
                          onTap: () => _openManualCreator(query.trim()),
                        ),
                      ),
                    );
                  }

                  final product = filtered[index];
                  final inPantry = widget.controller.findPantryByCatalogId(product.id);
                  final inShop =
                      widget.controller.findUncheckedShoppingByCatalogId(product.id);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: product.category.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                product.emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          product.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      if (product.isCustom) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scheme.secondaryContainer,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Tuyo',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.onSecondaryContainer,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        '${product.defaultLocation.emoji} ${product.defaultLocation.label} · +${formatQuantity(product.suggestedBuyQuantity)} ${product.defaultUnit.label}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (inPantry != null && inPantry.quantity > 0)
                                        _MiniStatusPill(
                                          label:
                                              'En casa: ${formatQuantity(inPantry.quantity)} ${inPantry.unit.label}',
                                          color: scheme.primary,
                                        ),
                                      if (inShop != null)
                                        _MiniStatusPill(
                                          label:
                                              'En lista: ${formatQuantity(inShop.quantity)} ${inShop.unit.label}',
                                          color: Colors.deepOrange,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: () async {
                                if (isPantry) {
                                  await widget.controller.addCatalogToPantry(product);
                                } else {
                                  await widget.controller.addCatalogToShopping(product);
                                }
                              },
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(
                                '${formatQuantity(product.suggestedBuyQuantity)} ${product.defaultUnit.label}',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildManualForm(BuildContext context) {
    final isPantry = widget.destination == PickerDestination.pantry;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Icono rápido',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickEmojis.map((emoji) {
              final selected = _selectedEmoji == emoji;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _selectedEmoji = emoji),
                child: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 20)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _manualNameCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre del producto *',
              hintText: 'Ej. Tofu firme, Tomate seco, Leche sin lactosa...',
              prefixIcon: Icon(Icons.label_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<ProductCategory>(
            initialValue: _manualCategory,
            decoration: const InputDecoration(
              labelText: 'Categoría / Pasillo de supermercado',
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
            items: ProductCategory.values
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text('${c.emoji} ${c.label}'),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _manualCategory = val;
                  _selectedEmoji = val.emoji;
                });
              }
            },
          ),
          const SizedBox(height: 14),
          const Text(
            'Ubicación habitual en casa',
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
            selected: {_manualLocation},
            onSelectionChanged: (s) => setState(() => _manualLocation = s.first),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<MeasurementUnit>(
                  initialValue: _manualUnit,
                  decoration: const InputDecoration(labelText: 'Unidad'),
                  items: MeasurementUnit.values
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text('${u.fullName} (${u.label})'),
                        ),
                      )
                      .toList(),
                  onChanged: (u) {
                    if (u != null) {
                      setState(() {
                        _manualUnit = u;
                        _applyDefaultsForUnit(u);
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _manualQtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: isPantry ? 'Cantidad actual' : 'Cant. a comprar',
                    suffixText: _manualUnit.label,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualMinCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Stock mínimo (auto-compra)',
                    suffixText: _manualUnit.label,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _manualShelfDaysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duración estimada',
                    suffixText: 'días',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _submitManualProduct,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                isPantry
                    ? 'Guardar producto y añadir a Mi Alacena'
                    : 'Guardar producto y añadir a la Compra',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
