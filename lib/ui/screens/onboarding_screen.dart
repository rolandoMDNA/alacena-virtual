import 'package:material_ui/material_ui.dart';

import '../../data/storage_repository.dart';
import '../../state/pantry_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingStep> _steps = [
    _OnboardingStep(
      emoji: '🥗',
      badge: 'Paso 1 de 4 · Tu Alacena',
      title: 'Controla tu comida sin esfuerzo',
      description:
          'Empieza con tu alacena limpia y añade en segundos lo que ya tienes en casa eligiendo de más de 65 productos precargados, o crea los tuyos propios.',
      highlights: [
        'Organiza entre Nevera, Despensa y Congelador',
        'Ajusta cantidades con un toque (+ / -)',
        'Elige tu tema favorito abajo (Claro o Azul Profundo)',
      ],
    ),
    _OnboardingStep(
      emoji: '🛒',
      badge: 'Paso 2 de 4 · Modo Supermercado',
      title: 'Lista inteligente y pasillos en orden',
      description:
          'Cuando un básico baje de su mínimo en casa, se añade solo a la compra. En el súper, la lista se ordena por pasillos dejando congelados al final.',
      highlights: [
        'Auto-reposición automática al bajar del mínimo',
        'Vuelca todo el carrito a casa con un solo toque',
        'Calcula fechas frescas respetando lo que ya tenías',
      ],
    ),
    _OnboardingStep(
      emoji: '⏳',
      badge: 'Paso 3 de 4 · Consumo y Caducidad',
      title: 'Adiós a tirar comida olvidada',
      description:
          'El motor inteligente aprende tu ritmo real de consumo, te avisa antes de que algo caduque y detecta si no te dará tiempo a gastarlo.',
      highlights: [
        'Alertas claras de caducidad urgente y próxima',
        'Estimación de días restantes según tu consumo',
        'Prioridad automática en tu pantalla de Resumen',
      ],
    ),
    _OnboardingStep(
      emoji: '👨‍🍳',
      badge: 'Paso 4 de 4 · ¿Qué cocino hoy? + Seguridad',
      title: 'Recetas con lo que ya tienes en casa',
      description:
          'Te sugiere platos priorizando ingredientes a punto de caducar. Además, tus datos se guardan cifrados localmente con las protecciones de Android moderno.',
      highlights: [
        'Descuenta ingredientes automáticamente al cocinar',
        'Añade ingredientes faltantes a la compra en 1 toque',
        'Cifrado local Keystore + protección en apps recientes',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.controller.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLast = _currentPage == _steps.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Alacena Virtual',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Saltar tutorial'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _steps.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final step = _steps[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 112,
                            height: 112,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer.withValues(alpha: 0.65),
                              shape: BoxShape.circle,
                            ),
                            child: Text(step.emoji, style: const TextStyle(fontSize: 54)),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            step.badge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          step.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          step.description,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: step.highlights.map((text) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 19,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          text,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        if (index == 0) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'Apariencia de la app',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppThemePreference>(
                              segments: const [
                                ButtonSegment(
                                  value: AppThemePreference.light,
                                  icon: Icon(Icons.light_mode_rounded, size: 17),
                                  label: Text('Claro'),
                                ),
                                ButtonSegment(
                                  value: AppThemePreference.deepBlue,
                                  icon: Icon(Icons.nights_stay_rounded, size: 17),
                                  label: Text('Azul profundo'),
                                ),
                                ButtonSegment(
                                  value: AppThemePreference.system,
                                  icon: Icon(Icons.brightness_auto_rounded, size: 17),
                                  label: Text('Auto'),
                                ),
                              ],
                              selected: {widget.controller.themePreference},
                              onSelectionChanged: (sel) =>
                                  widget.controller.setThemePreference(sel.first),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            // Indicadores de página + botón siguiente/empezar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_steps.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? scheme.primary : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pageController.previousPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                            ),
                            child: const Text('Anterior'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () {
                            if (isLast) {
                              _finish();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          icon: Icon(
                            isLast
                                ? Icons.rocket_launch_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            isLast ? '¡Empezar ahora!' : 'Siguiente',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.emoji,
    required this.badge,
    required this.title,
    required this.description,
    required this.highlights,
  });

  final String emoji;
  final String badge;
  final String title;
  final String description;
  final List<String> highlights;
}
