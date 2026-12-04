import 'package:material_ui/material_ui.dart';

import '../../models/catalog_product.dart';
import '../../models/recipe.dart';
import '../../services/smart_pantry_engine.dart';
import '../../state/pantry_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/text_normalizer.dart';

enum RecipeFilter {
  all('Todas'),
  readyNow('Listas hoy'),
  antiWaste('Aprovechan caducidad');

  const RecipeFilter(this.label);
  final String label;
}

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  RecipeFilter _filter = RecipeFilter.all;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allRecs = widget.controller.recipeRecommendations;
    final filtered = allRecs.where((r) {
      switch (_filter) {
        case RecipeFilter.all:
          return true;
        case RecipeFilter.readyNow:
          return r.canCookNow;
        case RecipeFilter.antiWaste:
          return r.expiringIngredientsNames.isNotEmpty;
      }
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: RecipeFilter.values.map((f) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f.label),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _showCreateCustomRecipeSheet(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Receta'),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('👨‍🍳', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        const Text(
                          'Sin recetas en este filtro ahora mismo',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Prueba el filtro "Todas" o añade más ingredientes a tu alacena.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final rec = filtered[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RecipeCard(
                        recommendation: rec,
                        onTap: () => showRecipeDetailSheet(
                          context: context,
                          controller: widget.controller,
                          recommendation: rec,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showCreateCustomRecipeSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CreateRecipeSheet(controller: widget.controller),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({
    required this.recommendation,
    required this.onTap,
  });

  final RecipeRecommendation recommendation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final recipe = recommendation.recipe;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(recipe.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '⏱ ${recipe.prepMinutes} min · 🍽 ${recipe.servings} raciones · Afinidad ${recommendation.score.round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: (recommendation.canCookNow
                              ? AppTheme.freshEmerald
                              : AppTheme.warningAmber)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      recommendation.canCookNow
                          ? '✓ Tienes todos los ingredientes'
                          : 'Faltan ${recommendation.missingRequiredCount} ingrediente(s)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: recommendation.canCookNow
                            ? AppTheme.freshEmerald
                            : AppTheme.warningAmber,
                      ),
                    ),
                  ),
                  if (recommendation.expiringIngredientsNames.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.urgentCoral.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '♻️ Prioriza: ${recommendation.expiringIngredientsNames.join(", ")}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.urgentCoral,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showRecipeDetailSheet({
  required BuildContext context,
  required PantryController controller,
  required RecipeRecommendation recommendation,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RecipeDetailSheet(
      controller: controller,
      recommendation: recommendation,
    ),
  );
}

class _RecipeDetailSheet extends StatelessWidget {
  const _RecipeDetailSheet({
    required this.controller,
    required this.recommendation,
  });

  final PantryController controller;
  final RecipeRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final recipe = recommendation.recipe;

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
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
          const SizedBox(height: 14),
          Row(
            children: [
              Text(recipe.emoji, style: const TextStyle(fontSize: 34)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${recipe.prepMinutes} min · ${recipe.servings} raciones',
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                const Text(
                  'Ingredientes y estado en tu alacena',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...recommendation.ingredientStatuses.map((status) {
                  final ing = status.ingredient;
                  final ok = status.isSatisfied;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              ok
                                  ? Icons.check_circle_rounded
                                  : Icons.shopping_cart_checkout_rounded,
                              color: ok ? AppTheme.freshEmerald : AppTheme.warningAmber,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ing.name}${ing.optional ? " (opcional)" : ""}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    ok
                                        ? 'Necesitas ${formatQuantity(ing.quantity)} ${ing.unit.label} · Tienes ${formatQuantity(status.availableQuantity)} ${ing.unit.label}'
                                        : 'Faltan ${formatQuantity(status.missingQuantity)} ${ing.unit.label} (tienes ${formatQuantity(status.availableQuantity)})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (status.isExpiringSoon)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.urgentCoral.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Caduca pronto',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.urgentCoral,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                const Text(
                  'Pasos rápidos',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...recipe.steps.asMap().entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: scheme.primaryContainer,
                          child: Text(
                            '${entry.key + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(fontSize: 14, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!recommendation.canCookNow) ...[
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final count = await controller
                          .addMissingRecipeIngredientsToShopping(recommendation);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              '🛒 $count ingrediente(s) faltantes añadidos a tu lista de la compra',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('Comprar faltantes'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final autoRestocked = await controller.cookRecipe(recipe);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text(
                            autoRestocked > 0
                                ? '👨‍🍳 ¡Buen provecho! Ingredientes descontados y $autoRestocked repuesto(s) en la compra.'
                                : '👨‍🍳 ¡Buen provecho! Ingredientes descontados de tu alacena.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.restaurant_rounded),
                  label: const Text('¡Cocinar y descontar!'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateRecipeSheet extends StatefulWidget {
  const _CreateRecipeSheet({required this.controller});
  final PantryController controller;

  @override
  State<_CreateRecipeSheet> createState() => _CreateRecipeSheetState();
}

class _CreateRecipeSheetState extends State<_CreateRecipeSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _minutesCtrl = TextEditingController(text: '20');
  final TextEditingController _stepsCtrl = TextEditingController();
  final Set<String> _selectedCatalogIds = {};

  @override
  void dispose() {
    _titleCtrl.dispose();
    _minutesCtrl.dispose();
    _stepsCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveRecipe() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || _selectedCatalogIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Indica el título y elige al menos un ingrediente'),
        ),
      );
      return;
    }

    final catalogMap = widget.controller.catalogById;
    final ingredients = _selectedCatalogIds
        .map((id) => catalogMap[id])
        .whereType<CatalogProduct>()
        .map(
          (p) => RecipeIngredient(
            catalogProductId: p.id,
            name: p.name,
            quantity: p.defaultUnit.step,
            unit: p.defaultUnit,
          ),
        )
        .toList();

    final rawSteps = _stepsCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final recipe = Recipe(
      id: 'rec_custom_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      emoji: '🍲',
      prepMinutes: int.tryParse(_minutesCtrl.text) ?? 20,
      servings: 2,
      ingredients: ingredients,
      steps: rawSteps.isEmpty
          ? ['Prepara y cocina los ingredientes seleccionados a tu gusto.']
          : rawSteps,
      isCustom: true,
    );

    await widget.controller.addCustomRecipe(recipe);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.controller.fullCatalog;

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Nueva receta propia',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre del plato'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _minutesCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Min.'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Elige los ingredientes del catálogo:',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              itemCount: catalog.length,
              itemBuilder: (ctx, i) {
                final item = catalog[i];
                final selected = _selectedCatalogIds.contains(item.id);
                return CheckboxListTile(
                  dense: true,
                  value: selected,
                  title: Text('${item.emoji} ${item.name}'),
                  subtitle: Text(
                    '1 porción = ${formatQuantity(item.defaultUnit.step)} ${item.defaultUnit.label}',
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedCatalogIds.add(item.id);
                      } else {
                        _selectedCatalogIds.remove(item.id);
                      }
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _stepsCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notas o pasos (opcional, uno por línea)',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _saveRecipe,
              child: const Text('Guardar receta'),
            ),
          ),
        ],
      ),
    );
  }
}
