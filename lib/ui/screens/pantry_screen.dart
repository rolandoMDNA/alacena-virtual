import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../models/pantry_item.dart';
import '../../services/smart_pantry_engine.dart';
import '../../state/pantry_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/text_normalizer.dart';
import '../widgets/edit_pantry_item_sheet.dart';
import '../widgets/product_picker_sheet.dart';

enum PantrySortMode {
  smartUrgency('Prioridad inteligente'),
  name('Alfabético'),
  lowStock('Menor stock');

  const PantrySortMode(this.label);
  final String label;
}

class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  StorageLocation? _locationFilter;
  PantrySortMode _sortMode = PantrySortMode.smartUrgency;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = normalizeSearchText(_searchCtrl.text);

    final analyzed = widget.controller.pantryItems
        .where((item) {
          if (_locationFilter != null && item.location != _locationFilter) {
            return false;
          }
          if (query.isEmpty) return true;
          return normalizeSearchText(item.name).contains(query) ||
              normalizeSearchText(item.category.label).contains(query);
        })
        .map((item) => widget.controller.engine.analyzeItemHealth(item))
        .toList();

    analyzed.sort((a, b) {
      switch (_sortMode) {
        case PantrySortMode.smartUrgency:
          return b.urgencyScore.compareTo(a.urgencyScore);
        case PantrySortMode.name:
          return a.item.name.compareTo(b.item.name);
        case PantrySortMode.lowStock:
          final ratioA = a.item.minStock > 0 ? a.item.quantity / a.item.minStock : 99;
          final ratioB = b.item.minStock > 0 ? b.item.quantity / b.item.minStock : 99;
          return ratioA.compareTo(ratioB);
      }
    });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar en casa...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<PantrySortMode>(
                tooltip: 'Ordenar',
                initialValue: _sortMode,
                onSelected: (mode) => setState(() => _sortMode = mode),
                itemBuilder: (ctx) => PantrySortMode.values
                    .map(
                      (mode) => PopupMenuItem(
                        value: mode,
                        child: Text(mode.label),
                      ),
                    )
                    .toList(),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Icon(Icons.sort_rounded),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('Todo (${widget.controller.pantryItems.length})'),
                  selected: _locationFilter == null,
                  onSelected: (_) => setState(() => _locationFilter = null),
                ),
              ),
              ...StorageLocation.values.map((loc) {
                final count = widget.controller.pantryItems
                    .where((e) => e.location == loc)
                    .length;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${loc.emoji} ${loc.label} ($count)'),
                    selected: _locationFilter == loc,
                    onSelected: (_) => setState(() {
                      _locationFilter = _locationFilter == loc ? null : loc;
                    }),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: analyzed.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🧺', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        const Text(
                          'No hay productos en esta vista',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Elige de la lista precargada o añade uno nuevo en segundos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => showProductPickerSheet(
                            context: context,
                            controller: widget.controller,
                            destination: PickerDestination.pantry,
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Añadir productos'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: analyzed.length,
                  itemBuilder: (context, index) {
                    final health = analyzed[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PantryItemCard(
                        analysis: health,
                        controller: widget.controller,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PantryItemCard extends StatelessWidget {
  const _PantryItemCard({
    required this.analysis,
    required this.controller,
  });

  final ItemHealthAnalysis analysis;
  final PantryController controller;

  Color _badgeColor() {
    if (analysis.item.isOutOfStock ||
        analysis.expiryStatus == ExpiryStatus.expired ||
        analysis.expiryStatus == ExpiryStatus.urgent) {
      return AppTheme.urgentCoral;
    }
    if (analysis.hasWasteRisk ||
        analysis.expiryStatus == ExpiryStatus.soon ||
        analysis.item.isLowStock) {
      return AppTheme.warningAmber;
    }
    return AppTheme.freshEmerald;
  }

  @override
  Widget build(BuildContext context) {
    final PantryItem item = analysis.item;
    final scheme = Theme.of(context).colorScheme;
    final statusColor = _badgeColor();
    final step = item.unit.step;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showEditPantryItemSheet(
          context: context,
          controller: controller,
          item: item,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: item.category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(item.emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        decoration:
                            item.isOutOfStock ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.location.emoji} ${item.location.label} · ${item.category.shortLabel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        analysis.summaryLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Controles táctiles rápidos (- / cantidad / +)
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Consumir ${formatQuantity(step)} ${item.unit.label}',
                      onPressed: item.quantity <= 0
                          ? null
                          : () async {
                              final autoAdded = await controller.adjustPantryQuantity(
                                item.id,
                                -step,
                              );
                              if (autoAdded && context.mounted) {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 2),
                                    content: Text(
                                      '🛒 ${item.name} bajo mínimos: añadido a la lista de la compra',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.remove_rounded, size: 19),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatQuantity(item.quantity),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            item.unit.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Añadir ${formatQuantity(step)} ${item.unit.label}',
                      onPressed: () => controller.adjustPantryQuantity(item.id, step),
                      icon: const Icon(Icons.add_rounded, size: 19),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
