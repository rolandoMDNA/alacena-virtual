import 'package:material_ui/material_ui.dart';

import '../../models/shopping_item.dart';
import '../../state/pantry_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/text_normalizer.dart';
import '../widgets/product_picker_sheet.dart';

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = controller.shoppingItems.length;
    final checked = controller.checkedShoppingCount;
    final progress = total == 0 ? 0.0 : checked / total;
    final groups = controller.shoppingAisleGroups;

    return Column(
      children: [
        // Cabecera de Modo Supermercado Inteligente
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Card(
            color: controller.supermarketMode
                ? scheme.primaryContainer.withValues(alpha: 0.45)
                : Theme.of(context).cardTheme.color,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🛒', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Modo Supermercado',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              controller.supermarketMode
                                  ? 'Ordenado por pasillos (congelados al final)'
                                  : 'Vista estándar sin ruta de pasillos',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: controller.supermarketMode,
                        onChanged: controller.setSupermarketMode,
                      ),
                    ],
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$checked de $total en el carro',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (controller.supermarketMode && checked > 0)
                          InkWell(
                            onTap: () => controller.setHideCheckedInSupermarket(
                              !controller.hideCheckedInSupermarket,
                            ),
                            child: Text(
                              controller.hideCheckedInSupermarket
                                  ? 'Mostrar marcados'
                                  : 'Ocultar marcados',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Botón destacado para volcar lo comprado a la Alacena
        if (checked > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.freshEmerald,
                ),
                onPressed: () async {
                  final moved = await controller.completeSupermarketCheckout();
                  if (moved > 0 && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                          '🏠 ¡Compra guardada! $moved producto(s) añadidos a tu Alacena con fecha fresca.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.inventory_rounded),
                label: Text(
                  'Terminar compra · Guardar $checked en Alacena',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),

        // Lista de artículos (agrupada por pasillos o plana)
        Expanded(
          child: total == 0
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🛍️', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        const Text(
                          'Lista de la compra vacía',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Los productos que bajen del mínimo en casa aparecerán aquí solos, o puedes añadirlos manualmente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => showProductPickerSheet(
                            context: context,
                            controller: controller,
                            destination: PickerDestination.shopping,
                          ),
                          icon: const Icon(Icons.add_shopping_cart_rounded),
                          label: const Text('Añadir productos a comprar'),
                        ),
                      ],
                    ),
                  ),
                )
              : controller.supermarketMode
                  ? ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 4, bottom: 6),
                                child: Row(
                                  children: [
                                    Text(
                                      '${group.category.emoji} ${group.category.label}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        group.category.aisleHint,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...group.items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _ShoppingItemTile(
                                    item: item,
                                    controller: controller,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: controller.shoppingItems.length,
                      itemBuilder: (context, index) {
                        final item = controller.shoppingItems[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ShoppingItemTile(
                            item: item,
                            controller: controller,
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _ShoppingItemTile extends StatelessWidget {
  const _ShoppingItemTile({
    required this.item,
    required this.controller,
  });

  final ShoppingItem item;
  final PantryController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final step = item.unit.step;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline_rounded, color: scheme.onErrorContainer),
      ),
      onDismissed: (_) => controller.removeShoppingItem(item.id),
      child: Card(
        color: item.isChecked
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.4)
            : Theme.of(context).cardTheme.color,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => controller.toggleShoppingChecked(item.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Transform.scale(
                  scale: 1.15,
                  child: Checkbox(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    value: item.isChecked,
                    onChanged: (_) => controller.toggleShoppingChecked(item.id),
                  ),
                ),
                Text(item.emoji, style: const TextStyle(fontSize: 23)),
                const SizedBox(width: 10),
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
                              item.isChecked ? TextDecoration.lineThrough : null,
                          color: item.isChecked
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            '→ ${item.targetLocation.emoji} ${item.targetLocation.label}',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (item.reason != null && item.reason!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: (item.isAutoAdded
                                          ? AppTheme.warningAmber
                                          : scheme.primary)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.isAutoAdded
                                      ? '⚡ ${item.reason}'
                                      : item.reason!,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: item.isAutoAdded
                                        ? AppTheme.warningAmber
                                        : scheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          controller.adjustShoppingQuantity(item.id, -step),
                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                    ),
                    Text(
                      '${formatQuantity(item.quantity)} ${item.unit.label}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          controller.adjustShoppingQuantity(item.id, step),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
