import 'package:material_ui/material_ui.dart';

import '../../services/smart_pantry_engine.dart';
import '../../state/pantry_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/product_picker_sheet.dart';
import 'recipes_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
  });

  final PantryController controller;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final insights = controller.smartInsights;
    final topRecipes = controller.recipeRecommendations.take(3).toList();
    final availableHomeItems =
        controller.pantryItems.where((e) => e.quantity > 0.001).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Resumen numérico interactivo
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                emoji: '🏠',
                value: '$availableHomeItems',
                label: 'En casa',
                accent: AppTheme.primaryGreen,
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                emoji: '⏳',
                value: '${controller.expiringSoonCount}',
                label: 'Por caducar',
                accent: controller.expiringSoonCount > 0
                    ? AppTheme.warningAmber
                    : AppTheme.freshEmerald,
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                emoji: '🛒',
                value: '${controller.pendingShoppingCount}',
                label: 'Por comprar',
                accent: scheme.primary,
                onTap: () => onNavigateTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Acciones rápidas de 1 toque
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => showProductPickerSheet(
                  context: context,
                  controller: controller,
                  destination: PickerDestination.pantry,
                ),
                icon: const Icon(Icons.add_home_outlined, size: 19),
                label: const Text('Añadir a casa'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => showProductPickerSheet(
                  context: context,
                  controller: controller,
                  destination: PickerDestination.shopping,
                ),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 19),
                label: const Text('A la compra'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Sección de Algoritmos de Asistencia: Alertas inteligentes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Asistente inteligente',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (insights.isNotEmpty)
              Text(
                '${insights.length} avisos',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (controller.pantryItems.isEmpty)
          Card(
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('🧺', style: TextStyle(fontSize: 26)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tu alacena empieza limpia',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tienes ${controller.fullCatalog.length} productos precargados listos para elegir con un toque sin escribir nada, o puedes crear los tuyos manualmente.',
                    style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => showProductPickerSheet(
                      context: context,
                      controller: controller,
                      destination: PickerDestination.pantry,
                    ),
                    icon: const Icon(Icons.playlist_add_rounded),
                    label: const Text('Explorar catálogo precargado'),
                  ),
                ],
              ),
            ),
          )
        else if (insights.isEmpty)
          Card(
            color: AppTheme.freshEmerald.withValues(alpha: 0.08),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('✨', style: TextStyle(fontSize: 26)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tu alacena está al día',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Sin caducidades urgentes ni productos por debajo del mínimo.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...insights.take(5).map(
                (insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _InsightCard(
                    insight: insight,
                    onTap: () {
                      if (insight.type == InsightType.lowStock) {
                        onNavigateTab(2);
                      } else if (insight.type == InsightType.expiringSoon ||
                          insight.type == InsightType.wasteRisk) {
                        onNavigateTab(3);
                      } else {
                        onNavigateTab(1);
                      }
                    },
                  ),
                ),
              ),

        const SizedBox(height: 18),

        // Sugeridor "¿Qué cocino hoy?"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '¿Qué cocino hoy?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => onNavigateTab(3),
              child: const Text('Ver todas'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...topRecipes.map(
          (rec) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => showRecipeDetailSheet(
                  context: context,
                  controller: controller,
                  recommendation: rec,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(rec.recipe.emoji, style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.recipe.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _SmallBadge(
                                  text: rec.canCookNow
                                      ? '✓ Tienes todo (${rec.recipe.prepMinutes} min)'
                                      : 'Faltan ${rec.missingRequiredCount} ing.',
                                  color: rec.canCookNow
                                      ? AppTheme.freshEmerald
                                      : AppTheme.warningAmber,
                                ),
                                if (rec.expiringIngredientsNames.isNotEmpty)
                                  _SmallBadge(
                                    text:
                                        '♻️ Aprovecha ${rec.expiringIngredientsNames.first}',
                                    color: AppTheme.urgentCoral,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.emoji,
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String emoji;
  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 20)),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.insight,
    required this.onTap,
  });

  final SmartInsight insight;
  final VoidCallback onTap;

  Color _colorForType(InsightType type) {
    switch (type) {
      case InsightType.expired:
      case InsightType.expiringSoon:
        return AppTheme.urgentCoral;
      case InsightType.wasteRisk:
      case InsightType.predictedRunOut:
        return AppTheme.warningAmber;
      case InsightType.lowStock:
        return AppTheme.primaryGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _colorForType(insight.type);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(insight.emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insight.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      insight.subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
