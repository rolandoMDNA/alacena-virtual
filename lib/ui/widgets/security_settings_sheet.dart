import 'package:material_ui/material_ui.dart';

import '../../data/storage_repository.dart';
import '../../services/security_service.dart';
import '../../state/pantry_controller.dart';

Future<void> showAppearanceAndSecuritySheet({
  required BuildContext context,
  required PantryController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AppearanceAndSecuritySheet(controller: controller),
  );
}

class _AppearanceAndSecuritySheet extends StatefulWidget {
  const _AppearanceAndSecuritySheet({required this.controller});
  final PantryController controller;

  @override
  State<_AppearanceAndSecuritySheet> createState() =>
      _AppearanceAndSecuritySheetState();
}

class _AppearanceAndSecuritySheetState extends State<_AppearanceAndSecuritySheet> {
  DeviceSecurityStatus? _status;

  @override
  void initState() {
    super.initState();
    _loadSecurityStatus();
  }

  Future<void> _loadSecurityStatus() async {
    final status = await widget.controller.securityService.getSecurityStatus(
      fallbackScreenProtection: widget.controller.screenProtectionEnabled,
    );
    if (mounted) {
      setState(() => _status = status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tema y Seguridad',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Apariencia',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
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
                const SizedBox(height: 20),
                const Text(
                  'Seguridad Android moderno',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _SecurityBadgeRow(
                          icon: Icons.enhanced_encryption_rounded,
                          title: 'Almacenamiento cifrado en reposo',
                          subtitle:
                              'Android Keystore (AES-GCM) / iOS Keychain + verificación SHA-256',
                          active: true,
                        ),
                        const Divider(height: 18),
                        _SecurityBadgeRow(
                          icon: Icons.visibility_off_rounded,
                          title: 'Ocultar vista previa en apps recientes',
                          subtitle: _status != null && _status!.sdkInt > 0
                              ? 'Activo en Android API ${_status!.sdkInt} (setRecentsScreenshotEnabled)'
                              : 'Activo automáticamente en Android 13–16+',
                          active: true,
                        ),
                        const Divider(height: 18),
                        const _SecurityBadgeRow(
                          icon: Icons.shield_outlined,
                          title: 'Protección de red y copias sin cifrar',
                          subtitle:
                              'Tráfico HTTP en claro bloqueado y extracción de backups deshabilitada',
                          active: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: SwitchListTile.adaptive(
                    title: const Text(
                      'Bloquear capturas y grabación de pantalla',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Activa FLAG_SECURE a nivel de ventana Android',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: widget.controller.screenProtectionEnabled,
                    onChanged: (v) async {
                      await widget.controller.setScreenProtectionEnabled(v);
                      await _loadSecurityStatus();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SecurityBadgeRow extends StatelessWidget {
  const _SecurityBadgeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.active,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: active ? scheme.primary : scheme.onSurfaceVariant, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Icon(
          Icons.verified_rounded,
          color: scheme.primary,
          size: 18,
        ),
      ],
    );
  }
}
