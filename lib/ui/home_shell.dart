import 'package:material_ui/material_ui.dart';

import '../state/pantry_controller.dart';
import 'screens/dashboard_screen.dart';
import 'screens/pantry_screen.dart';
import 'screens/recipes_screen.dart';
import 'screens/shopping_screen.dart';
import 'widgets/product_picker_sheet.dart';
import 'widgets/security_settings_sheet.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentTab = 0;

  static const List<String> _titles = [
    'Alacena Virtual',
    'Mi Alacena',
    'Lista de la Compra',
    '¿Qué cocino hoy?',
  ];

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final pendingShop = widget.controller.pendingShoppingCount;
        final expiringSoon = widget.controller.expiringSoonCount;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                if (_currentTab == 0) ...[
                  const Text('🥗 ', style: TextStyle(fontSize: 23)),
                ],
                Text(_titles[_currentTab]),
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark ? 'Cambiar a tema claro' : 'Cambiar a azul profundo',
                onPressed: () => widget.controller.toggleQuickTheme(brightness),
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.nights_stay_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Tema y seguridad',
                onPressed: () => showAppearanceAndSecuritySheet(
                  context: context,
                  controller: widget.controller,
                ),
                icon: const Icon(Icons.shield_outlined),
              ),
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                onSelected: (action) async {
                  if (action == 'tutorial') {
                    await widget.controller.reopenOnboarding();
                  } else if (action == 'security') {
                    if (!context.mounted) return;
                    await showAppearanceAndSecuritySheet(
                      context: context,
                      controller: widget.controller,
                    );
                  } else if (action == 'empty') {
                    if (!context.mounted) return;
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('¿Vaciar inventario y lista?'),
                        content: const Text(
                          'Se vaciarán tu alacena y lista de la compra actuales para empezar desde cero. El catálogo precargado y tus productos personalizados se conservan.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Vaciar'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await widget.controller.clearAllInventory();
                    }
                  } else if (action == 'demo') {
                    await widget.controller.loadDemoData();
                  }
                },
                itemBuilder: (ctx) => const [
                  PopupMenuItem(
                    value: 'tutorial',
                    child: Text('Ver tutorial de inicio'),
                  ),
                  PopupMenuItem(
                    value: 'security',
                    child: Text('Tema y seguridad'),
                  ),
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'demo',
                    child: Text('Cargar datos de ejemplo'),
                  ),
                  PopupMenuItem(
                    value: 'empty',
                    child: Text('Vaciar alacena y compra'),
                  ),
                ],
              ),
            ],
          ),
          body: IndexedStack(
            index: _currentTab,
            children: [
              DashboardScreen(
                controller: widget.controller,
                onNavigateTab: (index) => setState(() => _currentTab = index),
              ),
              PantryScreen(controller: widget.controller),
              ShoppingScreen(controller: widget.controller),
              RecipesScreen(controller: widget.controller),
            ],
          ),
          floatingActionButton: (_currentTab == 1 || _currentTab == 2)
              ? FloatingActionButton.extended(
                  onPressed: () => showProductPickerSheet(
                    context: context,
                    controller: widget.controller,
                    destination: _currentTab == 1
                        ? PickerDestination.pantry
                        : PickerDestination.shopping,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(_currentTab == 1 ? 'Añadir producto' : 'Añadir a compra'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentTab,
            onDestinationSelected: (idx) => setState(() => _currentTab = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome_rounded),
                label: 'Resumen',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: expiringSoon > 0,
                  label: Text('$expiringSoon'),
                  child: const Icon(Icons.kitchen_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: expiringSoon > 0,
                  label: Text('$expiringSoon'),
                  child: const Icon(Icons.kitchen_rounded),
                ),
                label: 'Alacena',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pendingShop > 0,
                  label: Text('$pendingShop'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: pendingShop > 0,
                  label: Text('$pendingShop'),
                  child: const Icon(Icons.shopping_cart_rounded),
                ),
                label: 'Compra',
              ),
              const NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu_rounded),
                label: 'Cocinar',
              ),
            ],
          ),
        );
      },
    );
  }
}
